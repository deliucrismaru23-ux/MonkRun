extends Node
class_name MonkRunModelAnimationController

## Animation driver for owner-authored models.
## Add this as a child of a player/monster model and assign its AnimationPlayer.
## It never creates or edits meshes, materials, skeletons or model design.

@export var visual_root: Node3D
@export var animation_player: AnimationPlayer

@export_group("Locomotion clips")
@export var idle_animation: StringName = &"idle"
@export var move_animation: StringName = &"move"
@export var jump_animation: StringName = &"jump"
@export var land_animation: StringName = &"land"
@export var move_speed_threshold := 0.12

@export_group("Action clips")
@export var wave_animation: StringName = &"wave"
@export var transform_in_animation: StringName = &"transform_in"
@export var transform_out_animation: StringName = &"transform_out"
@export var death_animation: StringName = &"death"
@export var attack_animation: StringName = &"attack"
@export var hit_animation: StringName = &"hit"

@export_group("Fallback transform")
@export var fallback_transform_time := 0.28
@export var fallback_pop_scale := 1.12

var _last_locomotion := &""
var _was_grounded := true
var _visual_base_scale := Vector3.ONE
var _transform_tween: Tween

func _ready() -> void:
	if visual_root == null:
		visual_root = get_parent() as Node3D
	if visual_root != null:
		_visual_base_scale = visual_root.scale
	if animation_player == null and visual_root != null:
		animation_player = visual_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_play_locomotion(idle_animation)

## Call from the owning movement controller. Speed is world-space metres/second.
func set_motion(speed: float, grounded: bool) -> void:
	if not grounded:
		if _was_grounded:
			_play_locomotion(jump_animation)
		_was_grounded = false
		return

	if not _was_grounded:
		_play_locomotion(land_animation)
		_was_grounded = true
		return

	if speed > move_speed_threshold:
		_play_locomotion(move_animation)
	else:
		_play_locomotion(idle_animation)

func play_wave() -> void:
	play_action(wave_animation)

func play_attack() -> void:
	play_action(attack_animation)

func play_hit() -> void:
	play_action(hit_animation)

func play_death() -> void:
	play_action(death_animation)

func play_action(animation_name: StringName) -> void:
	if animation_name == &"":
		return
	if _has_clip(animation_name):
		animation_player.play(animation_name)

## Called by staff transformation logic on every peer after the role is verified.
func play_staff_transform(role: String, enabled: bool) -> void:
	var clip := transform_in_animation if enabled else transform_out_animation
	if _has_clip(clip):
		animation_player.play(clip)
	else:
		_play_fallback_transform(enabled)

func _play_locomotion(animation_name: StringName) -> void:
	if animation_name == &"" or animation_name == _last_locomotion:
		return
	if _has_clip(animation_name):
		animation_player.play(animation_name)
		_last_locomotion = animation_name

func _has_clip(animation_name: StringName) -> bool:
	return animation_player != null and animation_player.has_animation(animation_name)

func _play_fallback_transform(enabled: bool) -> void:
	if visual_root == null:
		return
	if _transform_tween != null and _transform_tween.is_running():
		_transform_tween.kill()

	if enabled:
		visual_root.scale = _visual_base_scale * 0.01
		visual_root.visible = true
		_transform_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_transform_tween.tween_property(visual_root, "scale", _visual_base_scale * fallback_pop_scale, fallback_transform_time * 0.65)
		_transform_tween.tween_property(visual_root, "scale", _visual_base_scale, fallback_transform_time * 0.35)
	else:
		_transform_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_transform_tween.tween_property(visual_root, "scale", _visual_base_scale * 0.01, fallback_transform_time)
		_transform_tween.tween_callback(func() -> void:
			if visual_root != null:
				visual_root.visible = false
				visual_root.scale = _visual_base_scale
		)
