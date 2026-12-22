extends Node3D

func _ready() -> void:
	var player := get_node_or_null("PlayerTestTarget") as Node3D
	if player:
		player.add_to_group("player")

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 3.2, 9.0)
	camera.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
	camera.current = true
	add_child(camera)

	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.012, 0.008, 0.018)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.16, 0.12, 0.2)
	environment.ambient_light_energy = 0.45
	world.environment = environment
	add_child(world)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 5.0, 1.0)
	light.light_color = Color(0.55, 0.28, 0.35)
	light.light_energy = 2.0
	light.omni_range = 14.0
	add_child(light)
