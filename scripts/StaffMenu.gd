extends Control
class_name StaffMenu

signal authorization_requested()
signal anonymous_mode_changed(enabled: bool)
signal staff_action_requested(action: String, data: Dictionary)

enum StaffRole { NONE, MODERATOR, OWNER }

@export var start_hidden := true
@export var staff_authority: MonkRunStaffAuthorityManager
var staff_role: StaffRole = StaffRole.NONE
var anonymous_enabled := false
var voice_system: AnonymousVoice
var current_category := "Players"
var panel: PanelContainer
var category_list: VBoxContainer
var content_list: VBoxContainer
var anonymous_button: Button

const MODERATOR_CATEGORIES := ["Players", "Movement", "Room", "Horror", "Staff"]
const OWNER_CATEGORIES := ["Players", "Movement", "Room", "Horror", "Server", "Staff"]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	voice_system = AnonymousVoice.new()
	add_child(voice_system)
	_build_interface()
	var systems := get_node_or_null("/root/MonkRunStaffSystems")
	if systems != null and staff_authority == null:
		staff_authority = systems.get("staff_authority")
	if staff_authority != null:
		staff_authority.role_assigned.connect(_on_role_assigned)
		set_verified_staff_role(staff_authority.get_role(multiplayer.get_unique_id()))
	visible = not start_hidden and staff_role != StaffRole.NONE
	if start_hidden:
		authorization_requested.emit()

# Call this only after the multiplayer/session authority verifies the account.
# The menu is client-side presentation; all privileged actions must be checked
# again by the server before they are carried out.
func set_verified_staff_role(role_name: String) -> void:
	match role_name.to_lower():
		"moderator":
			staff_role = StaffRole.MODERATOR
		"owner":
			staff_role = StaffRole.OWNER
		_:
			staff_role = StaffRole.NONE
	if staff_role == StaffRole.NONE:
		visible = false
	else:
		_refresh_menu()

func _build_interface() -> void:
	panel = PanelContainer.new()
	panel.position = Vector2(24, 24)
	panel.custom_minimum_size = Vector2(560, 650)
	add_child(panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	panel.add_child(outer)

	var heading := Label.new()
	heading.text = "MONKRUN STAFF"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	outer.add_child(heading)

	var role_label := Label.new()
	role_label.name = "RoleLabel"
	role_label.text = "Waiting for staff verification"
	role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(role_label)

	anonymous_button = Button.new()
	anonymous_button.text = "ANONYMOUS: OFF"
	anonymous_button.custom_minimum_size.y = 56
	anonymous_button.pressed.connect(_toggle_anonymous)
	outer.add_child(anonymous_button)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body)

	category_list = VBoxContainer.new()
	category_list.custom_minimum_size.x = 150
	body.add_child(category_list)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	content_list = VBoxContainer.new()
	content_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content_list)

	var close_button := Button.new()
	close_button.text = "CLOSE MENU"
	close_button.pressed.connect(func(): visible = false)
	outer.add_child(close_button)

func _refresh_menu() -> void:
	var owner_mode := staff_role == StaffRole.OWNER
	panel.modulate = Color(1.0, 0.82, 0.35) if owner_mode else Color(0.45, 0.72, 1.0)
	var role_label := panel.find_child("RoleLabel", true, false) as Label
	if role_label:
		role_label.text = "OWNER MENU" if owner_mode else "MODERATOR MENU"
	for child in category_list.get_children():
		child.queue_free()
	var categories := OWNER_CATEGORIES if owner_mode else MODERATOR_CATEGORIES
	for category in categories:
		var button := Button.new()
		button.text = category
		button.pressed.connect(_show_category.bind(category))
		category_list.add_child(button)
	_show_category(current_category if categories.has(current_category) else "Players")

func _show_category(category: String) -> void:
	current_category = category
	for child in content_list.get_children():
		child.queue_free()
	var title := Label.new()
	title.text = category.to_upper()
	title.add_theme_font_size_override("font_size", 22)
	content_list.add_child(title)
	var actions: Array[String] = []
	match category:
		"Players":
			actions = ["Player list (connect server data)", "Kick player", "Ban player", "Unban player"]
		"Movement":
			actions = ["Teleport to player", "Return to spawn"]
		"Room":
			actions = ["Close room", "Change room settings"]
		"Horror":
			actions = ["Start/stop Mimic test", "Reset horror round"]
		"Server":
			actions = ["Change server settings", "View server status"]
		"Staff":
			actions = ["Open staff room / live reports", "Manage moderator access", "View staff action log"]
	for action_name in actions:
		var button := Button.new()
		button.text = action_name
		button.custom_minimum_size.y = 48
		button.pressed.connect(_request_action.bind(action_name))
		content_list.add_child(button)

func _toggle_anonymous() -> void:
	anonymous_enabled = not anonymous_enabled
	anonymous_button.text = "ANONYMOUS: ON" if anonymous_enabled else "ANONYMOUS: OFF"
	voice_system.set_anonymous_enabled(anonymous_enabled)
	anonymous_mode_changed.emit(anonymous_enabled)

func _request_action(action_name: String) -> void:
	if action_name == "Open staff room / live reports":
		_open_staff_room()
		return
	# The server must validate role, target and action. Never trust this UI.
	staff_action_requested.emit(action_name, {"requested_by_role": "owner" if staff_role == StaffRole.OWNER else "moderator"})

func _open_staff_room() -> void:
	if staff_role == StaffRole.NONE:
		return
	var room := get_tree().get_first_node_in_group("monkrun_staff_room") as MonkRunStaffRoom
	if room == null:
		var room_scene: PackedScene = load("res://scenes/StaffRoom.tscn")
		if room_scene == null:
			push_error("StaffRoom.tscn could not be loaded.")
			return
		room = room_scene.instantiate() as MonkRunStaffRoom
		if room == null:
			return
		room.add_to_group("monkrun_staff_room")
		get_tree().root.add_child(room)
	room.open_staff_room()

func _on_role_assigned(peer_id: int, role_name: String) -> void:
	if peer_id == multiplayer.get_unique_id():
		set_verified_staff_role(role_name)
