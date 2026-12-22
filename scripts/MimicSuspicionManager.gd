extends Node
class_name MonkRunMimicSuspicionManager

## Tracks player-triggered suspicion clues. It does not listen to voice chat.
signal suspicion_changed(value: float)
signal accusation_submitted(player_id: int)
signal mimic_identified

@export_range(1.0, 100.0, 1.0) var reveal_threshold := 100.0
@export_range(0.0, 100.0, 1.0) var accusation_bonus := 35.0

var suspicion := 0.0
var identified := false

func add_clue(amount: float, clue_id: String = "") -> void:
	if identified or amount <= 0.0:
		return
	suspicion = clampf(suspicion + amount, 0.0, reveal_threshold)
	suspicion_changed.emit(suspicion)
	_check_reveal()

func submit_accusation(player_id: int, confidence: float = 1.0) -> void:
	if identified or player_id <= 0:
		return
	accusation_submitted.emit(player_id)
	add_clue(accusation_bonus * clampf(confidence, 0.0, 1.0), "player_accusation")

func reset_suspicion() -> void:
	suspicion = 0.0
	identified = false
	suspicion_changed.emit(suspicion)

func _check_reveal() -> void:
	if suspicion >= reveal_threshold and not identified:
		identified = true
		mimic_identified.emit()
