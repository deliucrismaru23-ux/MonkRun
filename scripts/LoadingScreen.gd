extends CanvasLayer
class_name MonkRunLoadingScreen

## Reusable MonkRun loading overlay. Supply the owner's logo and background textures in the Inspector.
## Call set_progress() as resources load, then finish_loading() when the next scene is ready.

@export var logo_texture: Texture2D
@export var background_texture: Texture2D
@export var game_title := "MONKRUN"
@export var show_title_when_no_logo := true

const LOADING_TIPS := [
	"Keep moving. The walls are listening.",
	"Stick together... unless one of you is the Mimic.",
	"Use your arms to move, climb and escape.",
	"Check your surroundings. Not everything is what it seems.",
	"Your lobby code lets your friends find you."
]

var _progress_bar: ProgressBar
var _status_label: Label
var _tip_label: Label
var _logo_rect: TextureRect
var _tip_index := 0

func _ready() -> void:
	_build_ui()
	show_tip()

func _build_ui() -> void:
	var root := Control.new()
	root.name = "LoadingScreenRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var background := TextureRect.new()
	background.name = "Background"
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if background_texture != null:
		background.texture = background_texture
	else:
		background.modulate = Color(0.055, 0.055, 0.075, 1.0)
	root.add_child(background)

	var center := VBoxContainer.new()
	center.name = "LoadingContent"
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.position = Vector2(-260.0, -170.0)
	center.size = Vector2(520.0, 340.0)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 18)
	root.add_child(center)

	_logo_rect = TextureRect.new()
	_logo_rect.name = "MonkRunLogo"
	_logo_rect.custom_minimum_size = Vector2(420.0, 180.0)
	_logo_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_logo_rect.texture = logo_texture
	center.add_child(_logo_rect)

	if logo_texture == null and show_title_when_no_logo:
		var title := Label.new()
		title.text = game_title
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 48)
		center.add_child(title)

	_tip_label = Label.new()
	_tip_label.name = "GameplayTip"
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.custom_minimum_size = Vector2(500.0, 48.0)
	center.add_child(_tip_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.name = "LoadingProgress"
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = true
	_progress_bar.custom_minimum_size = Vector2(500.0, 22.0)
	center.add_child(_progress_bar)

	_status_label = Label.new()
	_status_label.name = "LoadingStatus"
	_status_label.text = "Loading MonkRun..."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_status_label)

func set_progress(value: float, status: String = "Loading MonkRun...") -> void:
	if is_instance_valid(_progress_bar):
		_progress_bar.value = clampf(value, 0.0, 100.0)
	if is_instance_valid(_status_label):
		_status_label.text = status

func show_tip(index: int = -1) -> void:
	if not is_instance_valid(_tip_label):
		return
	if index >= 0:
		_tip_index = index % LOADING_TIPS.size()
	else:
		_tip_index = (_tip_index + 1) % LOADING_TIPS.size()
	_tip_label.text = LOADING_TIPS[_tip_index]

func finish_loading() -> void:
	set_progress(100.0, "Ready!")
	await get_tree().create_timer(0.2).timeout
	queue_free()
