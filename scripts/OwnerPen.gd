extends Node3D

# MonkRun owner-only pen prototype.
# Add this node to the verified owner's hand socket in the future VR rig.
# Hold the "pen_draw" input action to draw. Strokes are stored locally for this prototype.
@export var owner_account_id: String = ""
@export var stroke_color: Color = Color(0.08, 0.08, 0.08)
@export var stroke_width: float = 0.018

var drawing := false
var current_points: Array[Vector3] = []
var strokes: Array = []
var ink_root: Node3D

func _ready() -> void:
	ink_root = Node3D.new()
	ink_root.name = "Ink"
	add_child(ink_root)

func _process(_delta: float) -> void:
	# The project must add an Input Map action named "pen_draw" for the VR grip/button.
	if InputMap.has_action("pen_draw"):
		var pressed := Input.is_action_pressed("pen_draw")
		if pressed and not drawing:
			_begin_stroke()
		elif pressed and drawing:
			_continue_stroke()
		elif not pressed and drawing:
			_end_stroke()

func _begin_stroke() -> void:
	drawing = true
	current_points.clear()
	current_points.append(Vector3.ZERO)

func _continue_stroke() -> void:
	var point := Vector3.ZERO
	if current_points.is_empty() or current_points[-1].distance_to(point) > 0.01:
		current_points.append(point)
		_render_current_stroke()

func _end_stroke() -> void:
	drawing = false
	if current_points.size() >= 2:
		strokes.append(current_points.duplicate())
	current_points.clear()

func _render_current_stroke() -> void:
	# Placeholder visual stroke; replace with hand-tip tracked world-space points in the VR rig.
	if current_points.size() < 2:
		return
	var line := MeshInstance3D.new()
	var immediate := ImmediateMesh.new()
	immediate.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, _ink_material())
	for point in current_points:
		immediate.surface_add_vertex(point)
	immediate.surface_end()
	line.mesh = immediate
	ink_root.add_child(line)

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
