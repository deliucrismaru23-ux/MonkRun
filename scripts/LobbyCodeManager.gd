extends Node
class_name MonkRunLobbyCodeManager

## Lobby-code flow.
## A matchmaking/directory backend must publish codes and resolve them to a
## reachable host address. This script deliberately does not pretend a locally
## generated code is enough to connect players over the internet.

signal lobby_code_created(code: String)
signal lobby_publish_requested(code: String, host_address: String, port: int, max_players: int)
signal lobby_lookup_requested(code: String)
signal lobby_join_started(code: String, address: String, port: int)
signal lobby_code_error(message: String)

@export var network_manager: MonkRunNetworkManager
@export_range(4, 8, 1) var code_length := 6
@export_range(2, 20, 1) var max_players := 20
@export var default_port := 24560

const CODE_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var current_lobby_code := ""
var pending_join_code := ""

func _ready() -> void:
	if network_manager == null:
		network_manager = get_node_or_null("../NetworkManager") as MonkRunNetworkManager

## Call this after the host has selected a reachable port/address.
## The returned code must be published through your matchmaking backend.
func create_lobby_code(host_address: String = "") -> String:
	if network_manager == null:
		lobby_code_error.emit("NetworkManager is not assigned.")
		return ""
	if not network_manager.is_hosting:
		var result := network_manager.host_game(default_port)
		if result != OK:
			lobby_code_error.emit("Could not start lobby hosting.")
			return ""
	current_lobby_code = _generate_code()
	lobby_code_created.emit(current_lobby_code)
	lobby_publish_requested.emit(current_lobby_code, host_address, default_port, max_players)
	return current_lobby_code

## Starts the lookup request. The backend must answer by calling
## resolve_lobby_code() with the host address and port for this code.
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

## Called by the trusted matchmaking backend after it finds a live lobby.
func resolve_lobby_code(code: String, address: String, port: int = 24560) -> bool:
	var clean_code := _clean_code(code)
	if clean_code != pending_join_code or not _is_valid_code(clean_code):
		return false
	if address.strip_edges().is_empty() or port < 1 or port > 65535:
		pending_join_code = ""
		lobby_code_error.emit("The lobby directory returned an invalid host address.")
		return false
	var result := network_manager.join_game(address.strip_edges(), port)
	if result != OK:
		pending_join_code = ""
		lobby_code_error.emit("Could not connect to that lobby.")
		return false
	lobby_join_started.emit(clean_code, address.strip_edges(), port)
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
