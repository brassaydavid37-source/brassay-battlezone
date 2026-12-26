extends Node
## Dedicated authoritative ENet match server. Run:
## godot --headless --path . res://scenes/server.tscn -- --port=2456

const MAX_PLAYERS := 5
const TICK_RATE := 20.0
const PLAYER_SPEED := 7.0
const MAX_HEALTH := 100
const FIRE_INTERVAL := 0.22
const FIRE_RANGE := 70.0
const FIRE_DAMAGE := 25

var peer: ENetMultiplayerPeer
var players: Dictionary = {}
var tick_accumulator := 0.0
var match_started := false

func _ready() -> void:
	var port := 2456
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = clampi(int(arg.trim_prefix("--port=")), 1024, 65535)
	_start_server(port)

func _start_server(port: int) -> void:
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_server(port, MAX_PLAYERS)
	if error != OK:
		push_error("Battlezone server could not bind port %d (error %d)" % [port, error])
		get_tree().quit(1)
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	print("BRASSAY BATTLEZONE dedicated server listening on UDP %d; max players=%d" % [port, MAX_PLAYERS])

func _on_peer_connected(id: int) -> void:
	print("Peer connected: ", id)

func _on_peer_disconnected(id: int) -> void:
	players.erase(id)
	_broadcast_snapshot()
	print("Peer disconnected: ", id)

@rpc("any_peer", "call_remote", "reliable")
func register_player(display_name: String) -> void:
	if not multiplayer.is_server():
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
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if not players.has(sender) or not players[sender]["alive"]:
		return
	# The server accepts only a bounded direction vector, never a client position.
	players[sender]["input"] = input_vector.limit_length(1.0)

@rpc("any_peer", "call_remote", "reliable")
func request_fire() -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if not players.has(sender) or not players[sender]["alive"]:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(players[sender]["last_fire"]) < FIRE_INTERVAL:
		return
	players[sender]["last_fire"] = now
	var shooter_pos: Vector3 = players[sender]["position"]
	var nearest_id := 0
	var nearest_distance := FIRE_RANGE
	for id in players:
		if id == sender or not players[id]["alive"]:
			continue
		var distance: float = shooter_pos.distance_to(players[id]["position"])
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_id = id
	# Prototype hit selection is server-side and distance-limited. Production needs
	# server-side aim vectors, raycasts, obstruction checks and weapon-specific rules.
	if nearest_id != 0:
		players[nearest_id]["health"] = maxi(0, int(players[nearest_id]["health"]) - FIRE_DAMAGE)
		if players[nearest_id]["health"] == 0:
			players[nearest_id]["alive"] = false
	_broadcast_snapshot()

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	tick_accumulator += delta
	var step := 1.0 / TICK_RATE
	while tick_accumulator >= step:
		tick_accumulator -= step
		for id in players:
			if not players[id]["alive"]:
				continue
			var direction: Vector2 = players[id]["input"]
			var position: Vector3 = players[id]["position"]
			position.x += direction.x * PLAYER_SPEED * step
			position.z += direction.y * PLAYER_SPEED * step
			position.x = clampf(position.x, -48.0, 48.0)
			position.z = clampf(position.z, -48.0, 48.0)
			players[id]["position"] = position
		_broadcast_snapshot()

func _broadcast_snapshot() -> void:
	if players.is_empty():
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
	pass

@rpc("authority", "call_remote", "unreliable_ordered")
func receive_snapshot(snapshot: Dictionary) -> void:
	pass
