extends Control
class_name MonkRunStaffReportBoard

## Staff-room report list UI. Backend persistence, lobby joining and audit logs
## are supplied through signals and must be handled by trusted server services.
signal report_selected(report_id: String)
signal join_report_lobby_requested(report_id: String, lobby_code: String)
signal claim_report_requested(report_id: String)
signal resolve_report_requested(report_id: String)
signal board_access_denied

@export var staff_authority: MonkRunStaffAuthorityManager
@export var report_service: MonkRunStaffReportService
@export var reports_container: VBoxContainer
@export var status_label: Label

var reports: Array[Dictionary] = []
var selected_report_id := ""

func _ready() -> void:
	visible = false
	_connect_report_service()

func configure(authority: MonkRunStaffAuthorityManager, service: MonkRunStaffReportService, rows: VBoxContainer, status: Label) -> void:
	staff_authority = authority
	report_service = service
	reports_container = rows
	status_label = status
	_connect_report_service()

func _connect_report_service() -> void:
	if report_service == null:
		return
	if not report_service.reports_updated.is_connected(set_reports):
		report_service.reports_updated.connect(set_reports)
	if not claim_report_requested.is_connected(report_service.claim_report):
		claim_report_requested.connect(report_service.claim_report)
	if not resolve_report_requested.is_connected(report_service.resolve_report):
		resolve_report_requested.connect(report_service.resolve_report)

func open_for_peer(peer_id: int) -> void:
	if staff_authority == null or staff_authority.get_role(peer_id) not in ["moderator", "owner"]:
		board_access_denied.emit()
		visible = false
		return
	visible = true
	if report_service != null:
		report_service.request_report_snapshot()
	_refresh()

func set_reports(server_reports: Array[Dictionary]) -> void:
	reports = server_reports.duplicate(true)
	reports.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("created_unix", 0)) > int(b.get("created_unix", 0))
	)
	_refresh()

func _refresh() -> void:
	if reports_container == null:
		return
	for child in reports_container.get_children():
		child.queue_free()
	for report in reports:
		var report_id := str(report.get("id", ""))
		var row := VBoxContainer.new()
		var title := Label.new()
		title.text = "Player #%s  |  %s  |  %s" % [str(report.get("target_peer_id", "?")), str(report.get("category", "other")), str(report.get("status", "waiting")).to_upper()]
		row.add_child(title)
		var meta := Label.new()
		meta.text = "Reported by #%s   Lobby: %s   Mode: %s" % [str(report.get("reporter_peer_id", "?")), str(report.get("lobby_code", "—")), str(report.get("mode", "Unknown"))]
		row.add_child(meta)
		var buttons := HBoxContainer.new()
		var inspect := Button.new()
		inspect.text = "SELECT"
		inspect.pressed.connect(_select_report.bind(report_id))
		buttons.add_child(inspect)
		var join := Button.new()
		join.text = "JOIN LOBBY"
		join.disabled = str(report.get("lobby_code", "")).is_empty()
		join.pressed.connect(_join_report.bind(report_id, str(report.get("lobby_code", ""))))
		buttons.add_child(join)
		var claim := Button.new()
		claim.text = "CLAIM"
		claim.pressed.connect(claim_report_requested.emit.bind(report_id))
		buttons.add_child(claim)
		var resolve := Button.new()
		resolve.text = "RESOLVE"
		resolve.pressed.connect(resolve_report_requested.emit.bind(report_id))
		buttons.add_child(resolve)
		row.add_child(buttons)
		reports_container.add_child(row)
	if status_label != null:
		status_label.text = "%d recent reports" % reports.size()

func _select_report(report_id: String) -> void:
	selected_report_id = report_id
	report_selected.emit(report_id)

func _join_report(report_id: String, lobby_code: String) -> void:
	join_report_lobby_requested.emit(report_id, lobby_code)
