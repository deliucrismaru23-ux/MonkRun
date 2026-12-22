extends Node
class_name MonkRunHorrorObjectiveManager

## Tracks objective state only; connect your own puzzle scenes and UI to the signals.
signal objectives_loaded(total: int)
signal objective_started(objective_id: String)
signal objective_completed(objective_id: String, completed_count: int, total: int)
signal objective_failed(objective_id: String, reason: String)
signal all_objectives_completed
signal progress_changed(completed_count: int, total: int)

var objectives: Dictionary = {}
var objective_order: Array[String] = []
var completed_count := 0
var active := false

func configure_objectives(definitions: Array[Dictionary]) -> bool:
	var new_objectives: Dictionary = {}
	var new_order: Array[String] = []
	for definition in definitions:
		var objective_id := str(definition.get("id", "")).strip_edges()
		if objective_id.is_empty() or new_objectives.has(objective_id):
			return false
		new_objectives[objective_id] = {
			"title": str(definition.get("title", objective_id)),
			"description": str(definition.get("description", "")),
			"required": bool(definition.get("required", true)),
			"completed": false,
			"started": false
		}
		new_order.append(objective_id)
	objectives = new_objectives
	objective_order = new_order
	completed_count = 0
	active = true
	objectives_loaded.emit(objective_order.size())
	progress_changed.emit(0, objective_order.size())
	return true

func start_objective(objective_id: String) -> bool:
	if not active or not objectives.has(objective_id):
		return false
	var data: Dictionary = objectives[objective_id]
	if data["completed"]:
		return false
	data["started"] = true
	objectives[objective_id] = data
	objective_started.emit(objective_id)
	return true

func complete_objective(objective_id: String) -> bool:
	if not active or not objectives.has(objective_id):
		return false
	var data: Dictionary = objectives[objective_id]
	if data["completed"]:
		return false
	data["completed"] = true
	data["started"] = true
	objectives[objective_id] = data
	completed_count += 1
	objective_completed.emit(objective_id, completed_count, objective_order.size())
	progress_changed.emit(completed_count, objective_order.size())
	if _all_required_completed():
		active = false
		all_objectives_completed.emit()
	return true

func fail_objective(objective_id: String, reason: String) -> bool:
	if not active or not objectives.has(objective_id):
		return false
	objective_failed.emit(objective_id, reason)
	return true

func reset_objectives() -> void:
	for objective_id in objective_order:
		var data: Dictionary = objectives[objective_id]
		data["completed"] = false
		data["started"] = false
		objectives[objective_id] = data
	completed_count = 0
	active = not objectives.is_empty()
	progress_changed.emit(0, objective_order.size())

func get_objective(objective_id: String) -> Dictionary:
	return objectives.get(objective_id, {}).duplicate(true)

func get_all_objectives() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for objective_id in objective_order:
		result.append(objectives[objective_id].duplicate(true))
	return result

func get_remaining_count() -> int:
	return maxi(0, objective_order.size() - completed_count)

func _all_required_completed() -> bool:
	for objective_id in objective_order:
		var data: Dictionary = objectives[objective_id]
		if bool(data["required"]) and not bool(data["completed"]):
			return false
	return true
