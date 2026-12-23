extends Node3D
class_name MonkRunStaffBranch

## Attach to each networked player's branch item. Existing model roots are assigned
## in the Inspector; this script does not create or alter any meshes.
signal transformation_changed(role: String, enabled: bool)
signal branch_denied

@export var staff_authority: MonkRunStaffAuthorityManager
@export var owner_look: Node3D
@export var moderator_look: Node3D
@export var normal_look: Node3D
@export var animation_controller: Node

var branch_active := false

func _ready() -> void:
	var systems := get_node_or_null("/root/MonkRunStaffSystems")
	if systems != null and staff_authority == null:
		staff_authority = systems.get("staff_authority")
	if owner_look != null:
		owner_look.visible = false
	if moderator_look != null:
		moderator_look.visible = false

func set_branch_active(enabled: bool) -> void:
	var peer_id := multiplayer.get_unique_id()
	if multiplayer.is_server():
		_server_set_branch(peer_id, enabled)
	else:
		request_branch.rpc_id(1, enabled)

@rpc("any_peer", "call_remote", "reliable")
func request_branch(enabled: bool) -> void:
	if not multiplayer.is_server():
		return
	_server_set_branch(multiplayer.get_remote_sender_id(), enabled)

func _server_set_branch(peer_id: int, enabled: bool) -> void:
	if staff_authority == null:
		return
	if _find_owning_player_peer() != peer_id:
		branch_denied.emit()
		return
	var role := staff_authority.get_role(peer_id)
	if enabled and role not in ["owner", "moderator"]:
		branch_denied.emit()
		return
	apply_branch_state.rpc(role, enabled)

@rpc("any_peer", "call_local", "reliable")
func apply_branch_state(role: String, enabled: bool) -> void:
	if not multiplayer.is_server() and multiplayer.get_remote_sender_id() != 1:
		return
	branch_active = enabled
	_apply_transformation(role if enabled else "none", enabled)

func _apply_transformation(role: String, enabled: bool) -> void:
	if animation_controller != null and animation_controller.has_method("play_staff_transform"):
		animation_controller.call("play_staff_transform", role, enabled)
	if normal_look != null:
		normal_look.visible = not enabled
	if owner_look != null:
		owner_look.visible = enabled and role == "owner"
	if moderator_look != null:
		moderator_look.visible = enabled and role == "moderator"
	transformation_changed.emit(role, enabled)

func _find_owning_player_peer() -> int:
	var current: Node = self
	while current != null:
		if current.is_in_group("player"):
			return current.get_multiplayer_authority()
		current = current.get_parent()
	return 0
