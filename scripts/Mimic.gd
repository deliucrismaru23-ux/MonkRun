extends CharacterBody3D

# MonkRun Mimic prototype.
# Placeholder disguise until player avatars and networking are connected.
signal revealed

@export var solo_reveal_seconds: float = 60.0
@export var move_speed: float = 2.4
@export var detection_range: float = 12.0
@export var gravity: float = 20.0

enum MimicState { DISGUISED, TRANSFORMING, HUNTING }
var state: MimicState = MimicState.DISGUISED
var elapsed := 0.0
var target: Node3D
var fake_body: Node3D
var true_form: Node3D
var transform_started := false

func _ready() -> void:
	add_to_group("horror_mimic")
	_build_disguise()
	_build_true_form()
	_add_collision_shape()
	true_form.visible = false
	elapsed = 0.0

func _physics_process(delta: float) -> void:
	if state == MimicState.DISGUISED:
		elapsed += delta
		if bool(get_meta("solo_mode", false)) and elapsed >= solo_reveal_seconds:
			reveal_true_form()
		_find_target()
		if target:
			_face_target()
		return

	if state == MimicState.TRANSFORMING:
		velocity = Vector3.ZERO
		return

	# HUNTING: always update physics, even if no target is currently available.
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
	if target and global_position.distance_to(target.global_position) > detection_range and state == MimicState.DISGUISED:
		target = null

func _face_target() -> void:
	if target:
		var look_point := Vector3(target.global_position.x, global_position.y, target.global_position.z)
		if global_position.distance_to(look_point) > 0.1:
			look_at(look_point, Vector3.UP)

# Call from a future suspicion system or accusation button.
func accuse_mimic() -> void:
	if state == MimicState.DISGUISED:
		reveal_true_form()

func reveal_true_form() -> void:
	if state != MimicState.DISGUISED or transform_started:
		return
	transform_started = true
	state = MimicState.TRANSFORMING
	_spawn_torn_remains()
	fake_body.visible = false
	true_form.visible = true
	var tween := create_tween()
	true_form.scale = Vector3(0.05, 0.05, 0.05)
	tween.tween_property(true_form, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.finished.connect(_finish_transformation)
	revealed.emit()

func _finish_transformation() -> void:
	state = MimicState.HUNTING

func _build_disguise() -> void:
	fake_body = Node3D.new()
	fake_body.name = "CopiedPlayerDisguise"
	add_child(fake_body)
	var skin := _mat(Color(0.42, 0.62, 0.82))
	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.38
	torso_mesh.height = 1.5
	torso.mesh = torso_mesh
	torso.position.y = 1.05
	torso.material_override = skin
	fake_body.add_child(torso)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.32
	head.mesh = head_mesh
	head.position.y = 2.0
	head.material_override = skin
	fake_body.add_child(head)

func _build_true_form() -> void:
	true_form = Node3D.new()
	true_form.name = "MimicTrueForm"
	add_child(true_form)
	var dark := _mat(Color(0.075, 0.018, 0.028))
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.52
	body_mesh.height = 2.6
	body.mesh = body_mesh
	body.position.y = 1.25
	body.material_override = dark
	true_form.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.55
	head.mesh = head_mesh
	head.position.y = 2.55
	head.material_override = dark
	true_form.add_child(head)
	var red := _mat(Color(1.0, 0.015, 0.01), true)
	for x in [-0.2, 0.2]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.11
		eye.mesh = eye_mesh
		eye.position = Vector3(x, 2.62, -0.49)
		eye.material_override = red
		true_form.add_child(eye)

func _spawn_torn_remains() -> void:
	# Two persistent scene objects remain after the transformation.
	var level := get_tree().current_scene
	for side in [-1.0, 1.0]:
		var half := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.42, 0.72, 0.34)
		half.mesh = mesh
		half.position = Vector3(side * 0.28, 0.55, 0.0)
		half.rotation.z = side * -0.35
		half.material_override = _mat(Color(0.28, 0.035, 0.05))
		if level:
			level.add_child(half)
			half.global_position = global_position + Vector3(side * 0.28, 0.55, 0.0)
		else:
			add_child(half)

func _add_collision_shape() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 2.5
	collision.shape = capsule
	collision.position.y = 1.25
	add_child(collision)

func _mat(color: Color, glow: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	if glow:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 2.0
	return material
