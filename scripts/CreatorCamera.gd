extends Node3D
class_name MonkRunCreatorCamera

## Local-only picture-in-picture creator camera.
## Attach to the local player's rig. Assign follow_target and optionally the owner's camera prop scene.
## The camera preview is rendered into a private SubViewport on this client.

@export var follow_target: Node3D
@export var camera_prop_scene: PackedScene
@export var owner_peer_id := 0
@export var follow_enabled := true
@export var follow_offset := Vector3(0.0, 1.8, 3.2)
@export var look_offset := Vector3(0.0, 1.2, 0.0)
@export_range(0.1, 20.0, 0.1) var follow_smoothing := 7.0
@export_range(35.0, 100.0, 1.0) var camera_fov := 70.0
@export_range(1.0, 12.0, 0.1) var zoom_distance := 3.2
@export var preview_size := Vector2i(512, 288)
@export var preview_pixel_size := Vector2(320.0, 180.0)

var _camera: Camera3D
var _preview_viewport: SubViewport
var _preview_panel: TextureRect
var _yaw := 0.0
var _pitch := -8.0
var _local_enabled := false

func _ready() -> void:
	if owner_peer_id > 0 and multiplayer.has_multiplayer_peer() and multiplayer.get_unique_id() != owner_peer_id:
		queue_free()
		return
	_local_enabled = true
	_build_private_preview()
	if camera_prop_scene != null:
		add_child(camera_prop_scene.instantiate())

func _build_private_preview() -> void:
	var layer := CanvasLayer.new()
	layer.name = "CreatorCameraPreviewLayer"
	layer.layer = 20
	add_child(layer)

	var container := Control.new()
	container.name = "PreviewContainer"
	container.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	container.position = Vector2(-preview_pixel_size.x - 24.0, -preview_pixel_size.y - 24.0)
	container.size = preview_pixel_size
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(container)

	_preview_viewport = SubViewport.new()
	_preview_viewport.name = "CreatorCameraViewport"
	_preview_viewport.size = preview_size
	_preview_viewport.transparent_bg = false
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_preview_viewport.world_3d = get_viewport().world_3d
	container.add_child(_preview_viewport)

	_camera = Camera3D.new()
	_camera.name = "CreatorCamera3D"
	_camera.fov = camera_fov
	_camera.current = true
	_camera.near = 0.05
	_camera.far = 200.0
	_preview_viewport.add_child(_camera)

	_preview_panel = TextureRect.new()
	_preview_panel.name = "CreatorCameraPictureInPicture"
	_preview_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_panel.texture = _preview_viewport.get_texture()
	_preview_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_panel.stretch_mode = TextureRect.STRETCH_SCALE
	container.add_child(_preview_panel)

func _process(delta: float) -> void:
	if not _local_enabled or not is_instance_valid(_camera) or not is_instance_valid(follow_target):
		return
	if follow_enabled:
		var yaw_basis := Basis(Vector3.UP, _yaw)
		var pitch_basis := Basis(Vector3.RIGHT, deg_to_rad(_pitch))
		var direction := yaw_basis * pitch_basis * Vector3(0.0, 0.0, zoom_distance)
		var desired_position := follow_target.global_position + yaw_basis * follow_offset.normalized() * zoom_distance
		_camera.global_position = _camera.global_position.lerp(desired_position, 1.0 - exp(-follow_smoothing * delta))
		var look_at_position := follow_target.global_position + look_offset
		_camera.look_at(look_at_position, Vector3.UP)

## Connect these methods to the local VR controller/input actions.
func rotate_camera(yaw_delta: float, pitch_delta: float) -> void:
	_yaw = wrapf(_yaw + yaw_delta, -PI, PI)
	_pitch = clampf(_pitch + pitch_delta, -70.0, 35.0)

func set_zoom_distance(distance: float) -> void:
	zoom_distance = clampf(distance, 1.0, 12.0)

func set_follow_enabled(enabled: bool) -> void:
	follow_enabled = enabled

func set_preview_visible(enabled: bool) -> void:
	if is_instance_valid(_preview_panel):
		_preview_panel.visible = enabled
