extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const BOT_SCRIPT = preload("res://scripts/bot.gd")

var fighters_left := 5
var status_label: Label
var health_label: Label
var player: CharacterBody3D

func _ready() -> void:
	randomize()
	_build_arena()
	_build_hud()
	_spawn_player()
	_spawn_bots()
	_update_hud()

func _mat(color: Color, metallic: float = 0.0, emission: Color = Color.BLACK) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.42
	if emission != Color.BLACK:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = 1.6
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
	ground.name = "ArenaFloor"
	add_child(ground)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100, 100)
	floor_mesh.mesh = plane
	floor_mesh.material_override = _mat(Color(0.105, 0.145, 0.16), 0.25)
	ground.add_child(floor_mesh)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(100, 0.5, 100)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.25
	ground.add_child(floor_shape)

	# Industrial cover blocks and cargo containers.
	var steel := _mat(Color(0.19, 0.25, 0.29), 0.72)
	var dark := _mat(Color(0.055, 0.08, 0.10), 0.5)
	var orange := _mat(Color(0.95, 0.31, 0.08), 0.25, Color(0.7, 0.12, 0.015))
	for i in range(12):
		var angle := TAU * float(i) / 12.0
		var radius := randf_range(17.0, 32.0)
		var size := Vector3(randf_range(3.0, 6.0), randf_range(2.0, 3.8), randf_range(2.5, 5.0))
		_add_box(self, "Cover_%02d" % i, Vector3(cos(angle) * radius, size.y * 0.5, sin(angle) * radius), size, steel)
		_add_box(self, "Stripe_%02d" % i, Vector3(cos(angle) * radius, size.y + 0.015, sin(angle) * radius), Vector3(size.x * 0.72, 0.035, 0.12), orange, false)

	# Central landmark and landing pad.
	_add_box(self, "CentralPlatform", Vector3(0, 0.25, 0), Vector3(15, 0.5, 15), dark)
	_add_box(self, "LandingPad", Vector3(0, 0.53, 0), Vector3(10, 0.04, 10), _mat(Color(0.10, 0.24, 0.28), 0.2, Color(0.02, 0.28, 0.35)), false)
	for i in range(4):
		var marker := MeshInstance3D.new()
		var bar := BoxMesh.new()
		bar.size = Vector3(0.22, 0.06, 7.5)
		marker.mesh = bar
		marker.material_override = _mat(Color(0.05, 0.8, 0.95), 0.1, Color(0.02, 0.55, 0.9))
		marker.position = Vector3(0, 0.58, 0)
		marker.rotation.y = PI * 0.25 * i
		add_child(marker)

	# Perimeter walls make the battlefield read as a designed map.
	for side in range(4):
		var wall_pos := Vector3.ZERO
		var wall_size := Vector3(100, 5, 1.2)
		if side == 0:
			wall_pos = Vector3(0, 2.5, -49)
		elif side == 1:
			wall_pos = Vector3(0, 2.5, 49)
		elif side == 2:
			wall_pos = Vector3(-49, 2.5, 0)
			wall_size = Vector3(1.2, 5, 100)
		else:
			wall_pos = Vector3(49, 2.5, 0)
			wall_size = Vector3(1.2, 5, 100)
		_add_box(self, "Boundary_%d" % side, wall_pos, wall_size, dark)

	# Light poles and glowing wayfinding beacons.
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var p := Vector3(cos(a) * 42, 3.0, sin(a) * 42)
		_add_box(self, "BeaconPole_%d" % i, p, Vector3(0.35, 6, 0.35), steel, false)
		var glow := OmniLight3D.new()
		glow.position = p + Vector3(0, 2.5, 0)
		glow.light_color = Color(0.08, 0.62, 1.0)
		glow.light_energy = 1.2
		glow.omni_range = 12
		add_child(glow)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	add_child(sun)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.025, 0.055, 0.12)
	sky_mat.sky_horizon_color = Color(0.20, 0.29, 0.37)
	sky_mat.ground_bottom_color = Color(0.035, 0.045, 0.06)
	sky_mat.ground_horizon_color = Color(0.13, 0.17, 0.20)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.58, 0.72)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	add_child(env_node)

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
	status_label.add_theme_color_override("font_color", Color(0.25, 0.9, 1.0))
	column.add_child(status_label)
	health_label = Label.new()
	health_label.add_theme_font_size_override("font_size", 19)
	health_label.add_theme_color_override("font_color", Color.WHITE)
	column.add_child(health_label)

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

	var hint := Label.new()
	hint.text = "WASD TO MOVE  •  MOUSE TO AIM  •  TAP FIRE"
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.position = Vector2(18, -38)
	hint.add_theme_color_override("font_color", Color(0.7, 0.85, 0.92))
	layer.add_child(hint)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.04, 0.07, 0.86)
	style.border_color = Color(0.05, 0.65, 0.82, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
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
	player.eliminated.connect(_on_fighter_eliminated)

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

func _fire_player() -> void:
	if is_instance_valid(player):
		player.fire()

func _on_player_health_changed(value: int) -> void:
	health_label.text = "HEALTH: %d" % value

func _on_fighter_eliminated(_fighter: Node) -> void:
	fighters_left = max(0, fighters_left - 1)
	_update_hud()
	if fighters_left <= 1:
		status_label.text = "MATCH OVER — YOU WIN!" if is_instance_valid(player) and player.current_health > 0 else "MATCH OVER — ELIMINATED"

func _update_hud() -> void:
	status_label.text = "BRASSAY BATTLEZONE  •  ALIVE: %d / 5" % fighters_left
	if is_instance_valid(player):
		health_label.text = "HEALTH: %d" % player.current_health
