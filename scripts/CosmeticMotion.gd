extends Node3D
class_name MonkRunCosmeticMotion

## Lightweight procedural motion for owner-authored cosmetic meshes.
## Attach to the cosmetic root. No meshes or visual assets are generated.

@export var bob_enabled := true
@export var bob_height := 0.035
@export var bob_speed := 1.8
@export var spin_enabled := false
@export var spin_degrees_per_second := 35.0
@export var pulse_on_equip := true
@export var equip_pulse_scale := 1.12
@export var equip_pulse_time := 0.22

var _base_position := Vector3.ZERO
var _base_scale := Vector3.ONE
var _phase := 0.0
var _pulse_tween: Tween

func _ready() -> void:
	_base_position = position
	_base_scale = scale
	_phase = randf() * TAU

func _process(delta: float) -> void:
	if bob_enabled:
		_phase += delta * bob_speed
		position.y = _base_position.y + sin(_phase) * bob_height
	if spin_enabled:
		rotate_y(deg_to_rad(spin_degrees_per_second) * delta)

func play_equip_effect() -> void:
	if not pulse_on_equip:
		return
	if _pulse_tween != null and _pulse_tween.is_running():
		_pulse_tween.kill()
	scale = _base_scale
	_pulse_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(self, "scale", _base_scale * equip_pulse_scale, equip_pulse_time * 0.45)
	_pulse_tween.tween_property(self, "scale", _base_scale, equip_pulse_time * 0.55)
