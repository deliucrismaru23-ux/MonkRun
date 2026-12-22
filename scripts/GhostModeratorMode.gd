extends Node
class_name MonkRunGhostModeratorMode

## Moderator-only observation mode. Each client hides the moderator's normal
## avatar; the moderator sees their own existing avatar as a translucent ghost.
## Assign the moderator's avatar root and its collision bodies.
signal ghost_mode_changed(enabled: bool)
signal ghost_mode_denied

@export var staff_authority: MonkRunStaffAuthorityManager
@export var avatar_root: Node3D
@export var spectator_controller: Node
@export var collision_nodes: Array[CollisionObject3D] = []
@export var ghost_transparency := 0.72

var ghost_active := false
var _original_layers: Dictionary = {}
var _original_masks: Dictionary = {}
var _original_transparency: Dictionary = {}

func _ready() -> void:
	var systems := get_node_or_null("/root/MonkRunStaffSystems")
	if systems != null and staff_authority == null:
		staff_authority = systems.get("staff_authority")

func enable_ghost_mode() -> void:
	var peer_id := multiplayer.get_unique_id()
	if staff_authority == null or staff_authority.get_role(peer_id) not in ["moderator", "owner"] or _owning_player_peer_id() != peer_id:
		ghost_mode_denied.emit()
		return
	if multiplayer.is_server():
		_server_set_ghost(peer_id, true)
	else:
		request_ghost.rpc_id(1, true)

func disable_ghost_mode() -> void:
	var peer_id := multiplayer.get_unique_id()
	if multiplayer.is_server():
		_server_set_ghost(peer_id, false)
	else:
		request_ghost.rpc_id(1, false)

@rpc("any_peer", "call_remote", "reliable")
func request_ghost(enabled: bool) -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if staff_authority == null or staff_authority.get_role(peer_id) not in ["moderator", "owner"]:
		return
	if _owning_player_peer_id() != peer_id:
		return
	_server_set_ghost(peer_id, enabled)

func _server_set_ghost(peer_id: int, enabled: bool) -> void:
	if not multiplayer.is_server():
		return
	set_ghost_representation.rpc(peer_id, enabled)

@rpc("any_peer", "call_local", "reliable")
func set_ghost_representation(peer_id: int, enabled: bool) -> void:
	if not multiplayer.is_server() and multiplayer.get_remote_sender_id() != 1:
		return
	var local_peer := multiplayer.get_unique_id()
	if peer_id != local_peer:
		# Hide the staff avatar from every other player.
		var remote_avatar := _find_avatar_for_peer(peer_id)
		if remote_avatar != null:
			remote_avatar.visible = not enabled
		return
	ghost_active = enabled
	if spectator_controller != null and spectator_controller.has_method("set_spectator_enabled"):
		spectator_controller.call("set_spectator_enabled", enabled)
	if avatar_root != null:
		avatar_root.visible = true
		_set_avatar_transparency(avatar_root, ghost_transparency if enabled else 0.0)
	for body in collision_nodes:
		if not is_instance_valid(body):
			continue
		if enabled:
			_original_layers[body.get_instance_id()] = body.collision_layer
			_original_masks[body.get_instance_id()] = body.collision_mask
			body.collision_layer = 0
			body.collision_mask = 0
		else:
			body.collision_layer = int(_original_layers.get(body.get_instance_id(), 1))
			body.collision_mask = int(_original_masks.get(body.get_instance_id(), 1))
	ghost_mode_changed.emit(enabled)

func _set_avatar_transparency(root: Node, amount: float) -> void:
	if root is GeometryInstance3D:
		var mesh := root as GeometryInstance3D
		if not _original_transparency.has(mesh.get_instance_id()):
			_original_transparency[mesh.get_instance_id()] = mesh.transparency
		mesh.transparency = amount if ghost_active else float(_original_transparency.get(mesh.get_instance_id(), 0.0))
	for child in root.get_children():
		_set_avatar_transparency(child, amount)

func _find_avatar_for_peer(peer_id: int) -> Node3D:
	for candidate in get_tree().get_nodes_in_group("network_players"):
		if candidate is Node3D and candidate.get_multiplayer_authority() == peer_id:
			return candidate
	return null

func _owning_player_peer_id() -> int:
	var current: Node = avatar_root
	while current != null:
		if current.is_in_group("player"):
			return current.get_multiplayer_authority()
		current = current.get_parent()
	return 0
