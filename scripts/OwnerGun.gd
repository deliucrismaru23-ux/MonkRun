extends Node3D
class_name MonkRunOwnerGun

## Cosmetic is equipable by anyone; server-authorised firing is owner-only.
## Targets must implement server_apply_damage(damage, attacker_peer_id) or
## server_force_self_explosion(). Hook visual/audio effects to shot_fx_requested.
signal shot_fx_requested(origin: Vector3, direction: Vector3)
signal shot_rejected(reason: String)
signal self_explosion_requested(peer_id: int)
signal player_hit(target: Node, damage: int)

@export var staff_authority: MonkRunStaffAuthorityManager
@export var muzzle: Node3D
@export var player_registry: MonkRunPlayerRegistry
@export_range(1.0, 100.0, 1.0) var range_metres := 35.0
@export_range(1, 100, 1) var damage := 100
@export var collision_mask := 1

func _ready() -> void:
	var systems := get_node_or_null("/root/MonkRunStaffSystems")
	if systems != null:
		if staff_authority == null:
			staff_authority = systems.get("staff_authority")
		if player_registry == null:
			player_registry = systems.get("player_registry")

func fire(direction: Vector3) -> void:
	var clean_direction := direction.normalized()
	if clean_direction.length_squared() < 0.9:
		shot_rejected.emit("Invalid aim direction.")
		return
	if multiplayer.is_server():
		_server_fire(multiplayer.get_unique_id(), clean_direction)
	else:
		request_fire.rpc_id(1, clean_direction)

@rpc("any_peer", "call_remote", "reliable")
func request_fire(direction: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	_server_fire(sender, direction.normalized())

func _server_fire(peer_id: int, direction: Vector3) -> void:
	if staff_authority == null or staff_authority.get_role(peer_id) != "owner":
		shot_rejected.emit("Only the verified owner can fire this cosmetic.")
		return
	if muzzle == null or not is_instance_valid(muzzle):
		shot_rejected.emit("Gun muzzle is not assigned.")
		return
	if direction.length_squared() < 0.9:
		return
	var origin := muzzle.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction.normalized() * range_metres)
	query.collision_mask = collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	broadcast_shot_fx.rpc(origin, direction.normalized())
	if hit.is_empty():
		return
	var target := hit.get("collider") as Node
	if target == null:
		return
	var shooter := _find_player_for_peer(peer_id)
	var gun_owner := _find_owning_player()
	if shooter == null or gun_owner != shooter:
		shot_rejected.emit("This gun does not belong to the verified owner.")
		return
	if shooter != null and (target == shooter or shooter.is_ancestor_of(target)):
		self_explosion_requested.emit(peer_id)
		var combat_node := _find_node_with_method(shooter, "server_force_self_explosion")
		if combat_node != null:
			combat_node.call("server_force_self_explosion")
		return
	var damage_target := target
	while damage_target != null and not damage_target.has_method("server_apply_damage"):
		damage_target = damage_target.get_parent()
	if damage_target != null:
		damage_target.call("server_apply_damage", damage, peer_id)
		player_hit.emit(damage_target, damage)

func _find_player_for_peer(peer_id: int) -> Node:
	if player_registry == null:
		return null
	for player in player_registry.get_players():
		if is_instance_valid(player) and player.get_multiplayer_authority() == peer_id:
			return player
	return null

@rpc("any_peer", "call_local", "unreliable")
func broadcast_shot_fx(origin: Vector3, direction: Vector3) -> void:
	if not multiplayer.is_server() and multiplayer.get_remote_sender_id() != 1:
		return
	shot_fx_requested.emit(origin, direction)

func _find_node_with_method(root: Node, method_name: String) -> Node:
	if root.has_method(method_name):
		return root
	for child in root.get_children():
		var found := _find_node_with_method(child, method_name)
		if found != null:
			return found
	return null

func _find_owning_player() -> Node:
	var current: Node = self
	while current != null:
		if current.is_in_group("player"):
			return current
		current = current.get_parent()
	return null
