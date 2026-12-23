extends CharacterBody3D
class_name MonkRunXRPlayerRig

## XR player controller for a user-authored avatar rig.
## Put this script on a CharacterBody3D wrapper and instance the user's GLB rig as a child.
## Assign the XR tracking nodes and the model's head/hand pose targets in the Inspector.
## Pose targets can be BoneAttachment3D nodes under the model Skeleton3D.

signal tracking_ready
signal hand_contact_changed(hand: String, touching: bool)

@export_group("XR tracking")
@export var xr_origin: XROrigin3D
@export var head_camera: XRCamera3D
@export var left_controller: XRController3D
@export var right_controller: XRController3D

@export_group("Avatar rig pose targets")
@export var model_root: Node3D
@export var head_pose_target: Node3D
@export var left_hand_pose_target: Node3D
@export var right_hand_pose_target: Node3D
@export var hide_local_head_mesh := true

@export_group("Arm locomotion contacts")
@export var left_hand_contact: Area3D
@export var right_hand_contact: Area3D
@export var gravity_strength := 18.0
@export var maximum_speed := 8.0
@export var maximum_hand_push := 7.0
@export var ground_drag := 0.92
@export var air_drag := 0.985
@export var allow_hand_jump := true
@export var jump_speed := 4.5

@export_group("Networking")
@export var pose_send_rate := 20.0
@export var sync_remote_pose := true

var _previous_left_position := Vector3.ZERO
var _previous_right_position := Vector3.ZERO
var _hands_initialized := false
var _left_was_touching := false
var _right_was_touching := false
var _network_timer := 0.0
var _tracking_is_ready := false

func _ready() -> void:
	add_to_group("player")
	add_to_group("network_players")
	_ensure_body_collision()
	_validate_tracking_setup()

func _validate_tracking_setup() -> void:
	var missing: Array[String] = []
	if xr_origin == null: missing.append("XROrigin3D")
	if head_camera == null: missing.append("XRCamera3D")
	if left_controller == null: missing.append("left XRController3D")
	if right_controller == null: missing.append("right XRController3D")
	if head_pose_target == null: missing.append("head pose target on avatar rig")
	if left_hand_pose_target == null: missing.append("left hand pose target on avatar rig")
	if right_hand_pose_target == null: missing.append("right hand pose target on avatar rig")
	if not missing.is_empty():
		push_warning("XRPlayerRig: assign these nodes in the Inspector: " + ", ".join(missing))
		return
	_tracking_is_ready = true
	if hide_local_head_mesh and head_pose_target is VisualInstance3D:
		(head_pose_target as VisualInstance3D).visible = false
	_store_hand_positions()
	tracking_ready.emit()

func _process(delta: float) -> void:
	if not sync_remote_pose or not multiplayer.has_multiplayer_peer() or not is_multiplayer_authority():
		return
	_network_timer -= delta
	if _network_timer > 0.0:
		return
	_network_timer = 1.0 / maxf(1.0, pose_send_rate)
	if not _tracking_is_ready:
		return
	rpc("receive_remote_pose", global_transform, head_pose_target.global_transform, left_hand_pose_target.global_transform, right_hand_pose_target.global_transform)

func _physics_process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and not is_multiplayer_authority():
		return
	if _tracking_is_ready:
		_update_avatar_pose()
	_update_arm_locomotion(delta)

func _update_avatar_pose() -> void:
	if is_instance_valid(head_camera) and is_instance_valid(head_pose_target):
		head_pose_target.global_transform = head_camera.global_transform
	if is_instance_valid(left_controller) and is_instance_valid(left_hand_pose_target):
		left_hand_pose_target.global_transform = left_controller.global_transform
	if is_instance_valid(right_controller) and is_instance_valid(right_hand_pose_target):
		right_hand_pose_target.global_transform = right_controller.global_transform

func _update_arm_locomotion(delta: float) -> void:
	if delta <= 0.0:
		return
	if not _hands_initialized:
		_store_hand_positions()
		return

	var left_touching := _is_touching(left_hand_contact)
	var right_touching := _is_touching(right_hand_contact)
	var push_velocity := Vector3.ZERO

	if left_touching and is_instance_valid(left_controller):
		push_velocity += _calculate_hand_push(_previous_left_position, left_controller.global_position, delta)
	if right_touching and is_instance_valid(right_controller):
		push_velocity += _calculate_hand_push(_previous_right_position, right_controller.global_position, delta)

	push_velocity.y = 0.0
	if push_velocity.length() > maximum_hand_push:
		push_velocity = push_velocity.normalized() * maximum_hand_push
	velocity.x += push_velocity.x
	velocity.z += push_velocity.z

	if allow_hand_jump and (left_touching or right_touching) and is_on_floor() and push_velocity.length() > 2.0:
		velocity.y = maxf(velocity.y, jump_speed)

	if not is_on_floor():
		velocity.y -= gravity_strength * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	var drag := ground_drag if is_on_floor() else air_drag
	velocity.x *= pow(drag, delta * 60.0)
	velocity.z *= pow(drag, delta * 60.0)
	var horizontal := Vector2(velocity.x, velocity.z)
	if horizontal.length() > maximum_speed:
		horizontal = horizontal.normalized() * maximum_speed
		velocity.x = horizontal.x
		velocity.z = horizontal.y

	move_and_slide()
	_emit_contact_changes(left_touching, right_touching)
	_store_hand_positions()

func _calculate_hand_push(previous: Vector3, current: Vector3, delta: float) -> Vector3:
	var push := -(current - previous) / delta
	push.y = 0.0
	return push

func _is_touching(area: Area3D) -> bool:
	return is_instance_valid(area) and not area.get_overlapping_bodies().is_empty()

func _store_hand_positions() -> void:
	if is_instance_valid(left_controller):
		_previous_left_position = left_controller.global_position
	if is_instance_valid(right_controller):
		_previous_right_position = right_controller.global_position
	_hands_initialized = is_instance_valid(left_controller) and is_instance_valid(right_controller)

func _emit_contact_changes(left_touching: bool, right_touching: bool) -> void:
	if left_touching != _left_was_touching:
		hand_contact_changed.emit("left", left_touching)
	if right_touching != _right_was_touching:
		hand_contact_changed.emit("right", right_touching)
	_left_was_touching = left_touching
	_right_was_touching = right_touching

func _ensure_body_collision() -> void:
	if get_node_or_null("CollisionShape3D") != null:
		return
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.55
	collision.shape = capsule
	collision.position.y = 0.78
	add_child(collision)

@rpc("authority", "call_remote", "unreliable")
func receive_remote_pose(root_transform: Transform3D, head_transform: Transform3D, left_transform: Transform3D, right_transform: Transform3D) -> void:
	if is_multiplayer_authority():
		return
	global_transform = root_transform
	if is_instance_valid(head_pose_target):
		head_pose_target.global_transform = head_transform
	if is_instance_valid(left_hand_pose_target):
		left_hand_pose_target.global_transform = left_transform
	if is_instance_valid(right_hand_pose_target):
		right_hand_pose_target.global_transform = right_transform

func stop_movement() -> void:
	velocity = Vector3.ZERO
