extends Node
## Client-side connection helper for the dedicated Battlezone match server.
## Call connect_to_match(address, player_name), then send_movement() / request_fire().

signal connection_status_changed(connected: bool, message: String)
signal match_snapshot_received(snapshot: Dictionary)

const DEFAULT_PORT := 2456
var peer: ENetMultiplayerPeer
var connected := false
var latest_snapshot: Dictionary = {}

func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func connect_to_match(address: String, player_name: String, port: int = DEFAULT_PORT) -> Error:
	if address.strip_edges().is_empty():
		return ERR_INVALID_PARAMETER
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_client(address.strip_edges(), clampi(port, 1024, 65535))
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	set_meta("player_name", player_name.strip_edges().left(20))
	connection_status_changed.emit(false, "Connecting…")
	return OK

func disconnect_from_match() -> void:
	if peer:
		peer.close()
	multiplayer.multiplayer_peer = null
	connected = false
	connection_status_changed.emit(false, "Disconnected")

func _on_connected() -> void:
	connected = true
	rpc_id(1, "register_player", str(get_meta("player_name", "Operator")))
	connection_status_changed.emit(true, "Connected; registering player")

func _on_connection_failed() -> void:
	connected = false
	connection_status_changed.emit(false, "Connection failed")

func _on_server_disconnected() -> void:
	connected = false
	connection_status_changed.emit(false, "Server disconnected")

func send_movement(direction: Vector2) -> void:
	if connected:
		rpc_id(1, "submit_movement", direction.limit_length(1.0))

func request_fire() -> void:
	if connected:
		rpc_id(1, "request_fire")

@rpc("authority", "call_remote", "reliable")
func registration_result(success: bool, message: String) -> void:
	connection_status_changed.emit(success, message)

@rpc("authority", "call_remote", "unreliable_ordered")
func receive_snapshot(snapshot: Dictionary) -> void:
	latest_snapshot = snapshot
	match_snapshot_received.emit(snapshot)
