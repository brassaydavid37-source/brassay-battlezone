extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const BOT_SCRIPT = preload("res://scripts/bot.gd")
const JOYSTICK_SCRIPT = preload("res://scripts/mobile_joystick.gd")

var fighters_left := 5
var status_label: Label
var health_label: Label
var ammo_label: Label
var weapon_label: Label
var player: CharacterBody3D
var mobile_joystick: Control
var pickup_button: Button
var pickup_hint: Label
var weapon_pickups: Array[Node3D] = []
var nearby_pickup: Node3D
var server_address_input: LineEdit

func _ready() -> void:
	randomize()
	NetworkSession.connection_status_changed.connect(_on_network_status_changed)
	NetworkSession.match_snapshot_received.connect(_on_match_snapshot_received)
	_build_arena()
	_spawn_weapon_pickups()
	_build_hud()
	_spawn_player()
	_spawn_bots()
	_update_hud()

func _mat(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.88
	return material

func _add_box(parent: Node3D, label: String, pos: Vector3, size: Vector3, material: Material, collision := true) -> void:
	var holder: Node3D = parent
	if collision:
		var body := StaticBody3D.new()
		body.name = label
		body.position = pos
		parent.add_child(body)
		holder = body
	else:
		var mesh_holder := Node3D.new()
		mesh_holder.position = pos
		parent.add_child(mesh_holder)
		holder = mesh_holder
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	holder.add_child(mesh)
	if collision:
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		holder.add_child(shape_node)

func _build_arena() -> void:
	var ground := StaticBody3D.new()
	ground.name = "DustAndGrassGround"
	add_child(ground)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100, 100)
	floor_mesh.mesh = plane
	floor_mesh.material_override = _mat(Color(0.36, 0.32, 0.23))
	ground.add_child(floor_mesh)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(100, 0.5, 100)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.25
	ground.add_child(floor_shape)

	var concrete := _mat(Color(0.39, 0.39, 0.35))
	var sandbag := _mat(Color(0.48, 0.42, 0.29))
	var timber := _mat(Color(0.24, 0.17, 0.11))
	var faded_metal := _mat(Color(0.22, 0.25, 0.23), 0.18)
	var positions := [Vector3(-24, 1, -12), Vector3(23, 1, -18), Vector3(-18, 1, 22), Vector3(22, 1, 20), Vector3(0, 1, -30), Vector3(0, 1, 30), Vector3(-34, 1, 3), Vector3(34, 1, -3)]
	for i in range(positions.size()):
		var p: Vector3 = positions[i]
		var material: Material = concrete if i % 3 == 0 else (sandbag if i % 3 == 1 else faded_metal)
		var size := Vector3(randf_range(4.0, 7.0), randf_range(1.4, 2.6), randf_range(2.0, 4.0))
		_add_box(self, "FieldCover_%02d" % i, p, size, material)
		if i % 2 == 0:
			_add_box(self, "WoodBrace_%02d" % i, p + Vector3(0, size.y * 0.5 + 0.12, 0), Vector3(size.x * 0.82, 0.18, size.z * 0.9), timber, false)

	_add_box(self, "OutpostBuilding", Vector3(-8, 2, -8), Vector3(11, 4, 9), _mat(Color(0.43, 0.40, 0.33)))
	_add_box(self, "BuildingRoof", Vector3(-8, 4.1, -8), Vector3(11.5, 0.35, 9.5), faded_metal)
	_add_box(self, "RuinedWallA", Vector3(9, 1.2, 8), Vector3(8, 2.4, 1.0), concrete)
	_add_box(self, "RuinedWallB", Vector3(13, 1.2, 12), Vector3(1.0, 2.4, 7), concrete)
	for side in range(4):
		var pos := Vector3.ZERO
		var size := Vector3(100, 2.2, 0.8)
		if side == 0:
			pos = Vector3(0, 1.1, -49)
		elif side == 1:
			pos = Vector3(0, 1.1, 49)
		elif side == 2:
			pos = Vector3(-49, 1.1, 0)
			size = Vector3(0.8, 2.2, 100)
		else:
			pos = Vector3(49, 1.1, 0)
			size = Vector3(0.8, 2.2, 100)
		_add_box(self, "LowBoundary_%d" % side, pos, size, sandbag)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.42, 0.62)
	sky_mat.sky_horizon_color = Color(0.72, 0.70, 0.59)
	sky_mat.ground_bottom_color = Color(0.22, 0.20, 0.15)
	sky_mat.ground_horizon_color = Color(0.48, 0.43, 0.32)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.69, 0.59)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	add_child(env_node)

