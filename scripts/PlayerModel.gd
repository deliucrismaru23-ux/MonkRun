extends Node3D
class_name PlayerModel

@export var body_color := Color(0.28, 0.62, 0.42)
@export var accent_color := Color(0.42, 0.44, 0.43)

const SWEATER_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 sweater_color : source_color = vec4(0.28, 0.62, 0.42, 1.0);
uniform float knit_strength : hint_range(0.0, 1.0) = 0.8;

void fragment() {
	vec2 fabric_uv = UV * vec2(72.0, 96.0);
	float row_id = floor(fabric_uv.y);
	float row_shift = mod(row_id, 2.0) * 0.5;
	vec2 stitch_uv = vec2(fract(fabric_uv.x + row_shift), fract(fabric_uv.y));

	// Tiny repeating knit loops, like a close-up fleece sweater.
	float loop_shape = sin(stitch_uv.x * 6.28318);
	float loop_rows = cos(stitch_uv.y * 6.28318);
	float knit = loop_shape * loop_rows;
	float soft_fibres = sin(fabric_uv.x * 17.0 + fabric_uv.y * 11.0)
		* sin(fabric_uv.y * 23.0 - fabric_uv.x * 7.0);

	float shade = 1.0 + knit * 0.105 * knit_strength
		+ soft_fibres * 0.035 * knit_strength;
	ALBEDO = sweater_color.rgb * shade;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
"""

func _ready() -> void:
	build_model()

func build_model() -> void:
	for child in get_children():
		child.queue_free()

	var sweater_mat := _sweater_material(body_color)
	var grey_mat := _material(accent_color)
	var dark_mat := _material(Color(0.035, 0.045, 0.06))
	var white_mat := _material(Color(0.94, 0.96, 0.93))

	# Rounded avatar with a short, close-knit sweater texture.
	_sphere("Torso", Vector3(0, 1.18, 0), Vector3(0.49, 0.63, 0.36), sweater_mat)
	_sphere("Head", Vector3(0, 2.05, -0.02), Vector3(0.43, 0.44, 0.41), sweater_mat)

	# Keep the face and chest smooth, like the reference look.
	_sphere("Face", Vector3(0, 1.96, -0.365), Vector3(0.27, 0.20, 0.095), grey_mat)
	_sphere("ChestPanel", Vector3(0, 1.22, -0.326), Vector3(0.30, 0.39, 0.075), grey_mat)

	# Long arms and rounded hands. No legs or feet.
	_limb("LeftArm", Vector3(-0.39, 1.55, 0), Vector3(-0.80, 0.72, -0.05), 0.205, sweater_mat)
	_limb("RightArm", Vector3(0.39, 1.55, 0), Vector3(0.80, 0.72, -0.05), 0.205, sweater_mat)
	_sphere("LeftHand", Vector3(-0.80, 0.68, -0.05), Vector3(0.23, 0.19, 0.23), sweater_mat)
	_sphere("RightHand", Vector3(0.80, 0.68, -0.05), Vector3(0.23, 0.19, 0.23), sweater_mat)

	for side in [-1.0, 1.0]:
		_sphere("EyeWhite", Vector3(side * 0.16, 2.12, -0.382), Vector3(0.087, 0.10, 0.055), white_mat)
		_sphere("Pupil", Vector3(side * 0.16, 2.11, -0.432), Vector3(0.039, 0.055, 0.026), dark_mat)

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

func _sweater_material(color: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = SWEATER_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("sweater_color", color)
	mat.set_shader_parameter("knit_strength", 1.0)
	return mat

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	return mat
