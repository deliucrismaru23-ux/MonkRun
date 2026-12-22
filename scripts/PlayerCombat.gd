extends Node
class_name MonkRunPlayerCombat

## Add as a child component of each networked player and assign player_root.
## The server owns health/death; explosion_requested is the VFX/audio hook.
signal health_changed(current_health: int, maximum_health: int)
signal explosion_requested(world_position: Vector3, peer_id: int)
signal player_died(attacker_peer_id: int)
signal player_respawned

@export var player_root: Node3D
@export_range(1, 500, 1) var maximum_health := 100
@export var respawn_marker: Node3D
@export_range(0.5, 15.0, 0.5) var auto_respawn_seconds := 2.5

var current_health := 100
var _spawn_transform: Transform3D

func _ready() -> void:
	if player_root == null and get_parent() is Node3D:
		player_root = get_parent() as Node3D
	if player_root != null:
		_spawn_transform = player_root.global_transform
	current_health = maximum_health

func server_apply_damage(amount: int, attacker_peer_id: int) -> void:
	if not multiplayer.is_server() or amount <= 0 or current_health <= 0:
		return
	current_health = maxi(0, current_health - amount)
	health_changed.emit(current_health, maximum_health)
	if current_health == 0:
		_die(attacker_peer_id)

func server_force_self_explosion() -> void:
	if not multiplayer.is_server() or current_health <= 0:
		return
	current_health = 0
	health_changed.emit(current_health, maximum_health)
	_die(get_multiplayer_authority())

func _die(attacker_peer_id: int) -> void:
	if not multiplayer.is_server() or player_root == null:
		return
	broadcast_death.rpc(player_root.global_position, player_root.get_multiplayer_authority(), attacker_peer_id)
	player_died.emit(attacker_peer_id)
	_respawn_after_delay()

@rpc("authority", "call_local", "reliable")
func broadcast_death(world_position: Vector3, victim_peer_id: int, attacker_peer_id: int) -> void:
	explosion_requested.emit(world_position, victim_peer_id)
	if player_root != null:
		player_root.visible = false

func _respawn_after_delay() -> void:
	await get_tree().create_timer(maxf(0.5, auto_respawn_seconds)).timeout
	if not is_inside_tree() or player_root == null:
		return
	if respawn_marker != null:
		player_root.global_transform = respawn_marker.global_transform
	else:
		player_root.global_transform = _spawn_transform
	current_health = maximum_health
	if multiplayer.is_server():
		broadcast_respawn.rpc()
	health_changed.emit(current_health, maximum_health)

@rpc("authority", "call_local", "reliable")
func broadcast_respawn() -> void:
	if player_root != null:
		player_root.visible = true
	player_respawned.emit()
