extends Node3D

const PLAYER_MODEL_SCENE: PackedScene = preload("res://scenes/PlayerModel.tscn")

# Simple MonkRun starting point.
# This is a desktop model preview until the Quest VR player rig is added.

func _ready() -> void:
	_build_starting_area()
	_spawn_visible_player()
	_add_preview_camera()


func _build_starting_area() -> void:
	var floor := MeshInstance3D.new()
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(10.0, 0.2, 10.0)
	floor.mesh = floor_mesh
	floor.position = Vector3(0.0, -0.1, 0.0)
	floor.material_override = _make_material(Color(0.24, 0.24, 0.27))
	add_child(floor)

	var platform := MeshInstance3D.new()
	var platform_mesh := CylinderMesh.new()
	platform_mesh.top_radius = 1.15
	platform_mesh.bottom_radius = 1.15
	platform_mesh.height = 0.12
	platform.mesh = platform_mesh
	platform.position = Vector3(0.0, 0.0, 0.0)
	platform.material_override = _make_material(Color(0.12, 0.55, 0.28))
	add_child(platform)

	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.12, 0.14, 0.18)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	environment.ambient_light_energy = 1.0
	world_environment.environment = environment
	add_child(world_environment)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35.0, -25.0, 0.0)
	light.light_energy = 1.3
	add_child(light)


func _spawn_visible_player() -> void:
	var player := PLAYER_MODEL_SCENE.instantiate() as Node3D
	if player == null:
		push_error("PlayerModel.tscn could not be instantiated.")
		return

	player.name = "PlayerModelPreview"
	player.position = Vector3(0.0, 0.08, 0.0)
	player.rotation = Vector3(0.0, PI, 0.0)
	player.scale = Vector3.ONE
	add_child(player)
	player.visible = true


func _add_preview_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "PreviewCamera"
	camera.position = Vector3(0.0, 2.4, 6.5)
	camera.fov = 55.0
	camera.near = 0.05
	camera.far = 100.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.25, 0.0), Vector3.UP)
	camera.make_current()


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material
