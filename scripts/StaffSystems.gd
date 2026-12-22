extends Node
class_name MonkRunStaffSystems

## Shared staff/report services available to every game scene.
## Staff roles remain NONE until a trusted account service verifies them.
var staff_authority: MonkRunStaffAuthorityManager
var report_service: MonkRunStaffReportService
var player_registry: MonkRunPlayerRegistry

func _ready() -> void:
	staff_authority = MonkRunStaffAuthorityManager.new()
	staff_authority.name = "StaffAuthorityManager"
	add_child(staff_authority)

	player_registry = MonkRunPlayerRegistry.new()
	player_registry.name = "PlayerRegistry"
	add_child(player_registry)

	report_service = MonkRunStaffReportService.new()
	report_service.name = "ReportService"
	report_service.staff_authority = staff_authority
	add_child(report_service)

	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func _on_peer_disconnected(peer_id: int) -> void:
	if multiplayer.is_server():
		staff_authority.clear_peer(peer_id)
