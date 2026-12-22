extends CharacterBody3D
class_name MonkRunArmLocomotion

## Physics-based arm-push locomotion.
## Assign tracked hand anchors and contact Area3D nodes in the Inspector.
## Configure each contact Area3D collision mask to detect solid world geometry only.
## This script does not create, modify, or assume anything about the player's model.

signal locomotion_step(push_velocity: Vector3)
signal hand_contact_changed(hand: String, touching: bool)

@export_group("Tracked hands")
@export var left_hand_anchor: Node3D
@export var right_hand_anchor: Node3D
@export var left_hand_contact: Area3D
@export var right_hand_contact: Area3D

@export_group("Movement")
@export var gravity_strength: float = 18.0
@export var maximum_speed: float = 8.0
@export var maximum_hand_push: float = 7.0
@export var air_drag: float = 0.985
@export var ground_drag: float = 0.92
@export var allow_hand_jump: bool = true
@export var jump_speed: float = 4.5

var _previous_left_position := Vector3.ZERO
var _previous_right_position := Vector3.ZERO
var _hands_initialized := false
var _left_was_touching := false
var _right_was_touching := false

func _ready() -> void:
	if left_hand_anchor == null or right_hand_anchor == null:
		push_warning("ArmLocomotion: assign both tracked hand anchors.")
	if left_hand_contact == null or right_hand_contact == null:
		push_warning("ArmLocomotion: assign both hand contact Area3D nodes.")

func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	if not _hands_initialized:
		_store_hand_positions()
		return

	var push_velocity := Vector3.ZERO
	var left_touching := _is_touching(left_hand_contact)
	var right_touching := _is_touching(right_hand_contact)

	if left_touching and is_instance_valid(left_hand_anchor):
		push_velocity += _hand_push(_previous_left_position, left_hand_anchor.global_position, delta)
	if right_touching and is_instance_valid(right_hand_anchor):
		push_velocity += _hand_push(_previous_right_position, right_hand_anchor.global_position, delta)

	push_velocity.y = 0.0
	if push_velocity.length() > maximum_hand_push:
		push_velocity = push_velocity.normalized() * maximum_hand_push

	if push_velocity.length_squared() > 0.0001:
		velocity.x += push_velocity.x
		velocity.z += push_velocity.z
		locomotion_step.emit(push_velocity)

	if allow_hand_jump and (left_touching or right_touching) and is_on_floor():
		if push_velocity.length() > 2.0:
			velocity.y = maxf(velocity.y, jump_speed)

	if not is_on_floor():
		velocity.y -= gravity_strength * delta
	else:
		if velocity.y < 0.0:
			velocity.y = 0.0

	var drag := ground_drag if is_on_floor() else air_drag
	velocity.x *= pow(drag, delta * 60.0)
	velocity.z *= pow(drag, delta * 60.0)

	var horizontal_velocity := Vector2(velocity.x, velocity.z)
	if horizontal_velocity.length() > maximum_speed:
		horizontal_velocity = horizontal_velocity.normalized() * maximum_speed
		velocity.x = horizontal_velocity.x
		velocity.z = horizontal_velocity.y

	move_and_slide()
	_emit_contact_changes(left_touching, right_touching)
	_store_hand_positions()

func _hand_push(previous_position: Vector3, current_position: Vector3, delta: float) -> Vector3:
	var hand_motion := current_position - previous_position
	var push := -hand_motion / delta
	push.y = 0.0
	return push

func _is_touching(contact_area: Area3D) -> bool:
	return is_instance_valid(contact_area) and not contact_area.get_overlapping_bodies().is_empty()

func _store_hand_positions() -> void:
	if is_instance_valid(left_hand_anchor):
		_previous_left_position = left_hand_anchor.global_position
	if is_instance_valid(right_hand_anchor):
		_previous_right_position = right_hand_anchor.global_position
	_hands_initialized = is_instance_valid(left_hand_anchor) and is_instance_valid(right_hand_anchor)

func _emit_contact_changes(left_touching: bool, right_touching: bool) -> void:
	if left_touching != _left_was_touching:
		hand_contact_changed.emit("left", left_touching)
	if right_touching != _right_was_touching:
		hand_contact_changed.emit("right", right_touching)
	_left_was_touching = left_touching
	_right_was_touching = right_touching

func stop_movement() -> void:
	velocity = Vector3.ZERO
