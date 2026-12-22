extends Node3D
class_name MonkRunPlayerCombat

## Server-authoritative health/death endpoint used by OwnerGun.
## Connect explosion_requested to your existing VFX/audio and respawn systems.
signal health_changed(current_health: int, maximum_health: int)
signal explosion_requested(world_position: Vector3, peer_id: int)
signal player_died(attacker_peer_id: int)
signal player_respawned

@export_range(1, 500, 1) var maximum_health := 100
@export var respawn_marker: Node3D
@export var auto_respawn_seconds := 2.5

var current_health := 100
var _spawn_transform: Transform3D

func _ready() -> void:
	current_health = maximum_health
	_spawn_transform = global_transform

func server_apply_damage(amount: int, attacker_peer_id: int) -> void:
	if not multiplayer.is_server() or amount <= 0 or current_health <= 0:
		return
	current_health = max(0, current_health - amount)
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
	if not multiplayer.is_server():
		return
	broadcast_death.rpc(global_position, get_multiplayer_authority(), attacker_peer_id)
	player_died.emit(attacker_peer_id)
	_respawn_after_delay()

@rpc("authority", "call_local", "reliable")
func broadcast_death(position: Vector3, victim_peer_id: int, attacker_peer_id: int) -> void:
	explosion_requested.emit(position, victim_peer_id)
	# Hide only the victim's visible avatar; hook custom death animation here.
	visible = false

func _respawn_after_delay() -> void:
	await get_tree().create_timer(maxf(0.5, auto_respawn_seconds)).timeout
	if not is_inside_tree():
		return
	if respawn_marker != null:
		global_transform = respawn_marker.global_transform
	else:
		global_transform = _spawn_transform
	current_health = maximum_health
	visible = true
	if multiplayer.is_server():
		broadcast_respawn.rpc()
	health_changed.emit(current_health, maximum_health)

@rpc("authority", "call_local", "reliable")
func broadcast_respawn() -> void:
	visible = true
	player_respawned.emit()
