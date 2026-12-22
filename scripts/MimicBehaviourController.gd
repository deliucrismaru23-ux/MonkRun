extends Node
class_name MonkRunMimicBehaviourController

## Behaviour logic only. Assign the Mimic's existing custom model separately.
## This script never creates, edits, or replaces meshes.

signal disguise_selected(player_id: int, display_name: String)
signal behaviour_glitch_requested(glitch_name: String)
signal reveal_requested
signal hunt_target_changed(target: Node3D)

enum BehaviourState { DORMANT, COPYING, OBSERVING, REVEALED, HUNTING }

@export var mimic_root: Node3D
@export var reveal_after_solo_seconds := 60.0
@export var observation_range := 18.0
@export var glitch_min_interval := 18.0
@export var glitch_max_interval := 42.0

var state: BehaviourState = BehaviourState.DORMANT
var copied_player_id := 0
var copied_display_name := ""
var hunt_target: Node3D
var _solo_elapsed := 0.0
var _glitch_elapsed := 0.0
var _next_glitch := 25.0
var _rng := RandomNumberGenerator.new()

const GLITCHES := ["delayed_turn", "wrong_name", "long_stare", "brief_stillness"]

func _ready() -> void:
	_rng.randomize()
	_schedule_glitch()

func _process(delta: float) -> void:
	if state == BehaviourState.DORMANT or state == BehaviourState.REVEALED:
		return
	_solo_elapsed += delta
	_glitch_elapsed += delta
	if state == BehaviourState.COPYING and _solo_elapsed >= reveal_after_solo_seconds:
		request_reveal()
		return
	if _glitch_elapsed >= _next_glitch and state == BehaviourState.COPYING:
		_glitch_elapsed = 0.0
		_schedule_glitch()
		behaviour_glitch_requested.emit(GLITCHES[_rng.randi_range(0, GLITCHES.size() - 1)])

func begin_copy(player_id: int, display_name: String, solo_encounter: bool = false) -> bool:
	if player_id <= 0 or display_name.strip_edges().is_empty():
		return false
	copied_player_id = player_id
	copied_display_name = display_name.strip_edges()
	_solo_elapsed = 0.0
	state = BehaviourState.COPYING
	disguise_selected.emit(copied_player_id, copied_display_name)
	if solo_encounter:
		reveal_after_solo_seconds = 60.0
	return true

func begin_observing() -> void:
	if state == BehaviourState.COPYING:
		state = BehaviourState.OBSERVING

func set_hunt_target(target: Node3D) -> void:
	if target != null and not is_instance_valid(target):
		return
	hunt_target = target
	hunt_target_changed.emit(target)

func request_reveal() -> void:
	if state == BehaviourState.REVEALED or state == BehaviourState.HUNTING:
		return
	state = BehaviourState.REVEALED
	reveal_requested.emit()

func begin_hunt(target: Node3D = null) -> void:
	if state != BehaviourState.REVEALED and state != BehaviourState.COPYING and state != BehaviourState.OBSERVING:
		return
	state = BehaviourState.HUNTING
	if target != null:
		set_hunt_target(target)

func _schedule_glitch() -> void:
	_next_glitch = _rng.randf_range(glitch_min_interval, maxf(glitch_min_interval, glitch_max_interval))
