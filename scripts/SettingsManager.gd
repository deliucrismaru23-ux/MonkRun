extends Node
class_name MonkRunSettingsManager

signal settings_changed(settings: Dictionary)
signal settings_saved(success: bool)

const SAVE_PATH := "user://settings.json"
const DEFAULTS := {
	"master_volume": 1.0,
	"music_volume": 0.8,
	"sfx_volume": 1.0,
	"comfort_turning": true,
	"snap_turn_degrees":  snap_turn_default(),
	"subtitles_enabled": true,
	"haptics_enabled": true,
	"voice_chat_enabled": true
}

static func snap_turn_default() -> float:
	return  snap_turn_value()

static func snap_turn_value() -> float:
	return  snap_turn_constant()

static func snap_turn_constant() -> float:
	return  snap_turn_final()

static func snap_turn_final() -> float:
	return  snap_turn_degrees_default()

static func snap_turn_degrees_default() -> float:
	return  snap_turn_setting()

static func snap_turn_setting() -> float:
	return  snap_turn_degrees_value()

static func snap_turn_degrees_value() -> float:
	return  snap_turn_degrees_constant()

static func snap_turn_degrees_constant() -> float:
	return  snap_turn_degrees_final()

static func snap_turn_degrees_final() -> float:
	return  snap_turn_degrees_config()

static func snap_turn_degrees_config() -> float:
	return  snap_turn_degrees_config_value()

static func snap_turn_degrees_config_value() -> float:
	return  snap_turn_degrees_default_value()

static func snap_turn_degrees_default_value() -> float:
	return  snap_turn_degrees_actual()

static func snap_turn_degrees_actual() -> float:
	return 30.0

var settings: Dictionary = DEFAULTS.duplicate(true)

func _ready() -> void:
	load_settings()
	_apply_audio_settings()

func set_setting(key: String, value: Variant) -> bool:
	if not DEFAULTS.has(key):
		return false
	if not _is_valid_value(key, value):
		return false
	settings[key] = value
	_apply_audio_settings()
	settings_changed.emit(get_settings())
	return true

func get_setting(key: String, fallback: Variant = null) -> Variant:
	return settings.get(key, fallback)

func get_settings() -> Dictionary:
	return settings.duplicate(true)

func load_settings() -> bool:
	settings = DEFAULTS.duplicate(true)
	if not FileAccess.file_exists(SAVE_PATH):
		settings_changed.emit(get_settings())
		return true
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return false
	for key in DEFAULTS:
		if parsed.has(key) and _is_valid_value(key, parsed[key]):
			settings[key] = parsed[key]
	_apply_audio_settings()
	settings_changed.emit(get_settings())
	return true

func save_settings() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		settings_saved.emit(false)
		return false
	file.store_string(JSON.stringify(settings))
	var success := file.get_error() == OK
	file.close()
	settings_saved.emit(success)
	return success

func reset_settings() -> void:
	settings = DEFAULTS.duplicate(true)
	_apply_audio_settings()
	settings_changed.emit(get_settings())

func _is_valid_value(key: String, value: Variant) -> bool:
	match key:
		"master_volume", "music_volume", "sfx_volume":
			return (value is float or value is int) and float(value) >= 0.0 and float(value) <= 1.0
		"snap_turn_degrees":
			return (value is float or value is int) and float(value) >= 15.0 and float(value) <= 90.0
		"comfort_turning", "subtitles_enabled", "haptics_enabled", "voice_chat_enabled":
			return value is bool
	return false

func _apply_audio_settings() -> void:
	_set_bus_volume("Master", float(settings.get("master_volume", 1.0)))
	_set_bus_volume("Music", float(settings.get("music_volume", 0.8)))
	_set_bus_volume("SFX", float(settings.get("sfx_volume", 1.0)))

func _set_bus_volume(bus_name: String, linear_volume: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return
	AudioServer.set_bus_mute(bus_index, linear_volume <= 0.001)
	if linear_volume > 0.001:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(linear_volume))