func _process(_delta: float) -> void:
	nearby_pickup = null
	var best_distance := 3.2
	if is_instance_valid(player):
		for pickup in weapon_pickups:
			if not is_instance_valid(pickup):
				continue
			var distance := player.global_position.distance_to(pickup.global_position)
			if distance < best_distance:
				best_distance = distance
				nearby_pickup = pickup
	if is_instance_valid(pickup_button):
		pickup_button.disabled = not is_instance_valid(nearby_pickup)
		pickup_button.text = "PICK UP" if is_instance_valid(nearby_pickup) else "NO WEAPON"
	if is_instance_valid(pickup_hint):
		pickup_hint.text = "NEARBY: " + str(nearby_pickup.get_meta("weapon_name", "")) if is_instance_valid(nearby_pickup) else "Find a weapon pickup"

func _spawn_weapon_pickups() -> void:
	var weapon_data := preload("res://scripts/weapon_catalog.gd").get_weapons()
	var locations := [Vector3(3, 0.15, -4), Vector3(-31, 0.15, -20), Vector3(29, 0.15, -25), Vector3(-30, 0.15, 25), Vector3(30, 0.15, 27), Vector3(0, 0.15, -39), Vector3(0, 0.15, 39), Vector3(-40, 0.15, 0), Vector3(40, 0.15, 0), Vector3(-15, 0.15, 0), Vector3(15, 0.15, 0), Vector3(-5, 0.15, 24), Vector3(7, 0.15, -24)]
	for i in range(locations.size()):
		var weapon_index := mini(i * 5, weapon_data.size() - 1)
		var data: Dictionary = weapon_data[weapon_index]
		var pickup := Node3D.new()
		pickup.name = "WeaponPickup_%02d" % i
		pickup.position = locations[i]
		pickup.set_meta("weapon_index", weapon_index)
		pickup.set_meta("weapon_name", data["name"])
		add_child(pickup)
		weapon_pickups.append(pickup)
		var stand := MeshInstance3D.new()
		var stand_mesh := CylinderMesh.new()
		stand_mesh.top_radius = 0.62
		stand_mesh.bottom_radius = 0.72
		stand_mesh.height = 0.24
		stand.mesh = stand_mesh
		stand.material_override = _mat(Color(0.28, 0.27, 0.22), 0.15)
		pickup.add_child(stand)
		var metal := _mat(Color(0.14, 0.16, 0.15), 0.35)
		var polymer := _mat(Color(0.22, 0.19, 0.14))
		var receiver := MeshInstance3D.new()
		var receiver_mesh := BoxMesh.new()
		receiver_mesh.size = Vector3(0.18, 0.16, 0.72)
		receiver.mesh = receiver_mesh
		receiver.material_override = metal
		receiver.position = Vector3(0, 0.58, 0)
		pickup.add_child(receiver)
		var barrel := MeshInstance3D.new()
		var barrel_mesh := CylinderMesh.new()
		barrel_mesh.top_radius = 0.035
		barrel_mesh.bottom_radius = 0.045
		barrel_mesh.height = 0.55 if data["class"] in ["Sniper Rifle", "Anti-Materiel Rifle", "Designated Marksman Rifle"] else 0.32
		barrel.mesh = barrel_mesh
		barrel.material_override = metal
		barrel.rotation_degrees.x = 90
		barrel.position = Vector3(0, 0.59, -0.52)
		pickup.add_child(barrel)
		var stock := MeshInstance3D.new()
		var stock_mesh := BoxMesh.new()
		stock_mesh.size = Vector3(0.13, 0.13, 0.3)
		stock.mesh = stock_mesh
		stock.material_override = polymer
		stock.position = Vector3(0, 0.57, 0.48)
		pickup.add_child(stock)
		if data["class"] in ["Shotgun", "Pump-Action Shotgun", "Semi-Automatic Shotgun"]:
			barrel.scale = Vector3(1.65, 1.0, 1.0)
		elif data["class"] in ["Pistol", "Revolver", "Machine Pistol"]:
			receiver_mesh.size = Vector3(0.16, 0.14, 0.38)
			barrel_mesh.height = 0.16
			barrel.position.z = -0.27
			stock.visible = false
		elif data["class"] in ["Grenade Launcher", "Rocket Launcher"]:
			receiver_mesh.size = Vector3(0.28, 0.22, 0.9)
			barrel_mesh.height = 0.72
			barrel_mesh.top_radius = 0.10
			barrel_mesh.bottom_radius = 0.10
		var ring := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.58
		ring_mesh.outer_radius = 0.64
		ring.mesh = ring_mesh
		ring.position.y = 0.14
		ring.material_override = _mat(Color(0.58, 0.48, 0.29), 0.1)
		pickup.add_child(ring)

