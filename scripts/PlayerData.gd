extends Node
class_name MonkRunPlayerData

## Local profile prototype. Online account sync must be implemented by a trusted server.
signal profile_changed(profile: Dictionary)
signal profile_loaded(success: bool)
signal profile_saved(success: bool)

const SAVE_PATH := "user://player_profile.json"
const DEFAULT_PROFILE := {
	"display_name": "Player",
	"colour_code": "5-5-5",
	"unlocked_cosmetics": [],
	"equipped_cosmetics": []
}
const MAX_NAME_LENGTH := 16

var profile: Dictionary = DEFAULT_PROFILE.duplicate(true)

func _ready() -> void:
	load_profile()

func set_display_name(value: String) -> bool:
	var cleaned := value.strip_edges()
	if cleaned.is_empty() or cleaned.length() > MAX_NAME_LENGTH:
		return false
	profile["display_name"] = cleaned
	_emit_changed()
	return true

func set_colour_code(value: String) -> bool:
	var parts := value.split("-")
	if parts.size() != 3:
		return false
	for part in parts:
		if not part.is_valid_int():
			return false
		var channel := int(part)
		if channel < 0 or channel > 9:
			return false
	profile["colour_code"] = "%d-%d-%d" % [int(parts[0]), int(parts[1]), int(parts[2])]
	_emit_changed()
	return true

func unlock_cosmetic(cosmetic_id: String) -> bool:
	var clean_id := cosmetic_id.strip_edges()
	if clean_id.is_empty():
		return false
	var unlocked: Array = profile.get("unlocked_cosmetics", [])
	if unlocked.has(clean_id):
		return false
	unlocked.append(clean_id)
	profile["unlocked_cosmetics"] = unlocked
	_emit_changed()
	return true

func equip_cosmetic(slot: String, cosmetic_id: String) -> bool:
	var clean_slot := slot.strip_edges()
	var clean_id := cosmetic_id.strip_edges()
	if clean_slot.is_empty():
		return false
	var unlocked: Array = profile.get("unlocked_cosmetics", [])
	if not clean_id.is_empty() and not unlocked.has(clean_id):
		return false
	var equipped: Dictionary = profile.get("equipped_cosmetics", {})
	if clean_id.is_empty():
		equipped.erase(clean_slot)
	else:
		equipped[clean_slot] = clean_id
	profile["equipped_cosmetics"] = equipped
	_emit_changed()
	return true

func get_profile() -> Dictionary:
	return profile.duplicate(true)

func load_profile() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		profile = DEFAULT_PROFILE.duplicate(true)
		profile_loaded.emit(true)
		return true
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		profile_loaded.emit(false)
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		profile = DEFAULT_PROFILE.duplicate(true)
		profile_loaded.emit(false)
		return false
	profile = DEFAULT_PROFILE.duplicate(true)
	for key in DEFAULT_PROFILE:
		if parsed.has(key):
			profile[key] = parsed[key]
	_sanitize_profile()
	profile_loaded.emit(true)
	_emit_changed()
	return true

func save_profile() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		profile_saved.emit(false)
		return false
	file.store_string(JSON.stringify(profile))
	var success := file.get_error() == OK
	file.close()
	profile_saved.emit(success)
	return success

func reset_profile() -> void:
	profile = DEFAULT_PROFILE.duplicate(true)
	_emit_changed()

func _sanitize_profile() -> void:
	if not profile.get("display_name") is String or str(profile["display_name"]).strip_edges().is_empty():
		profile["display_name"] = "Player"
	if not _is_valid_colour_code(str(profile.get("colour_code", "5-5-5"))):
		profile["colour_code"] = "5-5-5"
	if not profile.get("unlocked_cosmetics") is Array:
		profile["unlocked_cosmetics"] = []
	if not profile.get("equipped_cosmetics") is Dictionary:
		profile["equipped_cosmetics"] = {}

func _is_valid_colour_code(value: String) -> bool:
	var parts := value.split("-")
	if parts.size() != 3:
		return false
	for part in parts:
		if not part.is_valid_int() or int(part) < 0 or int(part) > 9:
			return false
	return true

func _emit_changed() -> void:
	profile_changed.emit(get_profile())
