extends CharacterBody3D

signal eliminated(fighter: Node)

var current_health := 100
var target: Node3D
var attack_timer := 0.0
var wander_timer := 0.0
var wander_direction := Vector3.ZERO

func _ready() -> void:
	var palette := [Color(0.72, 0.19, 0.12), Color(0.82, 0.48, 0.08), Color(0.38, 0.25, 0.68), Color(0.18, 0.48, 0.28)]
	var accent := palette[randi() % palette.size()]
	var suit := _material(accent.darkened(0.35))
	var armor := _material(accent, 0.35, accent * 0.25)
	_add_capsule(Vector3(0, 1.05, 0), 0.72, 0.48, suit)
	_add_sphere(Vector3(0, 1.78, 0), 0.27, armor)
	_add_box(Vector3(0, 1.18, -0.22), Vector3(0.55, 0.42, 0.12), armor)
	_add_box(Vector3(0, 1.82, -0.235), Vector3(0.34, 0.12, 0.08), _material(Color(0.015, 0.06, 0.08), 0.8, Color(0.1, 0.3, 0.9)))
	_add_capsule(Vector3(-0.42, 1.05, 0), 0.62, 0.14, suit)
	_add_capsule(Vector3(0.42, 1.05, 0), 0.62, 0.14, suit)
	_add_capsule(Vector3(-0.17, 0.38, 0), 0.76, 0.17, suit)
	_add_capsule(Vector3(0.17, 0.38, 0), 0.76, 0.17, suit)
	var hitbox := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.9
	shape.radius = 0.38
	hitbox.shape = shape
	hitbox.position.y = 0.95
	add_child(hitbox)

func _material(color: Color, metal: float = 0.0, glow: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.4
	if glow != Color.BLACK:
		m.emission_enabled = true
		m.emission = glow
		m.emission_energy_multiplier = 1.4
	return m

func _add_capsule(pos: Vector3, height: float, radius: float, mat: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.height = height
	mesh.radius = radius
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)

func _add_sphere(pos: Vector3, radius: float, mat: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)

func _add_box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)

func _physics_process(delta: float) -> void:
	if current_health <= 0:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	wander_timer -= delta
	var direction := Vector3.ZERO
	if is_instance_valid(target) and global_position.distance_to(target.global_position) < 32.0:
		direction = target.global_position - global_position
		direction.y = 0
		if direction.length() > 0.1:
			direction = direction.normalized()
		if global_position.distance_to(target.global_position) < 18.0 and attack_timer <= 0.0:
			attack_timer = 1.1
			if target.has_method("take_damage"):
				target.take_damage(8)
	else:
		if wander_timer <= 0.0:
			wander_timer = randf_range(1.5, 4.0)
			wander_direction = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		direction = wander_direction
	velocity.x = direction.x * 3.2
	velocity.z = direction.z * 3.2
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0
	move_and_slide()

func take_damage(amount: int) -> void:
	if current_health <= 0:
		return
	current_health = max(0, current_health - amount)
	if current_health == 0:
		eliminated.emit(self)
		queue_free()
