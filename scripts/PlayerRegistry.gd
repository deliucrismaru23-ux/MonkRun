extends Node
class_name MonkRunPlayerRegistry

## Tracks player nodes present in the current scene.
## Multiplayer identity and authority will be supplied by the network layer.

signal player_registered(player: Node)
signal player_unregistered(player: Node)
signal player_count_changed(count: int)

var players: Array[Node] = []

func _ready() -> void:
	refresh_from_group()

func register_player(player: Node) -> bool:
	if not is_instance_valid(player) or players.has(player):
		return false
	if not player.is_in_group("player"):
		player.add_to_group("player")
	players.append(player)
	player.tree_exiting.connect(_on_player_tree_exiting.bind(player), CONNECT_ONE_SHOT)
	player_registered.emit(player)
	player_count_changed.emit(players.size())
	return true

func unregister_player(player: Node) -> void:
	if not players.has(player):
		return
	players.erase(player)
	player_unregistered.emit(player)
	player_count_changed.emit(players.size())

func refresh_from_group() -> void:
	players.clear()
	for candidate in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(candidate) and not players.has(candidate):
			players.append(candidate)
	player_count_changed.emit(players.size())

func get_players() -> Array[Node]:
	var valid_players: Array[Node] = []
	for player in players:
		if is_instance_valid(player):
			valid_players.append(player)
	players = valid_players
	return players.duplicate()

func get_player_count() -> int:
	return get_players().size()

func _on_player_tree_exiting(player: Node) -> void:
	unregister_player(player)
