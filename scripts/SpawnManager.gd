extends Node3D
class_name MonkRunSpawnManager

## Spawn logic only. Assign your own player scene and spawn markers in the Inspector.
## The player scene should expose its own model through its own scene hierarchy.

signal player_spawned(player: Node3D)
signal spawn_failed(reason: String)

@export var player_scene: PackedScene
@export var spawn_points: Array[Node3D] = []
@export var fallback_spawn: Node3D
@export var spawn_parent: Node

var spawned_players: Array[Node3D] = []
var next_spawn_index := 0

func spawn_player() -> Node3D:
	if player_scene == null:
		spawn_failed.emit("Assign the player scene in the Inspector.")
		return null
	var parent_node := spawn_parent if is_instance_valid(spawn_parent) else get_tree().current_scene
	if parent_node == null:
		spawn_failed.emit("No scene parent is available.")
		return null
	var instance := player_scene.instantiate()
	if not instance is Node3D:
		instance.queue_free()
		spawn_failed.emit("The assigned player scene root must be Node3D.")
		return null
	var player := instance as Node3D
	parent_node.add_child(player)
	player.global_transform = _get_next_spawn_transform()
	if not player.is_in_group("player"):
		player.add_to_group("player")
	if not player.is_in_group("network_players"):
		player.add_to_group("network_players")
	spawned_players.append(player)
	var systems := get_node_or_null("/root/MonkRunStaffSystems")
	if systems != null and systems.get("player_registry") != null:
		systems.get("player_registry").register_player(player)
	_attach_role_name_tag(player)
	player.tree_exiting.connect(_on_player_exiting.bind(player), CONNECT_ONE_SHOT)
	player_spawned.emit(player)
	return player

func _attach_role_name_tag(player: Node3D) -> void:
	if player.get_node_or_null("RoleNameTag") != null:
		return
	var tag := MonkRunPlayerNameTag.new()
	tag.name = "RoleNameTag"
	player.add_child(tag)
	tag.set_player_identity(str(player.get_meta("display_name", player.name)), player.get_multiplayer_authority())

func despawn_player(player: Node3D) -> void:
	if not is_instance_valid(player):
		return
	spawned_players.erase(player)
	player.queue_free()

func despawn_all() -> void:
	for player in spawned_players.duplicate():
		if is_instance_valid(player):
			player.queue_free()
	spawned_players.clear()

func get_spawned_players() -> Array[Node3D]:
	var valid: Array[Node3D] = []
	for player in spawned_players:
		if is_instance_valid(player):
			valid.append(player)
	spawned_players = valid
	return spawned_players.duplicate()

func _get_next_spawn_transform() -> Transform3D:
	var valid_points: Array[Node3D] = []
	for point in spawn_points:
		if is_instance_valid(point):
			valid_points.append(point)
	if not valid_points.is_empty():
		var chosen := valid_points[next_spawn_index % valid_points.size()]
		next_spawn_index += 1
		return chosen.global_transform
	if is_instance_valid(fallback_spawn):
		return fallback_spawn.global_transform
	return global_transform

func _on_player_exiting(player: Node3D) -> void:
	spawned_players.erase(player)
