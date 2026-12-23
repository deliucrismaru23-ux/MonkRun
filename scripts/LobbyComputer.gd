extends CanvasLayer
class_name MonkRunLobbyComputer

## On-screen computer interface. The user supplies the 3D computer and keyboard models.
signal colour_code_submitted(code: String)
signal computer_closed

var panel: PanelContainer
var colour_input: LineEdit
var status_label: Label
var preview: ColorRect

func _ready() -> void:
	_build_interface()

func _build_interface() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	panel = PanelContainer.new()
	panel.name = "LobbyComputerPanel"
	panel.custom_minimum_size = Vector2(420, 300)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-210, -150)
	root.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	panel.add_child(layout)

	var heading := Label.new()
	heading.text = "MONKRUN  /  PLAYER CUSTOMISATION"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(heading)

	var description := Label.new()
	description.text = "Enter your colour code (R-G-B). Each value is 0–9."
	layout.add_child(description)

	colour_input = LineEdit.new()
	colour_input.placeholder_text = "Example: 9-4-7"
	colour_input.text = "5-5-5"
	colour_input.max_length = 5
	colour_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(colour_input)

	preview = ColorRect.new()
	preview.custom_minimum_size = Vector2(0, 42)
	preview.color = Color(0.5, 0.5, 0.5)
	layout.add_child(preview)

	var apply_button := Button.new()
	apply_button.text = "APPLY COLOUR"
	apply_button.pressed.connect(_submit_colour)
	layout.add_child(apply_button)

	status_label = Label.new()
	status_label.text = "Your colour is saved on this device."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(status_label)

	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(_close)
	layout.add_child(close_button)

	colour_input.text_changed.connect(_preview_colour)
	_preview_colour(colour_input.text)

func set_current_colour(code: String) -> void:
	if is_instance_valid(colour_input):
		colour_input.text = code
		_preview_colour(code)

func _preview_colour(value: String) -> void:
	var parsed := _parse_code(value)
	if parsed.is_empty():
		preview.color = Color(0.18, 0.18, 0.18)
		return
	preview.color = Color(float(parsed[0]) / 9.0, float(parsed[1]) / 9.0, float(parsed[2]) / 9.0)

func _submit_colour() -> void:
	var parsed := _parse_code(colour_input.text)
	if parsed.is_empty():
		status_label.text = "Invalid code. Use three values from 0 to 9, e.g. 9-4-7."
		return
	var code := "%d-%d-%d" % [parsed[0], parsed[1], parsed[2]]
	colour_input.text = code
	colour_code_submitted.emit(code)
	status_label.text = "Colour applied: " + code

func _parse_code(value: String) -> Array:
	var parts := value.strip_edges().split("-")
	if parts.size() != 3:
		return []
	var result: Array[int] = []
	for part in parts:
		if part.is_empty() or not part.is_valid_int():
			return []
		var channel := int(part)
		if channel < 0 or channel > 9:
			return []
		result.append(channel)
	return result

func _close() -> void:
	visible = false
	computer_closed.emit()

func open_computer() -> void:
	visible = true
	if is_instance_valid(colour_input):
		colour_input.grab_focus()
