extends Node
class_name MonkRunSaveManager

## Local device save helper. This is not cloud or cross-device storage.
signal save_completed(slot: String, success: bool)
signal load_completed(slot: String, success: bool)

const SAVE_DIRECTORY := "user://saves"

func save_dictionary(slot: String, data: Dictionary) -> bool:
	if not _is_valid_slot(slot):
		save_completed.emit(slot, false)
		return false
	var directory_error := DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(SAVE_DIRECTORY)
	)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		save_completed.emit(slot, false)
		return false
	var file := FileAccess.open(_slot_path(slot), FileAccess.WRITE)
	if file == null:
		save_completed.emit(slot, false)
		return false
	file.store_string(JSON.stringify(data))
	var success := file.get_error() == OK
	file.close()
	save_completed.emit(slot, success)
	return success

func load_dictionary(slot: String) -> Dictionary:
	if not _is_valid_slot(slot) or not FileAccess.file_exists(_slot_path(slot)):
		load_completed.emit(slot, false)
		return {}
	var file := FileAccess.open(_slot_path(slot), FileAccess.READ)
	if file == null:
		load_completed.emit(slot, false)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		load_completed.emit(slot, false)
		return {}
	load_completed.emit(slot, true)
	return parsed

func delete_slot(slot: String) -> bool:
	if not _is_valid_slot(slot):
		return false
	if not FileAccess.file_exists(_slot_path(slot)):
		return true
	var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(_slot_path(slot)))
	return error == OK

func slot_exists(slot: String) -> bool:
	return _is_valid_slot(slot) and FileAccess.file_exists(_slot_path(slot))

func _slot_path(slot: String) -> String:
	return "%s/%s.json" % [SAVE_DIRECTORY, slot]

func _is_valid_slot(slot: String) -> bool:
	if slot.is_empty() or slot.length() > 32:
		return false
	for character in slot:
		var code := character.unicode_at(0)
		var allowed := (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or character == "_" or character == "-"
		if not allowed:
			return false
	return true
