extends CharacterBody3D

signal eliminated(fighter: Node)

const MAX_HEALTH := 100
var current_health := MAX_HEALTH
var target: Node3D
var attack_timer := 0.0
var wander_timer := 0.0
var wander_direction := Vector3.ZERO

func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.height = 1.8
	mesh.mesh = capsule
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.22, 0.16)
	mesh.material_override = mat
	mesh.position.y = 0.9
	add_child(mesh)
	var hitbox := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.8
	hitbox.shape = shape
	hitbox.position.y = 0.9
	add_child(hitbox)

func _physics_process(delta: float) -> void:
	if current_health <= 0:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	wander_timer -= delta
	var direction := Vector3.ZERO
	if is_instance_valid(target) and global_position.distance_to(target.global_position) < 32.0:
		direction = (target.global_position - global_position)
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
