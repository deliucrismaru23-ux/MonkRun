extends Node3D
class_name MonkRunPlayerNameTag

## Floating role/name label for verified Content Creators, Moderators and the Owner.
## Attach this node beneath a networked player root. It creates text only, never a model.

@export var player_root: Node3D
@export var head_anchor_path: NodePath
@export var fallback_height := 2.15
@export var label_pixel_size := 0.005
@export var label_font_size := 48
@export var label_outline_size := 10
@export var show_distance := 28.0

var peer_id := 0
var display_name := "Player"
var current_role := "none"
var role_label: Label3D

const ROLE_TITLES := {
	"content_creator": "CONTENT CREATOR",
	"moderator": "MODERATOR",
	"owner": "OWNER"
}
const ROLE_COLOURS := {
	"content_creator": Color(0.20, 0.85, 1.0),
	"moderator": Color(0.35, 0.65, 1.0),
	"owner": Color(1.0, 0.72, 0.16)
}

func _ready() -> void:
	if player_root == null:
		player_root = get_parent() as Node3D
	_create_label()
	if peer_id <= 0 and player_root != null:
		peer_id = player_root.get_multiplayer_authority()
	var authority := get_node_or_null("/root/MonkRunStaffSystems/StaffAuthorityManager")
	if authority != null:
		if not authority.role_assigned.is_connected(_on_role_assigned):
			authority.role_assigned.connect(_on_role_assigned)
		current_role = authority.get_role(peer_id)
	_refresh_label()

func set_player_identity(new_display_name: String, new_peer_id: int = 0) -> void:
	display_name = new_display_name.strip_edges().substr(0, 16)
	if display_name.is_empty():
		display_name = "Player"
	if new_peer_id > 0:
		peer_id = new_peer_id
	_refresh_label()

func set_display_name(new_display_name: String) -> void:
	set_player_identity(new_display_name, peer_id)

func _create_label() -> void:
	if role_label != null:
		return
	role_label = Label3D.new()
	role_label.name = "FloatingRoleName"
	role_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	role_label.no_depth_test = true
	role_label.fixed_size = true
	role_label.pixel_size = label_pixel_size
	role_label.font_size = label_font_size
	role_label.outline_size = label_outline_size
	role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	role_label.position = Vector3(0.0, fallback_height, 0.0)
	add_child(role_label)
	if not head_anchor_path.is_empty() and player_root != null:
		var anchor := player_root.get_node_or_null(head_anchor_path) as Node3D
		if anchor != null:
			role_label.position = player_root.to_local(anchor.global_position) + Vector3.UP * 0.32

func _on_role_assigned(changed_peer_id: int, role_name: String) -> void:
	if changed_peer_id != peer_id:
		return
	current_role = role_name.to_lower()
	_refresh_label()

func _refresh_label() -> void:
	if role_label == null:
		return
	if not ROLE_TITLES.has(current_role):
		role_label.text = ""
		role_label.visible = false
		return
	role_label.text = "%s\n%s" % [ROLE_TITLES[current_role], display_name]
	role_label.modulate = ROLE_COLOURS[current_role]
	role_label.visible = true

func _process(_delta: float) -> void:
	if not is_instance_valid(player_root):
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var distance := camera.global_position.distance_to(global_position)
	role_label.visible = ROLE_TITLES.has(current_role) and distance <= show_distance
