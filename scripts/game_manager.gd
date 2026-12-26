extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const BOT_SCRIPT = preload("res://scripts/bot.gd")

var fighters_left := 5
var status_label: Label
var health_label: Label
var player: CharacterBody3D

func _ready() -> void:
	_build_arena()
	_build_hud()
	_spawn_player()
	_spawn_bots()
	_update_hud()

func _build_arena() -> void:
	var ground := StaticBody3D.new()
	ground.name = "ArenaFloor"
	add_child(ground)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(90, 90)
	mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.16, 0.22, 0.19)
	mesh.material_override = floor_mat
	ground.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(90, 0.5, 90)
	collision.shape = shape
	collision.position.y = -0.25
	ground.add_child(collision)

	for i in range(16):
		var obstacle := StaticBody3D.new()
		obstacle.position = Vector3(randf_range(-34, 34), 1.0, randf_range(-34, 34))
		add_child(obstacle)
		var block := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(randf_range(2.0, 5.0), 2.0, randf_range(2.0, 5.0))
		block.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.28, 0.31, 0.32)
		block.material_override = mat
		obstacle.add_child(block)
		var hitbox := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = box.size
		hitbox.shape = box_shape
		obstacle.add_child(hitbox)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_energy = 0.65
	world_env.environment = env
	add_child(world_env)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := VBoxContainer.new()
	panel.position = Vector2(18, 16)
	layer.add_child(panel)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 24)
	panel.add_child(status_label)
	health_label = Label.new()
	health_label.add_theme_font_size_override("font_size", 20)
	panel.add_child(health_label)

	var fire_button := Button.new()
	fire_button.text = "FIRE"
	fire_button.custom_minimum_size = Vector2(110, 72)
	fire_button.anchor_left = 1.0
	fire_button.anchor_right = 1.0
	fire_button.anchor_top = 1.0
	fire_button.anchor_bottom = 1.0
	fire_button.position = Vector2(-140, -110)
	layer.add_child(fire_button)
	fire_button.button_down.connect(_fire_player)

	var move_hint := Label.new()
	move_hint.text = "WASD / left joystick to move • Mouse / FIRE to shoot"
	move_hint.anchor_top = 1.0
	move_hint.anchor_bottom = 1.0
	move_hint.position = Vector2(18, -42)
	layer.add_child(move_hint)

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 1, 0)
	add_child(player)
	player.health_changed.connect(_on_player_health_changed)
	player.eliminated.connect(_on_fighter_eliminated)

func _spawn_bots() -> void:
	var spots := [
		Vector3(12, 1, 10), Vector3(-14, 1, 8),
		Vector3(10, 1, -16), Vector3(-18, 1, -12)
	]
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
	status_label.text = "BRASSAY BATTLEZONE  •  COMBATANTS: %d" % fighters_left
	if is_instance_valid(player):
		health_label.text = "HEALTH: %d" % player.current_health
