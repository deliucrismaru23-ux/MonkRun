extends Node
class_name MonkRunModeRoundController

## Local round-flow prototype for the three MonkRun modes.
## A server must authoritatively assign roles and decide online round results.

signal round_prepared(mode: int)
signal round_started(mode: int)
signal round_finished(mode: int, winning_team: String)
signal infection_changed(infected_count: int, survivor_count: int)
signal monster_selected(player: Node)

enum Mode { HORROR, MONSTER, INFECTION_TAG }

@export_range(2, 20, 1) var minimum_players := 2

var current_mode: Mode = Mode.HORROR
var participants: Array[Node] = []
var infected_players: Array[Node] = []
var monster_player: Node
var round_running := false

func prepare_round(mode_value: int, player_nodes: Array[Node]) -> bool:
	if round_running or mode_value < Mode.HORROR or mode_value > Mode.INFECTION_TAG:
		return false
	var valid: Array[Node] = []
	for player in player_nodes:
		if is_instance_valid(player) and not valid.has(player):
			valid.append(player)
	if valid.size() < minimum_players:
		return false
	current_mode = mode_value as Mode
	participants = valid
	infected_players.clear()
	monster_player = null
	round_prepared.emit(current_mode)
	return true

func start_round() -> bool:
	if round_running or participants.size() < minimum_players:
		return false
	round_running = true
	match current_mode:
		Mode.MONSTER:
			monster_player = participants[randi() % participants.size()]
			monster_selected.emit(monster_player)
		Mode.INFECTION_TAG:
			var first_infected := participants[randi() % participants.size()]
			infected_players.append(first_infected)
			_emit_infection_counts()
	round_started.emit(current_mode)
	return true

func infect_player(player: Node) -> bool:
	if not round_running or current_mode != Mode.INFECTION_TAG:
		return false
	if not _is_participant(player) or infected_players.has(player):
		return false
	infected_players.append(player)
	_emit_infection_counts()
	_check_infection_winner()
	return true

func eliminate_player(player: Node) -> bool:
	if not round_running or not _is_participant(player):
		return false
	participants.erase(player)
	infected_players.erase(player)
	if monster_player == player:
		monster_player = null
	if current_mode == Mode.INFECTION_TAG:
		_emit_infection_counts()
		_check_infection_winner()
	elif participants.is_empty():
		finish_round("none")
	return true

func finish_round(winning_team: String) -> void:
	if not round_running:
		return
	round_running = false
	round_finished.emit(current_mode, winning_team)
	participants.clear()
	infected_players.clear()
	monster_player = null

func _check_infection_winner() -> void:
	var survivors := participants.size() - infected_players.size()
	if survivors <= 0:
		finish_round("infected")
	elif infected_players.is_empty():
		finish_round("survivors")

func _emit_infection_counts() -> void:
	var survivors := maxi(0, participants.size() - infected_players.size())
	infection_changed.emit(infected_players.size(), survivors)

func _is_participant(player: Node) -> bool:
	return is_instance_valid(player) and participants.has(player)
