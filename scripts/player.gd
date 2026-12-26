extends CharacterBody3D

signal health_changed(value: int)
signal eliminated(fighter: Node)

const SPEED := 8.0
const MAX_HEALTH := 100
var current_health := MAX_HEALTH
var fire_cooldown := 0.0
var camera_pivot: Node3D
var camera: Camera3D
var body_mesh: MeshInstance3D
var touch_move := Vector2.ZERO

func _ready() -> void:
	_build_character()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_character() -> void:
	var capsule := CapsuleMesh.new()
	capsule.height = 1.8
	body_mesh = MeshInstance3D.new()
	body_mesh.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.55, 0.88)
	body_mesh.material_override = material
	body_mesh.position.y = 0.9
	add_child(body_mesh)
	var hitbox := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.8
	hitbox.shape = shape
	hitbox.position.y = 0.9
	add_child(hitbox)

	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.4, 0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 3.0, 7.0)
	camera.rotation_degrees.x = -18
	camera.current = true
	camera_pivot.add_child(camera)

func _physics_process(delta: float) -> void:
	if current_health <= 0:
		return
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if touch_move.length() > 0.1:
		input_vector = touch_move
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
