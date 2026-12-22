extends Node
class_name MonkRunStaffReportService

## In-memory authoritative report queue for a dedicated server session.
## Connect this node to a persistent backend later for cross-restart history.
signal report_created(report: Dictionary)
signal report_claimed(report: Dictionary)
signal report_resolved(report: Dictionary)
signal report_rejected(peer_id: int, reason: String)
signal reports_updated(snapshot: Array[Dictionary])

@export var staff_authority: MonkRunStaffAuthorityManager
@export_range(10, 500, 1) var maximum_reports := 100
var reports: Array[Dictionary] = []
var _next_report_id := 1

func submit_report(target_peer_id: int, category: String, details: String = "", lobby_code: String = "", game_mode: String = "unknown") -> void:
	if multiplayer.is_server():
		_create_report(1, target_peer_id, category, details, lobby_code, game_mode)
	else:
		request_submit_report.rpc_id(1, target_peer_id, category, details, lobby_code, game_mode)

@rpc("any_peer", "call_remote", "reliable")
func request_submit_report(target_peer_id: int, category: String, details: String, lobby_code: String, game_mode: String) -> void:
	if not multiplayer.is_server():
		return
	_create_report(multiplayer.get_remote_sender_id(), target_peer_id, category, details, lobby_code, game_mode)

func _create_report(reporter_peer_id: int, target_peer_id: int, category: String, details: String, lobby_code: String, game_mode: String) -> void:
	var allowed := ["harassment", "cheating", "hate", "voice_abuse", "other"]
	var clean_category := category.strip_edges().to_lower()
	if reporter_peer_id <= 0 or target_peer_id <= 0 or reporter_peer_id == target_peer_id or not allowed.has(clean_category) or not _is_connected_peer(target_peer_id):
		report_rejected.emit(reporter_peer_id, "Invalid report details.")
		return
	var report := {
		"id": str(_next_report_id),
		"reporter_peer_id": reporter_peer_id,
		"target_peer_id": target_peer_id,
		"category": clean_category,
		"details": details.strip_edges().substr(0, 500),
		"lobby_code": lobby_code.strip_edges().substr(0, 12),
		"mode": game_mode.strip_edges().substr(0, 24),
		"created_unix": int(Time.get_unix_time_from_system()),
		"status": "waiting",
		"claimed_by": 0
	}
	_next_report_id += 1
	reports.push_front(report)
	while reports.size() > maximum_reports:
		reports.pop_back()
	report_created.emit(report.duplicate(true))
	_push_reports_to_staff()

func request_report_snapshot() -> void:
	if multiplayer.is_server():
		_push_reports_to_staff()
	else:
		request_snapshot.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func request_snapshot() -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if _is_staff(peer_id):
		receive_snapshot.rpc_id(peer_id, reports)

@rpc("authority", "call_remote", "reliable")
func receive_snapshot(snapshot: Array[Dictionary]) -> void:
	reports = snapshot.duplicate(true)
	reports_updated.emit(reports.duplicate(true))

func claim_report(report_id: String) -> void:
	if multiplayer.is_server():
		_claim_report(1, report_id)
	else:
		request_claim.rpc_id(1, report_id)

@rpc("any_peer", "call_remote", "reliable")
func request_claim(report_id: String) -> void:
	if multiplayer.is_server():
		_claim_report(multiplayer.get_remote_sender_id(), report_id)

func _claim_report(peer_id: int, report_id: String) -> void:
	if not _is_staff(peer_id):
		return
	var index := _find_report(report_id)
	if index < 0:
		return
	var report: Dictionary = reports[index]
	if str(report.get("status", "")) == "resolved":
		return
	report["status"] = "claimed"
	report["claimed_by"] = peer_id
	reports[index] = report
	report_claimed.emit(report.duplicate(true))
	_push_reports_to_staff()

func resolve_report(report_id: String) -> void:
	if multiplayer.is_server():
		_resolve_report(1, report_id)
	else:
		request_resolve.rpc_id(1, report_id)

@rpc("any_peer", "call_remote", "reliable")
func request_resolve(report_id: String) -> void:
	if multiplayer.is_server():
		_resolve_report(multiplayer.get_remote_sender_id(), report_id)

func _resolve_report(peer_id: int, report_id: String) -> void:
	if not _is_staff(peer_id):
		return
	var index := _find_report(report_id)
	if index < 0:
		return
	var report: Dictionary = reports[index]
	report["status"] = "resolved"
	report["resolved_by"] = peer_id
	reports[index] = report
	report_resolved.emit(report.duplicate(true))
	_push_reports_to_staff()

func _is_staff(peer_id: int) -> bool:
	return staff_authority != null and staff_authority.get_role(peer_id) in ["owner", "moderator"]

func _find_report(report_id: String) -> int:
	for index in range(reports.size()):
		if str(reports[index].get("id", "")) == report_id:
			return index
	return -1

func _push_reports_to_staff() -> void:
	if not multiplayer.is_server():
		return
	reports_updated.emit(reports.duplicate(true))
	for peer_id in multiplayer.get_peers():
		if _is_staff(peer_id):
			receive_snapshot.rpc_id(peer_id, reports)

func _is_connected_peer(peer_id: int) -> bool:
	if peer_id == 1 and multiplayer.is_server():
		return true
	return multiplayer.get_peers().has(peer_id)
