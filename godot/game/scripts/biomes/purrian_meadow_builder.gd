extends RefCounted

## Lekki generator pierwszego biomu: Purrianskiej Laki.
## Zamiast osobnych wezlow dla kazdej dekoracji buduje kilka MultiMeshy.

const BIOME_ID := "purrian_meadow"
const BIOME_NAME := "Purrianska Laka"
const DEFAULT_SIZE := Vector2i(24, 24)

static func build(parent: Node3D, seed_value: int = 70421, size: Vector2i = DEFAULT_SIZE) -> Node3D:
	var root := Node3D.new()
	root.name = "PurrianMeadowBiome"
	root.set_meta("biome_id", BIOME_ID)
	root.set_meta("seed", seed_value)
	parent.add_child(root)

	var safe_size := Vector2i(maxi(12, size.x), maxi(12, size.y))
	_add_ground(root, safe_size)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var grass: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var margin := 1.5
	for index in range(92):
		var position := Vector3(
			rng.randf_range(-safe_size.x * 0.5 + margin, safe_size.x * 0.5 - margin),
			0.16,
			rng.randf_range(-safe_size.y * 0.5 + margin, safe_size.y * 0.5 - margin)
		)
		var rotation := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		grass.append(Transform3D(rotation.scaled(Vector3(rng.randf_range(0.7, 1.15), rng.randf_range(0.75, 1.35), 1.0)), position))
		if index % 11 == 0:
			flowers.append(Transform3D(Basis.IDENTITY, position + Vector3(0.0, 0.1, 0.0)))

	for index in range(14):
		var position := Vector3(
			rng.randf_range(-safe_size.x * 0.42, safe_size.x * 0.42),
			0.19,
			rng.randf_range(-safe_size.y * 0.42, safe_size.y * 0.42)
		)
		var scale := rng.randf_range(0.55, 1.15)
		stones.append(Transform3D(Basis.IDENTITY.scaled(Vector3(scale, rng.randf_range(0.45, 0.8), scale)), position))

	for index in range(5):
		var angle := TAU * float(index) / 5.0 + rng.randf_range(-0.18, 0.18)
		var radius := minf(safe_size.x, safe_size.y) * rng.randf_range(0.32, 0.42)
		var position := Vector3(cos(angle) * radius, 1.05, sin(angle) * radius)
		trunks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.9, 2.6, 0.9)), position))
		crowns.append(Transform3D(Basis.IDENTITY.scaled(Vector3(3.2, 2.4, 3.2)), position + Vector3(0.0, 2.15, 0.0)))

	_add_multimesh(root, "GrassTufts", Vector3(0.12, 0.46, 0.12), Color("#50ad55"), grass)
	_add_multimesh(root, "MeadowFlowers", Vector3(0.18, 0.18, 0.18), Color("#ffe184"), flowers)
	_add_multimesh(root, "SoftStones", Vector3(0.74, 0.55, 0.68), Color("#8f9b91"), stones)
	_add_multimesh(root, "TreeTrunks", Vector3(0.72, 0.85, 0.72), Color("#77533a"), trunks)
	_add_multimesh(root, "TreeCrowns", Vector3(0.85, 0.85, 0.85), Color("#3c9250"), crowns)
	root.set_meta("decoration_instances", grass.size() + flowers.size() + stones.size() + trunks.size() + crowns.size())
	return root

static func clear(parent: Node3D) -> void:
	var previous := parent.get_node_or_null("PurrianMeadowBiome")
	if previous != null:
		previous.queue_free()

static func _add_ground(root: Node3D, size: Vector2i) -> void:
	var body := StaticBody3D.new()
	body.name = "MeadowGround"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	var dimensions := Vector3(size.x, 0.4, size.y)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#69bd5b")
	material.roughness = 0.96
	mesh.material = material
	mesh_instance.mesh = mesh
	mesh_instance.position.y = -0.2
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	collision.position.y = -0.2
	body.add_child(collision)

static func _add_multimesh(root: Node3D, node_name: String, cube_size: Vector3, color: Color, transforms: Array[Transform3D]) -> void:
	var cube := BoxMesh.new()
	cube.size = cube_size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.94
	cube.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = cube
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	root.add_child(instance)
