extends CharacterBody3D

signal health_changed(value: int)
signal eliminated(fighter: Node)
signal respawned(fighter: Node)
signal ammo_changed(magazine: int, reserve: int, reloading: bool)
signal weapon_changed(weapon: Dictionary)

const WEAPON_CATALOG = preload("res://scripts/weapon_catalog.gd")
const SPEED := 8.0
const MAX_HEALTH := 200
const RESPAWN_DELAY := 6.0
const RELOAD_DURATION := 1.6
var current_health := MAX_HEALTH
var weapon_list: Array[Dictionary] = []
var current_weapon_index := 0
var magazine_ammo := 30
var reserve_ammo := 90
var reload_timer := 0.0
var is_reloading := false
var is_eliminated := false
var respawn_timer := 0.0
var spawn_position := Vector3.ZERO
var fire_cooldown := 0.0
var camera: Camera3D
var camera_pivot: Node3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var walk_clock := 0.0
var mobile_move_vector := Vector2.ZERO

func _ready() -> void:
	weapon_list = WEAPON_CATALOG.get_weapons()
	_equip_weapon(0)
	_build_character()
	spawn_position = global_position

func _build_character() -> void:
	var suit := _material(Color(0.20, 0.24, 0.16), 0.0)
	var armor := _material(Color(0.38, 0.36, 0.27), 0.05)
	var visor := _material(Color(0.10, 0.12, 0.11), 0.05)
	var weapon_metal := _material(Color(0.12, 0.13, 0.12), 0.25)
	var weapon_grip := _material(Color(0.16, 0.14, 0.11), 0.0)
	_add_capsule("Torso", Vector3(0, 1.05, 0), 0.72, 0.48, suit)
	_add_sphere("Head", Vector3(0, 1.78, 0), 0.27, armor)
	_add_box("ChestArmor", Vector3(0, 1.18, -0.22), Vector3(0.55, 0.42, 0.12), armor)
	_add_box("Visor", Vector3(0, 1.82, -0.235), Vector3(0.34, 0.12, 0.08), visor)
	_add_capsule("LeftArm", Vector3(-0.42, 1.05, 0), 0.62, 0.14, suit)
	_add_capsule("RightArm", Vector3(0.42, 1.05, 0), 0.62, 0.14, suit)
	left_leg = _add_capsule("LeftLeg", Vector3(-0.17, 0.38, 0), 0.76, 0.17, suit)
	right_leg = _add_capsule("RightLeg", Vector3(0.17, 0.38, 0), 0.76, 0.17, suit)
	_add_box("Backpack", Vector3(0, 1.12, 0.28), Vector3(0.48, 0.58, 0.24), _material(Color(0.16, 0.17, 0.13), 0.0))
	_add_box("RifleReceiver", Vector3(0.34, 1.18, -0.48), Vector3(0.16, 0.16, 0.72), weapon_metal)
	_add_box("RifleBarrel", Vector3(0.34, 1.18, -0.91), Vector3(0.055, 0.055, 0.42), weapon_metal)
	_add_box("RifleStock", Vector3(0.34, 1.18, -0.08), Vector3(0.12, 0.13, 0.28), weapon_grip)
	_add_box("RifleGrip", Vector3(0.34, 1.02, -0.42), Vector3(0.09, 0.22, 0.11), weapon_grip)
	_add_box("RifleSight", Vector3(0.34, 1.29, -0.47), Vector3(0.06, 0.08, 0.08), weapon_metal)
	var hitbox := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.9
	shape.radius = 0.38
	hitbox.shape = shape
	hitbox.position.y = 0.95
	add_child(hitbox)

	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.5, 0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 2.8, 6.5)
	camera.rotation_degrees.x = 25
	camera.current = true
	camera.fov = 75
	camera_pivot.add_child(camera)

func _material(color: Color, metal: float = 0.0, glow: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.82
	return m

func _add_capsule(label: String, pos: Vector3, height: float, radius: float, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := CapsuleMesh.new()
	mesh.height = height
	mesh.radius = radius
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)
	return node

func _add_sphere(label: String, pos: Vector3, radius: float, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)

func _add_box(label: String, pos: Vector3, size: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)

	
func _physics_process(delta: float) -> void:
	if is_eliminated:
		if NetworkSession.connected:
			return
		respawn_timer = maxf(0.0, respawn_timer - delta)
		if respawn_timer <= 0.0:
			_respawn()
		return
	if current_health <= 0:
		return
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if is_reloading:
		reload_timer = maxf(0.0, reload_timer - delta)
		if reload_timer <= 0.0:
			_finish_reload()
	if Input.is_action_just_pressed("reload"):
		reload()
	var input_vector := mobile_move_vector if mobile_move_vector.length() > 0.08 else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if NetworkSession.connected:
		NetworkSession.send_movement(input_vector)
		velocity = Vector3.ZERO
		return
	var direction := Vector3(input_vector.x, 0, input_vector.y)
	if direction.length() > 0.1:
		direction = direction.normalized()
		walk_clock += delta * 10.0
		left_leg.rotation.x = sin(walk_clock) * 0.48
		right_leg.rotation.x = -sin(walk_clock) * 0.48
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 8.0)
	else:
		left_leg.rotation.x = move_toward(left_leg.rotation.x, 0.0, delta * 3.0)
		right_leg.rotation.x = move_toward(right_leg.rotation.x, 0.0, delta * 3.0)
		velocity.x = move_toward(velocity.x, 0, SPEED * delta * 5.0)
		velocity.z = move_toward(velocity.z, 0, SPEED * delta * 5.0)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0
	move_and_slide()
	if Input.is_action_just_pressed("fire"):
		fire()

