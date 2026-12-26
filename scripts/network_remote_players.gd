extends Node3D
## Renders other connected players from authoritative server snapshots.
## Attach as a child of the main game scene.

const REMOTE_COLOR := Color(0.20, 0.25, 0.20)
var remote_nodes: Dictionary = {}
var target_positions: Dictionary = {}
var target_health: Dictionary = {}

func _ready() -> void:
	NetworkSession.match_snapshot_received.connect(_on_snapshot)

func _process(delta: float) -> void:
	for key in remote_nodes:
		var node: Node3D = remote_nodes[key]
		if not is_instance_valid(node):
			continue
		if target_positions.has(key):
			node.position = node.position.lerp(target_positions[key], minf(1.0, delta * 12.0))

func _on_snapshot(snapshot: Dictionary) -> void:
	var local_id := str(multiplayer.get_unique_id())
	var local_player := get_parent().get_node_or_null("Player")
	if is_instance_valid(local_player) and local_player.has_method("apply_network_state") and snapshot.has(local_id):
		var local_data: Dictionary = snapshot[local_id]
		local_player.apply_network_state(local_data.get("position", Vector3.ZERO), int(local_data.get("health", 100)), bool(local_data.get("alive", true)))
	var seen: Dictionary = {}
	for key in snapshot:
		if key == local_id:
			continue
		seen[key] = true
		var data: Dictionary = snapshot[key]
		if not remote_nodes.has(key):
			remote_nodes[key] = _create_remote_player(str(data.get("name", "Operator")))
		var remote: Node3D = remote_nodes[key]
		target_positions[key] = data.get("position", Vector3.ZERO)
		target_health[key] = int(data.get("health", 100))
		remote.visible = bool(data.get("alive", true))
		var health_label := remote.get_node_or_null("HealthLabel") as Label3D
		if health_label:
			health_label.text = "%s  %d HP" % [str(data.get("name", "Operator")), target_health[key]]
	for key in remote_nodes.keys():
		if not seen.has(key):
			remote_nodes[key].queue_free()
			remote_nodes.erase(key)
			target_positions.erase(key)
			target_health.erase(key)

func _create_remote_player(display_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Remote_" + str(remote_nodes.size())
	add_child(root)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.45
	body.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = REMOTE_COLOR
	material.roughness = 0.9
	body.material_override = material
	body.position.y = 0.95
	root.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.24
	sphere.height = 0.48
	head.mesh = sphere
	head.material_override = material
	head.position.y = 1.82
	root.add_child(head)
	var label := Label3D.new()
	label.name = "HealthLabel"
	label.text = display_name + "  100 HP"
	label.position.y = 2.35
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 32
	label.outline_size = 6
	root.add_child(label)
	return root
