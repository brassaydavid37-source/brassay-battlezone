extends Node
## Shared RPC endpoint for clients and the dedicated match server.
## Start a headless server with:
## godot --headless --path . res://scenes/server.tscn -- --server --port=2456

signal connection_status_changed(connected: bool, message: String)
signal match_snapshot_received(snapshot: Dictionary)

const DEFAULT_PORT := 2456
const MAX_PLAYERS := 5
const TICK_RATE := 20.0
const PLAYER_SPEED := 7.0
const MAX_HEALTH := 100
const FIRE_INTERVAL := 0.22
const FIRE_RANGE := 70.0
const FIRE_DAMAGE := 25
const RESPAWN_DELAY := 6.0

var peer: ENetMultiplayerPeer
var connected := false
var latest_snapshot: Dictionary = {}
var server_mode := false
var players: Dictionary = {}
var tick_accumulator := 0.0

func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	var args := OS.get_cmdline_user_args()
	if args.has("--server"):
		server_mode = true
		_start_server(_read_port(args))

func _read_port(args: PackedStringArray) -> int:
	for arg in args:
		if arg.begins_with("--port="):
			return clampi(int(arg.trim_prefix("--port=")), 1024, 65535)
	return DEFAULT_PORT

func _start_server(port: int) -> void:
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_server(port, MAX_PLAYERS)
	if error != OK:
		push_error("Battlezone server could not bind UDP port %d (error %d)" % [port, error])
		get_tree().quit(1)
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	print("BRASSAY BATTLEZONE server listening on UDP %d; max players=%d" % [port, MAX_PLAYERS])

func connect_to_match(address: String, player_name: String, port: int = DEFAULT_PORT) -> Error:
	if server_mode or address.strip_edges().is_empty():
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

func request_fire(aim_direction: Vector3) -> void:
	if connected:
		rpc_id(1, "server_request_fire", aim_direction)

func _on_peer_connected(id: int) -> void:
	print("Peer connected: ", id)

func _on_peer_disconnected(id: int) -> void:
	players.erase(id)
	_broadcast_snapshot()
	print("Peer disconnected: ", id)

@rpc("any_peer", "call_remote", "reliable")
func register_player(display_name: String) -> void:
	if not server_mode:
		return
	var sender := multiplayer.get_remote_sender_id()
	if players.has(sender):
		return
	if players.size() >= MAX_PLAYERS:
		peer.disconnect_peer(sender)
		return
	var safe_name := display_name.strip_edges().left(20)
	if safe_name.is_empty():
		safe_name = "Operator"
	var spawn_angle := TAU * float(players.size()) / float(MAX_PLAYERS)
	var spawn := Vector3(cos(spawn_angle) * 12.0, 1.0, sin(spawn_angle) * 12.0)
	players[sender] = {
		"name": safe_name,
		"position": spawn,
		"spawn_position": spawn,
		"dead_since": 0.0,
		"input": Vector2.ZERO,
		"health": MAX_HEALTH,
		"alive": true,
		"last_fire": -10.0
	}
	print("Player registered: ", safe_name, " (", sender, ")")
	rpc_id(sender, "registration_result", true, "Joined match")
	_broadcast_snapshot()

@rpc("any_peer", "call_remote", "unreliable_ordered")
func submit_movement(input_vector: Vector2) -> void:
	if not server_mode:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not players.has(sender) or not players[sender]["alive"]:
		return
	players[sender]["input"] = input_vector.limit_length(1.0)

@rpc("any_peer", "call_remote", "reliable")
func server_request_fire(aim_direction: Vector3) -> void:
	if not server_mode:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not players.has(sender) or not players[sender]["alive"]:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(players[sender]["last_fire"]) < FIRE_INTERVAL:
		return
	players[sender]["last_fire"] = now
	var shooter_pos: Vector3 = players[sender]["position"] + Vector3.UP * 1.0
	var aim := aim_direction.normalized()
	if aim.length_squared() < 0.5:
		return
	var nearest_id := 0
	var nearest_projection := FIRE_RANGE
	for id in players:
		if id == sender or not players[id]["alive"]:
			continue
		var target_pos: Vector3 = players[id]["position"] + Vector3.UP * 1.0
		var offset: Vector3 = target_pos - shooter_pos
		var projection := offset.dot(aim)
		if projection <= 0.0 or projection > nearest_projection:
			continue
		var miss_distance := (offset - aim * projection).length()
		if miss_distance <= 1.8:
			nearest_projection = projection
			nearest_id = id
	# Server validates the aim corridor and range. World obstruction checks remain a later step.
	if nearest_id != 0:
		players[nearest_id]["health"] = maxi(0, int(players[nearest_id]["health"]) - FIRE_DAMAGE)
		if players[nearest_id]["health"] == 0:
			players[nearest_id]["alive"] = false
			players[nearest_id]["dead_since"] = now
	_broadcast_snapshot()

func _physics_process(delta: float) -> void:
	if not server_mode:
		return
	tick_accumulator += delta
	var step := 1.0 / TICK_RATE
	while tick_accumulator >= step:
		tick_accumulator -= step
		for id in players:
			if not players[id]["alive"]:
				if Time.get_ticks_msec() / 1000.0 - float(players[id]["dead_since"]) >= RESPAWN_DELAY:
					players[id]["alive"] = true
					players[id]["health"] = MAX_HEALTH
					players[id]["position"] = players[id]["spawn_position"]
					players[id]["input"] = Vector2.ZERO
					players[id]["dead_since"] = 0.0
				continue
			var direction: Vector2 = players[id]["input"]
			var position: Vector3 = players[id]["position"]
			position.x = clampf(position.x + direction.x * PLAYER_SPEED * step, -48.0, 48.0)
			position.z = clampf(position.z + direction.y * PLAYER_SPEED * step, -48.0, 48.0)
			players[id]["position"] = position
		_broadcast_snapshot()

func _broadcast_snapshot() -> void:
	if not server_mode or players.is_empty():
		return
	var snapshot := {}
	for id in players:
		snapshot[str(id)] = {
			"name": players[id]["name"],
			"position": players[id]["position"],
			"health": players[id]["health"],
			"alive": players[id]["alive"]
		}
	rpc("receive_snapshot", snapshot)

@rpc("authority", "call_remote", "reliable")
func registration_result(success: bool, message: String) -> void:
	connection_status_changed.emit(success, message)

@rpc("authority", "call_remote", "unreliable_ordered")
func receive_snapshot(snapshot: Dictionary) -> void:
	latest_snapshot = snapshot
	match_snapshot_received.emit(snapshot)
