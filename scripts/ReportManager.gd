extends Node
class_name MonkRunReportManager

## Collects a player report locally and emits it for a trusted backend.
## Do not treat client-submitted reports as verified evidence.
signal report_submitted(report: Dictionary)
signal report_rejected(reason: String)

var recent_reports: Array[Dictionary] = []
@export var report_service: MonkRunStaffReportService
@export var current_lobby_code := ""
@export var current_game_mode := "unknown"
@export_range(1, 100, 1) var local_queue_limit := 25

func _ready() -> void:
	if report_service == null:
		var systems := get_node_or_null("/root/MonkRunStaffSystems")
		if systems != null:
			report_service = systems.report_service
@export var report_service: MonkRunStaffReportService
@export var current_lobby_code := ""
@export var current_game_mode := "unknown"
@export_range(1, 100, 1) var local_queue_limit := 25


func submit_report(reporter_id: int, target_id: int, category: String, details: String = "") -> bool:
	var clean_category := category.strip_edges().to_lower()
	var allowed := ["harassment", "cheating", "hate", "voice_abuse", "other"]
	if reporter_id <= 0 or target_id <= 0 or reporter_id == target_id:
		report_rejected.emit("Invalid player selection.")
		return false
	if not allowed.has(clean_category):
		report_rejected.emit("Choose a valid report category.")
		return false
	var report := {
		"reporter_id": reporter_id,
		"target_id": target_id,
		"category": clean_category,
		"details": details.strip_edges().substr(0, 500),
		"created_unix": Time.get_unix_time_from_system()
	}
	recent_reports.append(report)
	while recent_reports.size() > local_queue_limit:
		recent_reports.pop_front()
	report_submitted.emit(report.duplicate(true))
	if report_service != null:
		report_service.submit_report(target_id, clean_category, str(report["details"]), current_lobby_code, current_game_mode)
	return true