func set_mobile_move_vector(value: Vector2) -> void:
	mobile_move_vector = value.limit_length(1.0)

func fire() -> void:
	if fire_cooldown > 0.0 or current_health <= 0 or is_reloading:
		return
	if magazine_ammo <= 0:
		reload()
		return
	magazine_ammo -= 1
	ammo_changed.emit(magazine_ammo, reserve_ammo, is_reloading)
	fire_cooldown = float(current_weapon().get("fire_interval", 0.35))
	if NetworkSession.connected:
		NetworkSession.request_fire(-camera.global_transform.basis.z)
		return
	var from := camera.global_position
	var forward := -camera.global_transform.basis.z
	var shot_range := float(current_weapon().get("range", 70.0))
	var query := PhysicsRayQueryParameters3D.create(from, from + forward * shot_range)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_method("take_damage"):
		hit.collider.take_damage(int(current_weapon().get("damage", 25)))

func reload() -> void:
	if is_reloading or magazine_ammo >= int(current_weapon().get("magazine", 30)) or reserve_ammo <= 0 or current_health <= 0:
		return
	is_reloading = true
	reload_timer = RELOAD_DURATION
	ammo_changed.emit(magazine_ammo, reserve_ammo, is_reloading)

func _finish_reload() -> void:
	var needed := int(current_weapon().get("magazine", 30)) - magazine_ammo
	var loaded := mini(needed, reserve_ammo)
	magazine_ammo += loaded
	reserve_ammo -= loaded
	is_reloading = false
	ammo_changed.emit(magazine_ammo, reserve_ammo, is_reloading)

func current_weapon() -> Dictionary:
	if weapon_list.is_empty():
		return {"name": "Starter Rifle", "class": "Assault Rifle", "damage": 25, "fire_interval": 0.35, "magazine": 30, "reserve": 90, "range": 70.0}
	return weapon_list[current_weapon_index]

func pickup_weapon(index: int) -> void:
	if index < 0 or index >= weapon_list.size() or is_reloading:
		return
	_equip_weapon(index)

func switch_weapon(step: int) -> void:
	if weapon_list.is_empty() or is_reloading:
		return
	_equip_weapon(posmod(current_weapon_index + step, weapon_list.size()))

func _equip_weapon(index: int) -> void:
	if weapon_list.is_empty():
		return
	current_weapon_index = index
	var selected := current_weapon()
	magazine_ammo = int(selected["magazine"])
	reserve_ammo = int(selected["reserve"])
	is_reloading = false
	reload_timer = 0.0
	fire_cooldown = 0.0
	weapon_changed.emit(selected)
	ammo_changed.emit(magazine_ammo, reserve_ammo, false)

func take_damage(amount: int) -> void:
	if current_health <= 0:
		return
	current_health = max(0, current_health - amount)
	health_changed.emit(current_health)
	if current_health == 0 and not is_eliminated:
		is_eliminated = true
		respawn_timer = RESPAWN_DELAY
		mobile_move_vector = Vector2.ZERO
		velocity = Vector3.ZERO
		# Keep this node and its camera alive so the arena remains visible after death.
		eliminated.emit(self)

func _unhandled_input(event: InputEvent) -> void:
	if is_eliminated:
		return
	if event is InputEventScreenDrag and event.position.x >= get_viewport().get_visible_rect().size.x * 0.38:
		camera_pivot.rotation.y -= event.relative.x * 0.004
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - event.relative.y * 0.003, deg_to_rad(-35.0), deg_to_rad(20.0))
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera_pivot.rotation.y -= event.relative.x * 0.003
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - event.relative.y * 0.003, deg_to_rad(-35.0), deg_to_rad(20.0))

func apply_network_state(server_position: Vector3, server_health: int, server_alive: bool) -> void:
	global_position = server_position
	velocity = Vector3.ZERO
	if not server_alive:
		if not is_eliminated:
			current_health = 0
			health_changed.emit(current_health)
			is_eliminated = true
			mobile_move_vector = Vector2.ZERO
			eliminated.emit(self)
		return
	if is_eliminated:
		current_health = server_health
		is_eliminated = false
		respawn_timer = 0.0
		magazine_ammo = int(current_weapon().get("magazine", 30))
		reserve_ammo = int(current_weapon().get("reserve", 90))
		is_reloading = false
		reload_timer = 0.0
		fire_cooldown = 0.0
		ammo_changed.emit(magazine_ammo, reserve_ammo, false)
		respawned.emit(self)
	elif current_health != server_health:
		current_health = server_health
	health_changed.emit(current_health)

func _respawn() -> void:
	current_health = MAX_HEALTH
	is_eliminated = false
	respawn_timer = 0.0
	global_position = spawn_position
	velocity = Vector3.ZERO
	mobile_move_vector = Vector2.ZERO
	magazine_ammo = int(current_weapon().get("magazine", 30))
	reserve_ammo = int(current_weapon().get("reserve", 90))
	is_reloading = false
	reload_timer = 0.0
	fire_cooldown = 0.0
	health_changed.emit(current_health)
	ammo_changed.emit(magazine_ammo, reserve_ammo, false)
	respawned.emit(self)