func _pickup_nearest_weapon() -> void:
	if not is_instance_valid(player) or not is_instance_valid(nearby_pickup):
		return
	var weapon_index := int(nearby_pickup.get_meta("weapon_index", 0))
	player.pickup_weapon(weapon_index)
	weapon_pickups.erase(nearby_pickup)
	nearby_pickup.queue_free()
	nearby_pickup = null

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.add_theme_stylebox_override("panel", _panel_style())
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 22)
	status_label.add_theme_color_override("font_color", Color(0.93, 0.88, 0.72))
	column.add_child(status_label)
	health_label = Label.new()
	health_label.add_theme_font_size_override("font_size", 19)
	health_label.add_theme_color_override("font_color", Color.WHITE)
	column.add_child(health_label)
	ammo_label = Label.new()
	ammo_label.add_theme_font_size_override("font_size", 18)
	ammo_label.add_theme_color_override("font_color", Color(0.91, 0.84, 0.65))
	column.add_child(ammo_label)
	weapon_label = Label.new()
	weapon_label.add_theme_font_size_override("font_size", 16)
	weapon_label.add_theme_color_override("font_color", Color(0.82, 0.85, 0.78))
	column.add_child(weapon_label)
	server_address_input = LineEdit.new()
	server_address_input.placeholder_text = "MATCH SERVER HOST / IP"
	server_address_input.custom_minimum_size = Vector2(220, 42)
	column.add_child(server_address_input)
	var connect_button := Button.new()
	connect_button.text = "JOIN ONLINE MATCH"
	connect_button.custom_minimum_size = Vector2(220, 44)
	column.add_child(connect_button)
	connect_button.pressed.connect(_join_online_match)
	var reload_button := Button.new()
	reload_button.text = "RELOAD"
	reload_button.custom_minimum_size = Vector2(112, 58)
	reload_button.anchor_left = 1.0
	reload_button.anchor_right = 1.0
	reload_button.anchor_top = 1.0
	reload_button.anchor_bottom = 1.0
	reload_button.position = Vector2(-270, -98)
	reload_button.add_theme_font_size_override("font_size", 17)
	layer.add_child(reload_button)
	reload_button.pressed.connect(_reload_player)
	var previous_button := Button.new()
	previous_button.text = "WEAPON -"
	previous_button.custom_minimum_size = Vector2(105, 58)
	previous_button.anchor_left = 1.0
	previous_button.anchor_right = 1.0
	previous_button.anchor_top = 1.0
	previous_button.anchor_bottom = 1.0
	previous_button.position = Vector2(-380, -98)
	previous_button.add_theme_font_size_override("font_size", 14)
	layer.add_child(previous_button)
	previous_button.pressed.connect(_previous_weapon)
	var next_button := Button.new()
	next_button.text = "WEAPON +"
	next_button.custom_minimum_size = Vector2(105, 58)
	next_button.anchor_left = 1.0
	next_button.anchor_right = 1.0
	next_button.anchor_top = 1.0
	next_button.anchor_bottom = 1.0
	next_button.position = Vector2(-490, -98)
	next_button.add_theme_font_size_override("font_size", 14)
	layer.add_child(next_button)
	next_button.pressed.connect(_next_weapon)
	var fire_button := Button.new()
	fire_button.text = "FIRE"
	fire_button.custom_minimum_size = Vector2(112, 76)
	fire_button.anchor_left = 1.0
	fire_button.anchor_right = 1.0
	fire_button.anchor_top = 1.0
	fire_button.anchor_bottom = 1.0
	fire_button.position = Vector2(-138, -105)
	fire_button.add_theme_font_size_override("font_size", 22)
	layer.add_child(fire_button)
	fire_button.button_down.connect(_fire_player)

	pickup_hint = Label.new()
	pickup_hint.anchor_left = 0.5
	pickup_hint.anchor_right = 0.5
	pickup_hint.anchor_top = 1.0
	pickup_hint.anchor_bottom = 1.0
	pickup_hint.position = Vector2(-110, -170)
	pickup_hint.custom_minimum_size = Vector2(220, 28)
	pickup_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pickup_hint.add_theme_color_override("font_color", Color(0.95, 0.88, 0.68))
	layer.add_child(pickup_hint)
	pickup_button = Button.new()
	pickup_button.text = "NO WEAPON"
	pickup_button.disabled = true
	pickup_button.custom_minimum_size = Vector2(130, 58)
	pickup_button.anchor_left = 1.0
	pickup_button.anchor_right = 1.0
	pickup_button.anchor_top = 1.0
	pickup_button.anchor_bottom = 1.0
	pickup_button.position = Vector2(-138, -190)
	pickup_button.add_theme_font_size_override("font_size", 16)
	layer.add_child(pickup_button)
	pickup_button.pressed.connect(_pickup_nearest_weapon)
	_add_mobile_controls(layer)
	var hint := Label.new()
	hint.text = "WASD TO MOVE  •  AIM  •  TAP FIRE"
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.position = Vector2(18, -38)
	hint.add_theme_color_override("font_color", Color(0.93, 0.9, 0.8))
	layer.add_child(hint)

