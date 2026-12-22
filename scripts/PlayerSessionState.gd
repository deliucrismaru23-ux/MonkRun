extends Node
class_name MonkRunPlayerSessionState

## Runtime-only state for a connected player. Persistent profile data belongs in PlayerData.
signal session_state_changed(peer_id: int, state: Dictionary)

var sessions: Dictionary = {}

func add_session(peer_id: int, display_name: String, colour_code: String) -> bool:
	if peer_id <= 0 or sessions.has(peer_id):
		return false
	sessions[peer_id] = {
		"display_name": display_name.strip_edges().substr(0, 16),
		"colour_code": colour_code,
		"team": "neutral",
		"ready": false,
		"alive": true,
		"anonymous": false
	}
	session_state_changed.emit(peer_id, get_session(peer_id))
	return true

func update_session(peer_id: int, key: String, value: Variant) -> bool:
	if not sessions.has(peer_id):
		return false
	var allowed := ["display_name", "colour_code", "team", "ready", "alive", "anonymous"]
	if not allowed.has(key):
		return false
	sessions[peer_id][key] = value
	session_state_changed.emit(peer_id, get_session(peer_id))
	return true

func remove_session(peer_id: int) -> void:
	if sessions.erase(peer_id):
		session_state_changed.emit(peer_id, {})

func get_session(peer_id: int) -> Dictionary:
	return sessions.get(peer_id, {}).duplicate(true)

func get_all_sessions() -> Dictionary:
	return sessions.duplicate(true)

func clear_sessions() -> void:
	sessions.clear()
