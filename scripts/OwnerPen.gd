extends Node3D
class_name OwnerPen

# Attach this node to the verified owner's hand/tool socket.
# Assign PenTip to a Marker3D at the physical tip of the pen.
# The server must verify ownership before this tool is enabled.

signal autograph_saved(player_account_id: String, success: bool)

@export var owner_account_id: String = ""
@export var pen_tip: Node3D
@export var draw_action: StringName = &"pen_draw"
@export var stroke_color: Color = Color(0.08, 0.08, 0.08)
@export_range(0.002, 0.05, 0.001) var stroke_width: float = 0.018

var drawing := false
var current_points: Array[Vector3] = []
var strokes: Array = []
var ink_root: Node3D
var drawing_enabled := false

func _ready() -> void:
	ink_root = Node3D.new()
	ink_root.name = "Ink"
	add_child(ink_root)
	# Drawing stays disabled until the real tracked pen tip is assigned.
	drawing_enabled = pen_tip != null

func _process(_delta: float) -> void:
	if not drawing_enabled or not is_instance_valid(pen_tip):
		if drawing:
			_end_stroke()
		return
	if not InputMap.has_action(draw_action):
		return

	var pressed := Input.is_action_pressed(draw_action)
	if pressed and not drawing:
		_begin_stroke()
	elif pressed and drawing:
		_continue_stroke()
	elif not pressed and drawing:
		_end_stroke()

func set_drawing_enabled(enabled: bool) -> void:
	drawing_enabled = enabled and pen_tip != null and is_instance_valid(pen_tip)
	if not drawing_enabled and drawing:
		_end_stroke()

func _get_tip_local_position() -> Vector3:
	return ink_root.to_local(pen_tip.global_position)

func _begin_stroke() -> void:
	if pen_tip == null or not is_instance_valid(pen_tip):
		return
	drawing = true
	current_points.clear()
	current_points.append(_get_tip_local_position())

func _continue_stroke() -> void:
	if pen_tip == null or not is_instance_valid(pen_tip):
		_end_stroke()
		return
	var point := _get_tip_local_position()
	if current_points.is_empty() or current_points[-1].distance_to(point) >= 0.008:
		current_points.append(point)

func _end_stroke() -> void:
	drawing = false
	if current_points.size() >= 2:
		var completed := current_points.duplicate()
		strokes.append(completed)
		_render_stroke(completed)
	current_points.clear()

func _render_stroke(points: Array[Vector3]) -> void:
	var line := MeshInstance3D.new()
	line.name = "AutographStroke"
	var immediate := ImmediateMesh.new()
	immediate.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, _ink_material())
	for point in points:
		immediate.surface_add_vertex(point)
	immediate.surface_end()
	line.mesh = immediate
	ink_root.add_child(line)

# Local prototype save only. Online permanent signatures require server storage
# and server-side owner verification; this function does not provide that.
func save_autograph(player_account_id: String, signature_label: String = "Owner autograph") -> bool:
	if owner_account_id.is_empty() or player_account_id.is_empty():
		return false
	var record := {
		"owner_account_id": owner_account_id,
		"player_account_id": player_account_id,
		"signature_label": signature_label,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"strokes": _strokes_to_arrays()
	}
	var path := "user://autographs.json"
	var collection: Array = []
	if FileAccess.file_exists(path):
		var read_file := FileAccess.open(path, FileAccess.READ)
		if read_file:
			var parsed = JSON.parse_string(read_file.get_as_text())
			if parsed is Array:
				collection = parsed
	collection.append(record)
	var write_file := FileAccess.open(path, FileAccess.WRITE)
	if write_file == null:
		return false
	write_file.store_string(JSON.stringify(collection))
	return true

func _strokes_to_arrays() -> Array:
	var result: Array = []
	for stroke in strokes:
		var points: Array = []
		for point in stroke:
			points.append([point.x, point.y, point.z])
		result.append(points)
	return result

func _ink_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = stroke_color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
