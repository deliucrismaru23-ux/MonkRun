extends Node3D
class_name PlayerModel

@export var body_color := Color(0.28, 0.62, 0.82)
@export var accent_color := Color(0.12, 0.30, 0.48)

func _ready() -> void:
	build_model()

func build_model() -> void:
	for child in get_children():
		child.queue_free()
	var body_mat := _material(body_color)
	var accent_mat := _material(accent_color)
	var dark_mat := _material(Color(0.035, 0.045, 0.06))
	var white_mat := _material(Color(0.92, 0.95, 1.0))
	# Rounded cartoon torso and head.
	_sphere("Torso", Vector3(0, 1.18, 0), Vector3(0.48, 0.62, 0.34), body_mat)
	_sphere("Head", Vector3(0, 2.05, -0.02), Vector3(0.42, 0.43, 0.40), body_mat)
	_sphere("Muzzle", Vector3(0, 1.94, -0.36), Vector3(0.23, 0.16, 0.10), accent_mat)
	# Long arms for the game's arm-swinging movement style.
	_limb("LeftArm", Vector3(-0.38, 1.55, 0), Vector3(-0.78, 0.72, -0.05), 0.19, body_mat)
	_limb("RightArm", Vector3(0.38, 1.55, 0), Vector3(0.78, 0.72, -0.05), 0.19, body_mat)
	_sphere("LeftHand", Vector3(-0.78, 0.68, -0.05), Vector3(0.22, 0.18, 0.22), accent_mat)
	_sphere("RightHand", Vector3(0.78, 0.68, -0.05), Vector3(0.22, 0.18, 0.22), accent_mat)
	_limb("LeftLeg", Vector3(-0.20, 0.78, 0), Vector3(-0.22, 0.22, 0.02), 0.17, accent_mat)
	_limb("RightLeg", Vector3(0.20, 0.78, 0), Vector3(0.22, 0.22, 0.02), 0.17, accent_mat)
	_sphere("LeftFoot", Vector3(-0.22, 0.12, -0.12), Vector3(0.22, 0.12, 0.34), dark_mat)
	_sphere("RightFoot", Vector3(0.22, 0.12, -0.12), Vector3(0.22, 0.12, 0.34), dark_mat)
	for side in [-1.0, 1.0]:
		_sphere("EyeWhite", Vector3(side * 0.16, 2.12, -0.365), Vector3(0.085, 0.10, 0.055), white_mat)
		_sphere("Pupil", Vector3(side * 0.16, 2.11, -0.414), Vector3(0.038, 0.055, 0.025), dark_mat)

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

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	return mat
