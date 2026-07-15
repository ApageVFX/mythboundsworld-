extends Area3D

var item_id := "galaz"
var count := 1
var _base_y := 0.0

func setup(new_item_id: String, new_count: int = 1) -> void:
	item_id = new_item_id
	count = maxi(1, new_count)

func _ready() -> void:
	add_to_group("loot")
	collision_layer = 8
	collision_mask = 2
	monitoring = true
	monitorable = true
	_base_y = position.y
	_build_visual()
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	rotation.y += delta * 1.8
	position.y = _base_y + sin(Time.get_ticks_msec() * 0.004 + get_instance_id()) * 0.12

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	GameState.add_item(item_id, count)
	queue_free()

func _build_visual() -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.42, 0.42, 0.42)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#efcb58")
	material.emission_enabled = true
	material.emission = Color("#806319")
	material.emission_energy_multiplier = 0.45
	mesh.material = material
	mesh_instance.mesh = mesh
	add_child(mesh_instance)
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.75
	shape_node.shape = shape
	add_child(shape_node)
