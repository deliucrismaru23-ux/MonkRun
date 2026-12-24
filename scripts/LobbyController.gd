extends Node3D
class_name MonkRunLobbyController

## Lobby attachment points for the owner's models. No meshes are generated here.
## Assign the player's complete scene and the computer/keyboard scenes in the Inspector.

signal local_player_ready(player: Node3D)
signal player_colour_changed(code: String, colour: Color)

@export var player_scene: PackedScene
@export var computer_model_scene: PackedScene
@export var keyboard_model_scene: PackedScene
@export var player_spawn_transform := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0))
@export var computer_position := Vector3(0.0, 1.0, -1.6)
@export var keyboard_position := Vector3(0.0, 0.82, -1.15)

## Mesh, node, or material names containing these words are never colour-tinted.
## Name the face/belly mesh or material accordingly in your imported model.
@export var protected_colour_keywords: PackedStringArray = ["face", "belly"]

const PROFILE_PATH := "user://monkrun_lobby_profile.json"
var local_player: Node3D
var computer_ui: MonkRunLobbyComputer
var colour_code := "5-5-5"

func _ready() -> void:
	_add_model_mounts()
	_load_profile()
	_spawn_local_player()
	_add_computer_ui()

func _add_model_mounts() -> void:
	var computer_mount := Node3D.new()
	computer_mount.name = "ComputerModelMount"
	computer_mount.position = computer_position
	add_child(computer_mount)
	if computer_model_scene != null:
		computer_mount.add_child(computer_model_scene.instantiate())

	var keyboard_mount := Node3D.new()
	keyboard_mount.name = "KeyboardModelMount"
	keyboard_mount.position = keyboard_position
	add_child(keyboard_mount)
	if keyboard_model_scene != null:
		keyboard_mount.add_child(keyboard_model_scene.instantiate())

	var spawn_marker := Marker3D.new()
	spawn_marker.name = "LocalPlayerSpawn"
	spawn_marker.transform = player_spawn_transform
	add_child(spawn_marker)

func _spawn_local_player() -> void:
	if player_scene == null:
		push_warning("LobbyController: assign the player's complete scene in the Inspector. The lobby and colour computer can still be tested.")
		return
	var instance := player_scene.instantiate()
	if not instance is Node3D:
		instance.queue_free()
		push_error("LobbyController: player_scene root must inherit Node3D.")
		return
	local_player = instance as Node3D
	local_player.name = "LocalPlayer"
	add_child(local_player)
	local_player.transform = player_spawn_transform
	local_player.set_meta("colour_code", colour_code)
	_apply_player_colour(local_player, colour_code)
	local_player_ready.emit(local_player)

func _add_computer_ui() -> void:
	computer_ui = MonkRunLobbyComputer.new()
	computer_ui.name = "LobbyComputerUI"
	add_child(computer_ui)
	computer_ui.colour_code_submitted.connect(_on_colour_submitted)
	computer_ui.set_current_colour(colour_code)

func _on_colour_submitted(code: String) -> void:
	colour_code = code
	_save_profile()
	if is_instance_valid(local_player):
		local_player.set_meta("colour_code", colour_code)
		_apply_player_colour(local_player, colour_code)
	var values := code.split("-")
	var tint := Color(float(values[0]) / 9.0, float(values[1]) / 9.0, float(values[2]) / 9.0)
	player_colour_changed.emit(code, tint)

func _apply_player_colour(root: Node, code: String) -> void:
	var values := code.split("-")
	if values.size() != 3:
		return
	var tint := Color(float(values[0]) / 9.0, float(values[1]) / 9.0, float(values[2]) / 9.0)
	_apply_colour_recursive(root, tint)

func _apply_colour_recursive(node: Node, tint: Color) -> void:
	if _is_colour_protected(node.name):
		return

	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var surface_name: String = str(mesh_instance.mesh.surface_get_name(surface_index))
				var source: Material = mesh_instance.get_active_material(surface_index)

				# Keep specifically named face/belly surfaces and materials unchanged.
				if _is_colour_protected(surface_name):
					continue
				if source != null and _is_colour_protected(source.resource_name):
					continue

				var material: Material
				if source is StandardMaterial3D:
					material = (source as StandardMaterial3D).duplicate()
					(material as StandardMaterial3D).albedo_color = tint
				elif source is ORMMaterial3D:
					material = (source as ORMMaterial3D).duplicate()
					(material as ORMMaterial3D).albedo_color = tint
				else:
					var standard := StandardMaterial3D.new()
					standard.albedo_color = tint
					material = standard
				mesh_instance.set_surface_override_material(surface_index, material)

	for child in node.get_children():
		_apply_colour_recursive(child, tint)


func _is_colour_protected(value: String) -> bool:
	var lowered := value.to_lower()
	for keyword in protected_colour_keywords:
		if not keyword.strip_edges().is_empty() and keyword.to_lower() in lowered:
			return true
	return false

func _load_profile() -> void:
	if not FileAccess.file_exists(PROFILE_PATH):
		return
	var file := FileAccess.open(PROFILE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		var saved := str(parsed.get("colour_code", "5-5-5"))
		if _is_valid_code(saved):
			colour_code = saved

func _save_profile() -> void:
	var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the local colour profile.")
		return
	file.store_string(JSON.stringify({"colour_code": colour_code}))
	file.close()

func _is_valid_code(value: String) -> bool:
	var parts := value.split("-")
	if parts.size() != 3:
		return false
	for part in parts:
		if not part.is_valid_int() or int(part) < 0 or int(part) > 9:
			return false
	return true

func open_computer() -> void:
	if is_instance_valid(computer_ui):
		computer_ui.open_computer()
