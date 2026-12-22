extends Node
class_name MonkRunStaffAuthorityManager

## Server-side permission gate interface.
## A trusted account backend must provide verified roles before this manager is used.
signal role_verification_requested(peer_id: int)
signal role_assigned(peer_id: int, role: String)
signal action_denied(peer_id: int, action: String)

enum Role { NONE, MODERATOR, OWNER }

var verified_roles: Dictionary = {}

func request_role_verification(peer_id: int) -> void:
	if peer_id <= 0:
		return
	role_verification_requested.emit(peer_id)

## Only call this after the trusted backend has verified the account.
func apply_verified_role(peer_id: int, role_name: String) -> void:
	# This method is called only by the dedicated server after account verification.
	if not multiplayer.is_server() or peer_id <= 0:
		return
	var role := role_name.to_lower()
	if role != "moderator" and role != "owner":
		rpc("sync_verified_role", peer_id, "none")
		return
	rpc("sync_verified_role", peer_id, role)

@rpc("authority", "call_local", "reliable")
func sync_verified_role(peer_id: int, role_name: String) -> void:
	if peer_id <= 0:
		return
	var role := role_name.to_lower()
	if role != "moderator" and role != "owner":
		verified_roles.erase(peer_id)
		role_assigned.emit(peer_id, "none")
		return
	verified_roles[peer_id] = role
	role_assigned.emit(peer_id, role)

func get_role(peer_id: int) -> String:
	return str(verified_roles.get(peer_id, "none"))

func revoke_role(peer_id: int) -> void:
	if not multiplayer.is_server() or peer_id <= 0:
		return
	rpc("sync_verified_role", peer_id, "none")

func can_perform(peer_id: int, action: String) -> bool:
	if not multiplayer.is_server():
		action_denied.emit(peer_id, action)
		return false
	var role := str(verified_roles.get(peer_id, "none"))
	if role == "owner":
		return true
	if role != "moderator":
		action_denied.emit(peer_id, action)
		return false
	var moderator_actions := ["kick", "mute", "teleport", "close_room", "reset_horror", "view_players"]
	if not moderator_actions.has(action):
		action_denied.emit(peer_id, action)
		return false
	return true

func clear_peer(peer_id: int) -> void:
	verified_roles.erase(peer_id)
