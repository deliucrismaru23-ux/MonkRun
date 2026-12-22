extends Node
class_name MonkRunGameManager

## Central local game-state manager.
## Network authority and persistent account storage will be added in later phases.

signal mode_change_requested(mode: GameMode)
signal round_started(mode: GameMode)
signal round_ended(mode: GameMode)
signal player_spawn_requested()

enum GameMode {
	NONE,
	HORROR,
	MONSTER,
	INFECTION_TAG
}

var current_mode: GameMode = GameMode.NONE
var round_active := false
var local_player_data: Dictionary = {
	"display_name": "Player",
	"colour_code": "5-5-5",
	"unlocked_cosmetics": []
}

func request_mode_change(mode: GameMode) -> void:
	if mode == GameMode.NONE:
		push_warning("Cannot switch into the NONE game mode.")
		return
	if round_active:
		end_round()
	mode_change_requested.emit(mode)

func set_current_mode(mode: GameMode) -> void:
	if mode == GameMode.NONE:
		push_warning("Cannot set current mode to NONE.")
		return
	current_mode = mode
	player_spawn_requested.emit()

func start_round() -> void:
	if current_mode == GameMode.NONE:
		push_warning("Choose a game mode before starting a round.")
		return
	if round_active:
		return
	round_active = true
	round_started.emit(current_mode)

func end_round() -> void:
	if not round_active:
		return
	round_active = false
	round_ended.emit(current_mode)

func set_display_name(new_name: String) -> bool:
	var cleaned := new_name.strip_edges()
	if cleaned.is_empty() or cleaned.length() > 16:
		return false
	local_player_data["display_name"] = cleaned
	return true

func set_colour_code(new_code: String) -> bool:
	var parts := new_code.split("-")
	if parts.size() != 3:
		return false
	for part in parts:
		if not part.is_valid_int():
			return false
		var value := int(part)
		if value < 0 or value > 9:
			return false
	local_player_data["colour_code"] = new_code
	return true

func get_player_data() -> Dictionary:
	return local_player_data.duplicate(true)
