extends CharacterBody3D

# First MonkRun horror monster prototype.
# Chases any node placed in the "player" group when close enough.
@export var move_speed: float = 2.8
@export var detection_range: float = 11.0
@export var lose_range: float = 16.0

var target: Node3D
var chasing := false
var patrol_direction := 1.0
var patrol_timer := 0.0

func _ready() -> void:
	_build_appearance()
	add_to_group("horror_monster")

func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node3D

	if target != null:
		var distance := global_position.distance_to(target.global_position)
		if distance <= detection_range:
			chasing = true
		elif distance >= lose_range:
			chasing = false

	if chasing and target != null:
		var direction := target.global_position - global_position
		direction.y = 0.0
		if direction.length() > 0.1:
			direction = direction.normalized()
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
			look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
	else:
		patrol_timer += delta
		if patrol_timer >= 2.5:
			patrol_timer = 0.0
			patrol_direction *= -1.0
		velocity.x = patrol_direction * move_speed * 0.35
		velocity.z = 0.0

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func _build_appearance() -> void:
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.12, 0.055, 0.075)
	body_material.roughness = 0.9

	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.48
	body_mesh.height = 2.5
	body.mesh = body_mesh
	body.position.y = 1.25
	body.material_override = body_material
	add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.58
	head_mesh.height = 1.16
	head.mesh = head_mesh
	head.position = Vector3(0.0, 2.55, -0.02)
	head.material_override = body_material
	add_child(head)

	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color(1.0, 0.08, 0.025)
	eye_material.emission_enabled = true
	eye_material.emission = Color(1.0, 0.025, 0.005)
	eye_material.emission_energy_multiplier = 2.0

	for x in [-0.22, 0.22]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.105
		eye_mesh.height = 0.21
		eye.mesh = eye_mesh
		eye.position = Vector3(x, 2.62, -0.52)
		eye.material_override = eye_material
		add_child(eye)

	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 2.5
	collider.shape = shape
	collider.position.y = 1.25
	add_child(collider)
