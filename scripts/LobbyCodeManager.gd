extends Node
class_name MonkRunLobbyCodeManager

## Player-facing multiplayer uses lobby codes only.
## A trusted matchmaking service maps each code to the hidden connection endpoint.
## Players never enter, copy, or see an IP address in this flow.

signal lobby_code_created(code: String)
signal lobby_publish_requested(code: String, port: int, max_players: int)
signal lobby_lookup_requested(code: String)
signal lobby_join_started(code: String)
signal lobby_code_error(message: String)

@export var network_manager: MonkRunNetworkManager
@export_range(4, 8, 1) var code_length := 6
@export_range(2, 20, 1) var max_players := 20
@export var default_port := 24560

const CODE_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var current_lobby_code := ""
var pending_join_code := ""

func _ready() -> void:
	add_to_group("lobby_code_manager")
	if network_manager == null:
		network_manager = get_node_or_null("../NetworkManager") as MonkRunNetworkManager

## Hosts a session and asks the matchmaking service to register its code.
## The service handles the network endpoint privately.
func create_lobby_code() -> String:
	if network_manager == null:
		lobby_code_error.emit("NetworkManager is not assigned.")
		return ""
	if not network_manager.is_hosting:
		var result := network_manager.host_game(default_port)
		if result != OK:
			lobby_code_error.emit("Could not create the lobby.")
			return ""
	current_lobby_code = _generate_code()
	lobby_code_created.emit(current_lobby_code)
	lobby_publish_requested.emit(current_lobby_code, default_port, max_players)
	return current_lobby_code

## Players enter only the lobby code. The directory resolves it in the background.
func join_lobby_code(raw_code: String) -> bool:
	var code := _clean_code(raw_code)
	if not _is_valid_code(code):
		lobby_code_error.emit("Enter a valid %d-character lobby code." % code_length)
		return false
	if network_manager == null:
		lobby_code_error.emit("NetworkManager is not assigned.")
		return false
	pending_join_code = code
	lobby_lookup_requested.emit(code)
	return true

## Internal callback for the trusted matchmaking service.
## connection_host is transport data only; never display it in player UI.
func resolve_lobby_code(code: String, connection_host: String, port: int = 24560) -> bool:
	var clean_code := _clean_code(code)
	if clean_code != pending_join_code or not _is_valid_code(clean_code):
		return false
	if connection_host.strip_edges().is_empty() or port < 1 or port > 65535:
		pending_join_code = ""
		lobby_code_error.emit("That lobby is unavailable.")
		return false
	var result := network_manager.join_game(connection_host.strip_edges(), port)
	if result != OK:
		pending_join_code = ""
		lobby_code_error.emit("Could not join that lobby.")
		return false
	lobby_join_started.emit(clean_code)
	return true

func reject_lobby_lookup(code: String, reason: String = "Lobby not found or no longer available.") -> void:
	if _clean_code(code) != pending_join_code:
		return
	pending_join_code = ""
	lobby_code_error.emit(reason)

func clear_lobby() -> void:
	current_lobby_code = ""
	pending_join_code = ""

func get_current_lobby_code() -> String:
	return current_lobby_code

func _generate_code() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result := ""
	for index in range(code_length):
		result += CODE_ALPHABET[rng.randi_range(0, CODE_ALPHABET.length() - 1)]
	return result

func _clean_code(value: String) -> String:
	return value.strip_edges().to_upper().replace("-", "").replace(" ", "")

func _is_valid_code(code: String) -> bool:
	if code.length() != code_length:
		return false
	for character in code:
		if not CODE_ALPHABET.contains(character):
			return false
	return true
