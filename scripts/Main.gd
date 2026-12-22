extends Node3D

const PLAYER_MODEL_SCENE: PackedScene = preload("res://scenes/PlayerModel.tscn")

# MonkRun - first visual prototype.
# This is a simple 3D spawn area. VR locomotion and networking come later.

func _ready() -> void:
	_build_spawn_area()
	_build_mode_wall()
	_build_player_preview()


func _build_spawn_area() -> void:
	var floor := MeshInstance3D.new()
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(12.0, 0.2, 12.0)
	floor.mesh = floor_mesh
	floor.position = Vector3(0.0, -0.1, 0.0)
	floor.material_override = _make_material(Color(0.22, 0.22, 0.22))
	add_child(floor)

	var wall := MeshInstance3D.new()
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(9.0, 4.0, 0.25)
	wall.mesh = wall_mesh
	wall.position = Vector3(0.0, 2.0, -4.0)
	wall.material_override = _make_material(Color(0.35, 0.35, 0.35))
	add_child(wall)

	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.68, 0.72)
	env.ambient_light_energy = 0.8
	environment.environment = env
	add_child(environment)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
	light.light_energy = 1.0
	add_child(light)


func _build_mode_wall() -> void:
	var modes := [
		{"name": "HORROR", "x": -2.5},
		{"name": "MONSTER", "x": 0.0},
		{"name": "INFECTION TAG", "x": 2.5}
	]

	for mode in modes:
		var button := MeshInstance3D.new()
		var button_mesh := BoxMesh.new()
		button_mesh.size = Vector3(1.7, 0.75, 0.18)
		button.mesh = button_mesh
		button.position = Vector3(mode["x"], 2.15, -3.78)
		button.material_override = _make_material(Color(0.1, 0.8, 0.2))
		add_child(button)

		var label := Label3D.new()
		label.text = mode["name"]
		label.font_size = 48
		label.pixel_size = 0.004
		label.position = Vector3(mode["x"], 1.45, -3.72)
		label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		add_child(label)


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


func _build_player_preview() -> void:
	# Show the current player model in the main prototype scene.
	var player := PLAYER_MODEL_SCENE.instantiate() as Node3D
	player.name = "PlayerModelPreview"
	player.position = Vector3(0.0, 0.0, 0.7)
	player.rotation.y = PI
	add_child(player)

	# A temporary desktop preview camera; the VR camera rig will replace this later.
	var camera := Camera3D.new()
	camera.name = "PreviewCamera"
	camera.position = Vector3(0.0, 2.7, 7.0)
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.2, 0.7), Vector3.UP)
