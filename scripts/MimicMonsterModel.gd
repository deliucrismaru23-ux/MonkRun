extends Node3D
class_name MimicMonsterModel

func _ready() -> void:
	build_model()

func build_model() -> void:
	for child in get_children():
		child.queue_free()
	var flesh := _material(Color(0.055, 0.012, 0.025))
	var dark := _material(Color(0.012, 0.006, 0.012))
	var red := _material(Color(1.0, 0.015, 0.008), true)
	var bone := _material(Color(0.20, 0.16, 0.16))
	# Fixed, recognisable true form: hunched torso, oversized skull and long arms.
	_sphere("HunchedTorso", Vector3(0, 1.25, 0.02), Vector3(0.48, 0.82, 0.34), flesh)
	_sphere("Shoulders", Vector3(0, 1.75, 0.02), Vector3(0.66, 0.34, 0.34), flesh)
	_sphere("Skull", Vector3(0, 2.48, -0.02), Vector3(0.53, 0.52, 0.46), flesh)
	_sphere("Jaw", Vector3(0, 2.16, -0.34), Vector3(0.34, 0.20, 0.16), dark)
	# Deep-set glowing eyes.
	for side in [-1.0, 1.0]:
		_sphere("EyeSocket", Vector3(side * 0.21, 2.52, -0.405), Vector3(0.14, 0.17, 0.07), dark)
		_sphere("RedEye", Vector3(side * 0.21, 2.52, -0.468), Vector3(0.075, 0.09, 0.045), red)
	# Arms hang unnaturally low, with claw-like fingers.
	_limb("LeftLongArm", Vector3(-0.48, 1.72, 0), Vector3(-0.92, 0.38, -0.05), 0.17, flesh)
	_limb("RightLongArm", Vector3(0.48, 1.72, 0), Vector3(0.92, 0.38, -0.05), 0.17, flesh)
	for side in [-1.0, 1.0]:
		_sphere("Hand", Vector3(side * 0.92, 0.32, -0.06), Vector3(0.18, 0.16, 0.16), dark)
		for finger in range(3):
			var x: float = float(side) * (0.82 + float(finger) * 0.10)
			_limb("Claw", Vector3(side * 0.92, 0.30, -0.08), Vector3(x, 0.08, -0.18), 0.045, bone)
	_limb("LeftLeg", Vector3(-0.22, 0.72, 0), Vector3(-0.28, 0.12, 0.02), 0.16, flesh)
	_limb("RightLeg", Vector3(0.22, 0.72, 0), Vector3(0.28, 0.12, 0.02), 0.16, flesh)

func _sphere(label: String, pos: Vector3, dimensions: Vector3, mat: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	part.mesh = mesh
	part.position = pos
	part.scale = dimensions
	part.material_override = mat
	add_child(part)

func _limb(label: String, start: Vector3, finish: Vector3, radius: float, mat: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = start.distance_to(finish) + radius * 2.0
	part.mesh = mesh
	part.position = (start + finish) * 0.5
	part.material_override = mat
	add_child(part)
	part.look_at(finish, Vector3.UP)
	part.rotate_object_local(Vector3.RIGHT, PI * 0.5)

func _material(color: Color, glow: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if glow:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.5
	return mat
