extends CharacterBody3D

signal health_changed(value: int)
signal eliminated(fighter: Node)

const SPEED := 8.0
const MAX_HEALTH := 100
var current_health := MAX_HEALTH
var fire_cooldown := 0.0
var camera: Camera3D

func _ready() -> void:
	_build_character()

func _build_character() -> void:
	var suit := _material(Color(0.07, 0.25, 0.34), 0.55)
	var armor := _material(Color(0.12, 0.58, 0.68), 0.35, Color(0.02, 0.3, 0.4))
	var visor := _material(Color(0.015, 0.08, 0.12), 0.8, Color(0.02, 0.45, 0.7))
	_add_capsule("Torso", Vector3(0, 1.05, 0), 0.72, 0.48, suit)
	_add_sphere("Head", Vector3(0, 1.78, 0), 0.27, armor)
	_add_box("ChestArmor", Vector3(0, 1.18, -0.22), Vector3(0.55, 0.42, 0.12), armor)
	_add_box("Visor", Vector3(0, 1.82, -0.235), Vector3(0.34, 0.12, 0.08), visor)
	_add_capsule("LeftArm", Vector3(-0.42, 1.05, 0), 0.62, 0.14, suit)
	_add_capsule("RightArm", Vector3(0.42, 1.05, 0), 0.62, 0.14, suit)
	_add_capsule("LeftLeg", Vector3(-0.17, 0.38, 0), 0.76, 0.17, suit)
	_add_capsule("RightLeg", Vector3(0.17, 0.38, 0), 0.76, 0.17, suit)
	_add_box("Backpack", Vector3(0, 1.12, 0.28), Vector3(0.48, 0.58, 0.24), _material(Color(0.035, 0.07, 0.09), 0.45))
	var hitbox := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.9
	shape.radius = 0.38
	hitbox.shape = shape
	hitbox.position.y = 0.95
	add_child(hitbox)

	var pivot := Node3D.new()
	pivot.position = Vector3(0, 1.5, 0)
	add_child(pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 2.8, 6.5)
	camera.rotation_degrees.x = -17
	camera.current = true
	camera.fov = 75
	pivot.add_child(camera)

func _material(color: Color, metal: float = 0.0, glow: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.38
	if glow != Color.BLACK:
		m.emission_enabled = true
		m.emission = glow
		m.emission_energy_multiplier = 1.5
	return m

func _add_capsule(label: String, pos: Vector3, height: float, radius: float, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := CapsuleMesh.new()
	mesh.height = height
	mesh.radius = radius
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)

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
	if current_health <= 0:
		return
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input_vector.x, 0, input_vector.y)
	if direction.length() > 0.1:
		direction = direction.normalized()
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 8.0)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED * delta * 5.0)
		velocity.z = move_toward(velocity.z, 0, SPEED * delta * 5.0)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0
	move_and_slide()
	if Input.is_action_just_pressed("fire"):
		fire()

func fire() -> void:
	if fire_cooldown > 0.0 or current_health <= 0:
		return
	fire_cooldown = 0.35
	var from := camera.global_position
	var forward := -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + forward * 70.0)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_method("take_damage"):
		hit.collider.take_damage(25)

func take_damage(amount: int) -> void:
	if current_health <= 0:
		return
	current_health = max(0, current_health - amount)
	health_changed.emit(current_health)
	if current_health == 0:
		eliminated.emit(self)
		queue_free()
