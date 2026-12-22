extends Control
class_name MonkRunStaffRoom

## Staff-only room UI. Place this scene behind your existing staff-room entrance.
## Assign the shared authority and report-service nodes in the Inspector.
@export var staff_authority: MonkRunStaffAuthorityManager
@export var report_service: MonkRunStaffReportService

@onready var report_board: MonkRunStaffReportBoard = $ReportBoard
@onready var report_rows: VBoxContainer = $Panel/Layout/Body/Scroll/Rows
@onready var status_text: Label = $Panel/Layout/Body/Status
@onready var close_button: Button = $Panel/Layout/CloseButton

func _ready() -> void:
	visible = false
	var systems := get_node_or_null("/root/MonkRunStaffSystems")
	if systems != null:
		if staff_authority == null:
			staff_authority = systems.staff_authority
		if report_service == null:
			report_service = systems.report_service
	report_board.configure(staff_authority, report_service, report_rows, status_text)
	close_button.pressed.connect(close_staff_room)
	if staff_authority != null:
		staff_authority.role_assigned.connect(_on_role_assigned)

func open_staff_room() -> void:
	var peer_id := multiplayer.get_unique_id()
	if staff_authority == null or staff_authority.get_role(peer_id) not in ["owner", "moderator"]:
		visible = false
		return
	visible = true
	report_board.open_for_peer(peer_id)

func close_staff_room() -> void:
	visible = false

func _on_role_assigned(peer_id: int, role: String) -> void:
	if peer_id != multiplayer.get_unique_id():
		return
	if role not in ["owner", "moderator"]:
		close_staff_room()