func _add_mobile_controls(layer: CanvasLayer) -> void:
	mobile_joystick = Control.new()
	mobile_joystick.name = "MovementJoystick"
	mobile_joystick.set_script(JOYSTICK_SCRIPT)
	mobile_joystick.anchor_left = 0.0
	mobile_joystick.anchor_right = 0.0
	mobile_joystick.anchor_top = 1.0
	mobile_joystick.anchor_bottom = 1.0
	mobile_joystick.position = Vector2(22, -190)
	layer.add_child(mobile_joystick)

func _control_button_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.13, 0.11, 0.78)
	style.border_color = Color(0.62, 0.58, 0.46, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	return style

func _press_mobile_action(action_name: String) -> void:
	Input.action_press(action_name)

func _release_mobile_action(action_name: String) -> void:
	Input.action_release(action_name)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.11, 0.10, 0.9)
	style.border_color = Color(0.52, 0.46, 0.33, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 1, 0)
	add_child(player)
	player.health_changed.connect(_on_player_health_changed)
	player.ammo_changed.connect(_on_player_ammo_changed)
	player.weapon_changed.connect(_on_player_weapon_changed)
	player.eliminated.connect(_on_fighter_eliminated)
	player.respawned.connect(_on_player_respawned)
	if is_instance_valid(mobile_joystick):
		mobile_joystick.vector_changed.connect(player.set_mobile_move_vector)

