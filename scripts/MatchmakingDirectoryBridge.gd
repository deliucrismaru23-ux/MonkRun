extends Node
class_name MonkRunMatchmakingDirectoryBridge

## Contract between LobbyCodeManager and a real matchmaking directory.
## No fake endpoint is included. Connect these signals to your hosted service.
signal publish_requested(code: String, port: int, max_players: int)
signal lookup_requested(code: String)
signal unpublish_requested(code: String)
signal directory_error(message: String)

@export var lobby_code_manager: MonkRunLobbyCodeManager

func _ready() -> void:
	if lobby_code_manager == null:
		lobby_code_manager = get_node_or_null("../LobbyCodeManager") as MonkRunLobbyCodeManager
	if lobby_code_manager != null:
		lobby_code_manager.lobby_publish_requested.connect(_on_publish_requested)
		lobby_code_manager.lobby_lookup_requested.connect(_on_lookup_requested)

## Called by a trusted backend response after code registration succeeds.
func confirm_published(code: String) -> void:
	if lobby_code_manager == null or code != lobby_code_manager.current_lobby_code:
		return

## Called by a trusted backend response. The endpoint remains internal transport data.
func resolve_lookup(code: String, connection_host: String, port: int) -> bool:
	if lobby_code_manager == null:
		return false
	return lobby_code_manager.resolve_lobby_code(code, connection_host, port)

func reject_lookup(code: String, reason: String) -> void:
	if lobby_code_manager != null:
		lobby_code_manager.reject_lobby_lookup(code, reason)

func unpublish_current_lobby() -> void:
	if lobby_code_manager == null:
		return
	var code := lobby_code_manager.get_current_lobby_code()
	if not code.is_empty():
		unpublish_requested.emit(code)
	lobby_code_manager.clear_lobby()

func _on_publish_requested(code: String, port: int, max_players: int) -> void:
	publish_requested.emit(code, port, max_players)

func _on_lookup_requested(code: String) -> void:
	lookup_requested.emit(code)
