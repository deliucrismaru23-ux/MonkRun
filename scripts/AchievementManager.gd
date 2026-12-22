extends Node
class_name MonkRunAchievementManager

## Local achievement tracking. Online rewards must be granted by the game server.
signal achievement_unlocked(achievement_id: String)
signal achievement_progress_changed(achievement_id: String, current: int, target: int)

const SAVE_PATH := "user://achievements.json"
var progress: Dictionary = {}
var unlocked: Array[String] = []

func _ready() -> void:
	load_data()

func define_achievement(achievement_id: String, target: int) -> void:
	if achievement_id.strip_edges().is_empty() or target <= 0:
		return
	if not progress.has(achievement_id):
		progress[achievement_id] = {"current": 0, "target": target}

func add_progress(achievement_id: String, amount: int = 1) -> bool:
	if amount <= 0 or not progress.has(achievement_id) or unlocked.has(achievement_id):
		return false
	var data: Dictionary = progress[achievement_id]
	data["current"] = mini(int(data["target"]), int(data["current"]) + amount)
	progress[achievement_id] = data
	achievement_progress_changed.emit(achievement_id, int(data["current"]), int(data["target"]))
	if int(data["current"]) >= int(data["target"]):
		unlocked.append(achievement_id)
		achievement_unlocked.emit(achievement_id)
	save_data()
	return true

func is_unlocked(achievement_id: String) -> bool:
	return unlocked.has(achievement_id)

func get_progress(achievement_id: String) -> Dictionary:
	return progress.get(achievement_id, {}).duplicate(true)

func save_data() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"progress": progress, "unlocked": unlocked}))
	var success := file.get_error() == OK
	file.close()
	return success

func load_data() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return true
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return false
	progress = parsed.get("progress", {}) if parsed.get("progress", {}) is Dictionary else {}
	var saved_unlocked = parsed.get("unlocked", [])
	unlocked.clear()
	if saved_unlocked is Array:
		for item in saved_unlocked:
			unlocked.append(str(item))
	return true
