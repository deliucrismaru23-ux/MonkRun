extends Node
class_name MonkRunRoundTimer

signal time_changed(seconds_remaining: float)
signal timer_finished

@export var duration_seconds := 300.0
@export var auto_start := false

var running := false
var remaining := 0.0

func _ready() -> void:
	remaining = maxf(0.0, duration_seconds)
	if auto_start:
		start()

func _process(delta: float) -> void:
	if not running:
		return
	remaining = maxf(0.0, remaining - delta)
	time_changed.emit(remaining)
	if remaining <= 0.0:
		running = false
		timer_finished.emit()

func start(seconds: float = -1.0) -> void:
	remaining = maxf(0.0, duration_seconds if seconds < 0.0 else seconds)
	running = remaining > 0.0
	time_changed.emit(remaining)
	if not running:
		timer_finished.emit()

func pause() -> void:
	running = false

func resume() -> void:
	running = remaining > 0.0

func reset(seconds: float = -1.0) -> void:
	remaining = maxf(0.0, duration_seconds if seconds < 0.0 else seconds)
	running = false
	time_changed.emit(remaining)

func get_formatted_time() -> String:
	var total := ceili(remaining)
	return "%02d:%02d" % [total / 60, total % 60]
