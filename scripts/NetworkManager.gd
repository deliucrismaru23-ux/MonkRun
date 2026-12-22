extends Node
class_name MonkRunNetworkManager

## ENet session transport for LAN/testing.
## Public matchmaking, relay/NAT traversal, account authentication and moderation
## still require dedicated backend services.

signal hosting_started(port: int)
signal joining_started(address: String, port: int)
signal connection_succeeded(peer_id: int)
signal connection_failed(reason: String)
signal server_left
signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal network_error(message: String)

const DEFAULT_PORT := 24560
const MAX_PLAYERS := 20
const MAX_REMOTE_CLIENTS := MAX_PLAYERS - 1

var is_hosting := false
var is_connected := false

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_game(port: int = DEFAULT_PORT) -> Error:
	_close_existing_peer()
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_server(port, MAX_REMOTE_CLIENTS)
	if result != OK:
		network_error.emit("Could not host on port %d (error %d)." % [port, result])
		return result
	multiplayer.multiplayer_peer = peer
	is_hosting = true
	is_connected = true
	hosting_started.emit(port)
	return OK

func join_game(address: String, port: int = DEFAULT_PORT) -> Error:
	var clean_address := address.strip_edges()
	if clean_address.is_empty():
		connection_failed.emit("Enter a server address.")
		return ERR_INVALID_PARAMETER
	_close_existing_peer()
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client(clean_address, port)
	if result != OK:
		connection_failed.emit("Could not start connection (error %d)." % result)
		return result
	multiplayer.multiplayer_peer = peer
	joining_started.emit(clean_address, port)
	return OK

func leave_game() -> void:
	_close_existing_peer()
	server_left.emit()

func get_local_peer_id() -> int:
	return multiplayer.get_unique_id() if multiplayer.multiplayer_peer != null else 0

func get_connected_peer_ids() -> PackedInt32Array:
	if multiplayer.multiplayer_peer == null:
		return PackedInt32Array()
	return multiplayer.get_peers()

func get_connected_player_count() -> int:
	if multiplayer.multiplayer_peer == null:
		return 0
	return multiplayer.get_peers().size() + (1 if multiplayer.is_server() else 0)

func is_authority() -> bool:
	return multiplayer.is_server()

func _close_existing_peer() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_hosting = false
	is_connected = false

func _on_peer_connected(peer_id: int) -> void:
	peer_joined.emit(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	peer_left.emit(peer_id)

func _on_connected_to_server() -> void:
	is_connected = true
	is_hosting = false
	connection_succeeded.emit(multiplayer.get_unique_id())

func _on_connection_failed() -> void:
	_close_existing_peer()
	connection_failed.emit("The connection attempt failed.")

func _on_server_disconnected() -> void:
	_close_existing_peer()
	server_left.emit()