func _join_online_match() -> void:
	var address := server_address_input.text.strip_edges() if is_instance_valid(server_address_input) else ""
	if address.is_empty():
		status_label.text = "ENTER A MATCH SERVER HOST OR IP"
		return
	var error := NetworkSession.connect_to_match(address, "Operator")
	if error != OK:
		status_label.text = "CONNECTION ERROR: %s" % error_string(error)
	else:
		status_label.text = "CONNECTING TO MATCH..."

func _on_match_snapshot_received(snapshot: Dictionary) -> void:
	var alive_count := 0
	for player_data in snapshot.values():
		if bool(player_data.get("alive", true)):
			alive_count += 1
	fighters_left = alive_count
	if is_instance_valid(status_label):
		status_label.text = "ONLINE MATCH  •  ALIVE: %d / 5" % alive_count

func _on_network_status_changed(is_connected: bool, message: String) -> void:
	status_label.text = "ONLINE: " + message if is_connected else "NETWORK: " + message
	if is_connected:
		for child in get_children():
			if child.name.begins_with("Opponent_"):
				child.queue_free()

func _spawn_bots() -> void:
	var spots := [Vector3(12, 1, 10), Vector3(-14, 1, 8), Vector3(10, 1, -16), Vector3(-18, 1, -12)]
	for i in range(4):
		var bot := CharacterBody3D.new()
		bot.name = "Opponent_%02d" % (i + 1)
		bot.set_script(BOT_SCRIPT)
		bot.position = spots[i]
		add_child(bot)
		bot.eliminated.connect(_on_fighter_eliminated)
		bot.target = player

func _previous_weapon() -> void:
	if is_instance_valid(player):
		player.switch_weapon(-1)

func _next_weapon() -> void:
	if is_instance_valid(player):
		player.switch_weapon(1)

func _on_player_weapon_changed(weapon: Dictionary) -> void:
	weapon_label.text = "%s  •  %s  •  %s" % [weapon.get("name", "Weapon"), weapon.get("class", ""), weapon.get("rarity", "")]

func _reload_player() -> void:
	if is_instance_valid(player):
		player.reload()

func _fire_player() -> void:
	if is_instance_valid(player):
		player.fire()

func _on_player_health_changed(value: int) -> void:
	health_label.text = "HEALTH: %d" % value

func _on_player_ammo_changed(magazine: int, reserve: int, reloading: bool) -> void:
	ammo_label.text = "RELOADING..." if reloading else "AMMO: %02d / %03d" % [magazine, reserve]


func _on_player_respawned(_fighter: Node) -> void:
	status_label.text = "REVIVED — BACK IN THE FIGHT!"
	_update_hud()

func _on_fighter_eliminated(fighter: Node) -> void:
	if fighter != player:
		fighters_left = max(1, fighters_left - 1)
	_update_hud()
	if fighter == player:
		status_label.text = "ELIMINATED — REVIVING IN 6 SECONDS"
	elif fighters_left <= 1:
		status_label.text = "MATCH OVER — YOU WIN!" if is_instance_valid(player) and player.current_health > 0 else "MATCH OVER — ELIMINATED"

func _update_hud() -> void:
	status_label.text = "BRASSAY BATTLEZONE  •  ALIVE: %d / 5" % fighters_left
	if is_instance_valid(player):
		health_label.text = "HEALTH: %d" % player.current_health
		ammo_label.text = "AMMO: %02d / %03d" % [player.magazine_ammo, player.reserve_ammo]
		weapon_label.text = "%s  •  %s  •  %s" % [player.current_weapon().get("name", "Weapon"), player.current_weapon().get("class", ""), player.current_weapon().get("rarity", "")]
