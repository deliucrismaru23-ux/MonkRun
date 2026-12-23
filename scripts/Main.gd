extends Node3D

## Main entry scene. The owner supplies the lobby, computer, keyboard and player models.
## This script creates only attachment points and the local lobby customisation system.

@export var player_scene: PackedScene
@export var computer_model_scene: PackedScene
@export var keyboard_model_scene: PackedScene

var lobby_controller: MonkRunLobbyController

func _ready() -> void:
	_add_world_environment()
	_add_preview_camera()
	_add_lighting()
	_add_lobby()

func _add_lobby() -> void:
	lobby_controller = MonkRunLobbyController.new()
	lobby_controller.name = "LobbyController"
	lobby_controller.player_scene = _resolve_player_scene()
	lobby_controller.computer_model_scene = computer_model_scene
	lobby_controller.keyboard_model_scene = keyboard_model_scene
	add_child(lobby_controller)

func _resolve_player_scene() -> PackedScene:
	if player_scene != null:
		return player_scene
	var model_path := "res://models/player/MonkRunPlayer.glb"
	if ResourceLoader.exists(model_path):
		var loaded := load(model_path)
		if loaded is PackedScene:
			return loaded as PackedScene
	return null

func _add_world_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.025, 0.035)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	environment.ambient_light_energy = 0.8
	world_environment.environment = environment
	add_child(world_environment)

func _add_preview_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "PreviewCamera"
	camera.position = Vector3(0.0, 2.0, 6.0)
	camera.fov = 70.0
	camera.near = 0.05
	camera.far = 100.0
	add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.make_current()

func _add_lighting() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35.0, -25.0, 0.0)
	light.light_energy = 1.0
	add_child(light)
