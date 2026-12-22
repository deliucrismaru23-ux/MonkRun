extends Node3D
class_name PlayerModel

@export var body_color := Color(0.055, 0.055, 0.075)
@export var accent_color := Color(0.48, 0.49, 0.52)

const FUR_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 fur_color : source_color = vec4(0.055, 0.055, 0.075, 1.0);
uniform float fur_amount : hint_range(0.0, 1.0) = 0.75;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 fur_uv = UV * vec2(210.0, 260.0);
	float fibres = noise21(fur_uv) * 0.65
		+ noise21(fur_uv * 2.7) * 0.25
		+ noise21(fur_uv * 7.0) * 0.10;
	float fine_fuzz = noise21(fur_uv * vec2(1.0, 5.0));
	float shade = 0.90 + fibres * 0.16 * fur_amount
		+ fine_fuzz * 0.035 * fur_amount;
	ALBEDO = fur_color.rgb * shade;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
"""

func _ready() -> void:
	build_model()

func build_model() -> void:
	for child in get_children():
		child.queue_free()

	var fur := _fur_material(body_color)
	var grey := _plain_material(accent_color)
	var dark := _plain_material(Color(0.012, 0.014, 0.019))
	var eye_white := _plain_material(Color(0.96, 0.97, 0.98))
	var eye_ring := _plain_material(Color(0.20, 0.21, 0.23))

	# Compact gorilla torso with broad shoulders and a rounded head.
	_sphere("Torso", Vector3(0, 1.22, 0.02), Vector3(0.57, 0.68, 0.39), fur)
	_sphere("Shoulders", Vector3(0, 1.62, 0.015), Vector3(0.73, 0.34, 0.39), fur)
	_sphere("Head", Vector3(0, 2.13, -0.035), Vector3(0.49, 0.51, 0.45), fur)

	# Flat grey gorilla face, muzzle and chest patch.
	_sphere("FaceMask", Vector3(0, 2.08, -0.425), Vector3(0.345, 0.335, 0.105), grey)
	_sphere("Muzzle", Vector3(0, 1.91, -0.505), Vector3(0.205, 0.205, 0.13), grey)
	_sphere("Jaw", Vector3(0, 1.805, -0.475), Vector3(0.16, 0.085, 0.095), grey)
	_sphere("ChestPatch", Vector3(0, 1.22, -0.355), Vector3(0.365, 0.49, 0.075), grey)

	# Large round eyes with dark rims, bright whites and black pupils.
	for side in [-1.0, 1.0]:
		var eye_x: float = side * 0.185
		_sphere("EyeRim", Vector3(eye_x, 2.22, -0.51), Vector3(0.145, 0.16, 0.055), eye_ring)
		_sphere("EyeWhite", Vector3(eye_x, 2.22, -0.555), Vector3(0.119, 0.132, 0.045), eye_white)
		_sphere("Pupil", Vector3(eye_x, 2.22, -0.592), Vector3(0.078, 0.095, 0.032), dark)
		_sphere("EyeGlint", Vector3(eye_x - 0.025, 2.26, -0.619), Vector3(0.022, 0.026, 0.012), eye_white)

	# Long sloping gorilla arms: upper arm, forearm, palm and four fingers.
	for side in [-1.0, 1.0]:
		var shoulder := Vector3(side * 0.52, 1.62, 0.0)
		var elbow := Vector3(side * 0.91, 1.12, -0.015)
		var wrist := Vector3(side * 1.20, 0.40, -0.12)
		_limb("UpperArm", shoulder, elbow, 0.245, fur)
		_limb("Forearm", elbow, wrist, 0.205, fur)
		_sphere("Palm", Vector3(side * 1.22, 0.29, -0.19), Vector3(0.22, 0.13, 0.22), fur)

		for finger in range(4):
			var spread := float(finger) - 1.5
			var start := Vector3(side * 1.22 + spread * 0.085, 0.27, -0.31)
			var end := Vector3(side * 1.22 + spread * 0.12, 0.12, -0.38)
			_limb("Finger", start, end, 0.052, fur)

	# Deliberately no legs or feet: this is an arms-only VR avatar.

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

func _fur_material(color: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = FUR_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("fur_color", color)
	mat.set_shader_parameter("fur_amount", 0.85)
	return mat

func _plain_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.96
	return mat
