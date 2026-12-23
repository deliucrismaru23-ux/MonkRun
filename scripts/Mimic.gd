extends CharacterBody3D

## Model-free Mimic gameplay controller.
## Assign the owner's disguise and true-form model roots in the Inspector.
## This script deliberately creates no meshes, materials or visual body parts.

signal revealed

@export var solo_reveal_seconds: float = 60.0
@export var move_speed: float = 2.4
@export var detection_range: float = 12.0
@export var gravity: float = 20.0
@export var disguise_root: Node3D
@export var true_form_root: Node3D

enum MimicState { DISGUISED, TRANSFORMING, HUNTING }
var state: MimicState = MimicState.DISGUISED
var elapsed := 0.0
var target: Node3D
var transform_started := false


func _ready() -> void:
	add_to_group("horror_mimic")
	_ensure_collision_shape()
	if disguise_root != null:
		disguise_root.visible = true
	if true_form_root != null:
		true_form_root.visible = false
	elapsed = 0.0


func _physics_process(delta: float) -> void:
	if state == MimicState.DISGUISED:
		elapsed += delta
		if bool(get_meta("solo_mode", false)) and elapsed >= solo_reveal_seconds:
			reveal_true_form()
		_find_target()
		if target != null:
			_face_target()
		return

	if state == MimicState.TRANSFORMING:
		velocity = Vector3.ZERO
		return

	_find_target()
	if target != null and is_instance_valid(target):
		var direction := target.global_position - global_position
		direction.y = 0.0
		if direction.length() > 0.2:
			direction = direction.normalized()
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
			look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()


func _find_target() -> void:
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node3D
	if target != null and global_position.distance_to(target.global_position) > detection_range and state == MimicState.DISGUISED:
		target = null


func _face_target() -> void:
	if target == null:
		return
	var look_point := Vector3(target.global_position.x, global_position.y, target.global_position.z)
	if global_position.distance_to(look_point) > 0.1:
		look_at(look_point, Vector3.UP)


func accuse_mimic() -> void:
	if state == MimicState.DISGUISED:
		reveal_true_form()


func reveal_true_form() -> void:
	if state != MimicState.DISGUISED or transform_started:
		return
	transform_started = true
	state = MimicState.TRANSFORMING
	if disguise_root != null:
		disguise_root.visible = false
	if true_form_root != null:
		true_form_root.visible = true
		true_form_root.scale = Vector3(0.05, 0.05, 0.05)
		var tween := create_tween()
		tween.tween_property(true_form_root, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.finished.connect(_finish_transformation)
	else:
		_finish_transformation()
	revealed.emit()


func _finish_transformation() -> void:
	state = MimicState.HUNTING


func _ensure_collision_shape() -> void:
	if get_node_or_null("CollisionShape3D") != null:
		return
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 2.5
	collision.shape = capsule
	collision.position.y = 1.25
	add_child(collision)
