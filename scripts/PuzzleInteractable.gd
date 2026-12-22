extends Area3D
class_name MonkRunPuzzleInteractable

## Generic interaction point for puzzle props. Attach to your own puzzle scene.
signal interaction_requested(actor: Node, puzzle_id: String)
signal puzzle_activated(puzzle_id: String)
signal puzzle_reset(puzzle_id: String)

@export var puzzle_id := "puzzle_01"
@export var one_use := true
@export var require_player_group := true

var activated := false

func interact(actor: Node) -> bool:
	if activated and one_use:
		return false
	if not is_instance_valid(actor):
		return false
	if require_player_group and not actor.is_in_group("player"):
		return false
	interaction_requested.emit(actor, puzzle_id)
	activated = true
	puzzle_activated.emit(puzzle_id)
	return true

func reset_puzzle() -> void:
	activated = false
	puzzle_reset.emit(puzzle_id)
