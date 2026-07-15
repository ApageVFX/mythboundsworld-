extends RefCounted

## Lekki, deterministyczny builder malego dungeonu biomu.
## Wizualne kostki sa laczone w trzy MultiMeshe, a kolizje pozostaja
## zgrubnymi brylami. DiscoveryArea udostepnia standardowy sygnal body_entered.

const VoxelMaterialLibrary := preload("res://scripts/materials/voxel_material_library.gd")

const DUNGEON_ID := "zapomniany_gaj"
const DUNGEON_NAME := "Zapomniany Gaj"
const LAYOUT_VERSION := 1
const DEFAULT_SEED := 200731


static func build(parent: Node3D, seed_value: int = DEFAULT_SEED) -> Node3D:
	var root := Node3D.new()
	root.name = "ZapomnianyGajDungeon"
	root.set_meta("dungeon_id", DUNGEON_ID)
	root.set_meta("dungeon_name", DUNGEON_NAME)
	root.set_meta("layout_version", LAYOUT_VERSION)
	root.set_meta("seed", seed_value)
	parent.add_child(root)

	var floor_transforms := _build_floor_transforms()
	var stone_transforms := _build_stone_transforms(seed_value)
	var moss_transforms := _build_moss_transforms(seed_value)
	_add_multimesh(
		root,
		"FloorTiles",
		Vector3(0.98, 0.34, 0.98),
		VoxelMaterialLibrary.create_material("stone", Color("#b7aa94"), 8),
		floor_transforms
	)
	_add_multimesh(
		root,
		"RuinsStone",
		Vector3(0.96, 0.96, 0.96),
		VoxelMaterialLibrary.create_material("stone", Color("#938d83"), 8),
		stone_transforms
	)
	_add_multimesh(
		root,
		"MossAccents",
		Vector3(0.58, 0.08, 0.58),
		VoxelMaterialLibrary.create_material("grass", Color("#668952"), 8),
		moss_transforms
	)

	var floor_body := _add_floor_collision(root)
	var ruins_body := _add_ruins_collision(root)
	_add_public_markers(root)
	_add_discovery_area(root)

	var collision_count := floor_body.get_child_count() + ruins_body.get_child_count() + 1
	root.set_meta("draw_group_count", 3)
	root.set_meta("floor_instance_count", floor_transforms.size())
	root.set_meta("stone_instance_count", stone_transforms.size())
	root.set_meta("moss_instance_count", moss_transforms.size())
	root.set_meta("collision_shape_count", collision_count)
	root.set_meta("layout_fingerprint", _fingerprint(stone_transforms, moss_transforms))
	return root


static func clear(parent: Node3D) -> void:
	var previous := parent.get_node_or_null("ZapomnianyGajDungeon")
	if previous != null:
		previous.queue_free()


static func _build_floor_transforms() -> Array[Transform3D]:
	var occupied := {}
	# Kamienny korytarz od bramy do areny.
	for z in range(1, 16):
		for x in range(-2, 3):
			occupied[Vector2i(x, z)] = true
	# Szerszy podest przed wejsciem.
	for z in range(13, 16):
		for x in range(-3, 4):
			occupied[Vector2i(x, z)] = true
	# Arena 13 x 13 pozostaje prosta i czytelna w walce z bossem.
	for z in range(-12, 1):
		for x in range(-6, 7):
			occupied[Vector2i(x, z)] = true

	var cells: Array[Vector2i] = []
	for key in occupied.keys():
		cells.append(key as Vector2i)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y or (a.y == b.y and a.x < b.x)
	)
	var transforms: Array[Transform3D] = []
	for cell in cells:
		transforms.append(Transform3D(Basis.IDENTITY, Vector3(cell.x, -0.17, cell.y)))
	return transforms


static func _build_stone_transforms(seed_value: int) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	# Sciany waskiego podejscia prowadza wzrok do otwartej areny.
	for z in range(1, 15):
		for x in [-3, 3]:
			_append_column(transforms, Vector3(x, 0.0, z), 2)
			if posmod(z + x, 4) != 0:
				transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, 2.5, z)))

	# Obwod areny, z otwartym przejsciem szerokosci pieciu kostek.
	for z in range(-13, 1):
		_append_column(transforms, Vector3(-7, 0.0, z), 2)
		_append_column(transforms, Vector3(7, 0.0, z), 2)
	for x in range(-6, 7):
		_append_column(transforms, Vector3(x, 0.0, -13), 2)
	# Voxelowa brama: dwa slupy i poprzeczna belka bez kosztownego swiatla.
	for y in range(5):
		transforms.append(Transform3D(Basis.IDENTITY, Vector3(-3, y + 0.5, 15)))
		transforms.append(Transform3D(Basis.IDENTITY, Vector3(3, y + 0.5, 15)))
	for x in range(-2, 3):
		transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, 4.5, 15)))

	# Cztery bezkolizyjne filary kadruja pole walki i wyznaczaja bezpieczny srodek.
	for pillar in [Vector3(-4, 0.0, -4), Vector3(4, 0.0, -4), Vector3(-4, 0.0, -9), Vector3(4, 0.0, -9)]:
		_append_column(transforms, pillar, 3)

	# Seed zmienia tylko drobny, bezkolizyjny gruz przy scianach, nie droge gracza.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for index in range(18):
		var side := -1.0 if index % 2 == 0 else 1.0
		var position := Vector3(
			side * rng.randf_range(5.35, 6.25),
			rng.randf_range(0.12, 0.28),
			rng.randf_range(-11.5, -1.2)
		)
		var scale := rng.randf_range(0.28, 0.55)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale, rng.randf_range(0.22, 0.4), scale))
		transforms.append(Transform3D(basis, position))
	return transforms


static func _build_moss_transforms(seed_value: int) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x5A17
	for index in range(26):
		var arena_moss := index >= 8
		var position: Vector3
		if arena_moss:
			var side := -1.0 if index % 2 == 0 else 1.0
			position = Vector3(side * rng.randf_range(5.55, 6.1), 0.04, rng.randf_range(-11.4, -1.0))
		else:
			position = Vector3(rng.randf_range(-2.2, 2.2), 0.04, rng.randf_range(2.0, 13.5))
		var scale := rng.randf_range(0.45, 1.15)
		transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(scale, 1.0, scale)), position))
	return transforms


static func _append_column(transforms: Array[Transform3D], base: Vector3, height: int) -> void:
	for level in range(height):
		transforms.append(Transform3D(Basis.IDENTITY, base + Vector3(0.0, level + 0.5, 0.0)))


static func _add_multimesh(root: Node3D, node_name: String, cube_size: Vector3, material: Material, transforms: Array[Transform3D]) -> void:
	var cube := BoxMesh.new()
	cube.size = cube_size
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


static func _add_floor_collision(root: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "DungeonFloorCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	_add_collision_box(body, Vector3(7.0, 0.34, 15.0), Vector3(0.0, -0.17, 8.0))
	_add_collision_box(body, Vector3(13.0, 0.34, 13.0), Vector3(0.0, -0.17, -6.0))
	return body


static func _add_ruins_collision(root: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "DungeonWallCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	_add_collision_box(body, Vector3(1.0, 2.7, 15.0), Vector3(-3.0, 1.35, 8.0))
	_add_collision_box(body, Vector3(1.0, 2.7, 15.0), Vector3(3.0, 1.35, 8.0))
	_add_collision_box(body, Vector3(1.0, 2.7, 14.0), Vector3(-7.0, 1.35, -6.5))
	_add_collision_box(body, Vector3(1.0, 2.7, 14.0), Vector3(7.0, 1.35, -6.5))
	_add_collision_box(body, Vector3(15.0, 2.7, 1.0), Vector3(0.0, 1.35, -13.0))
	return body


static func _add_collision_box(body: StaticBody3D, size: Vector3, position: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = position
	body.add_child(collision)


static func _add_public_markers(root: Node3D) -> void:
	var entrance := Marker3D.new()
	entrance.name = "EntranceMarker"
	entrance.position = Vector3(0.0, 0.15, 14.0)
	entrance.rotation.y = PI
	entrance.set_meta("marker_type", "entrance")
	root.add_child(entrance)

	var boss := Marker3D.new()
	boss.name = "BossSpawn"
	boss.position = Vector3(0.0, 0.15, -7.0)
	boss.set_meta("marker_type", "boss_spawn")
	root.add_child(boss)


static func _add_discovery_area(root: Node3D) -> void:
	var area := Area3D.new()
	area.name = "DiscoveryArea"
	area.position = Vector3(0.0, 1.0, 12.5)
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	area.set_meta("location_id", DUNGEON_ID)
	root.add_child(area)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.8, 2.2, 3.0)
	collision.shape = shape
	area.add_child(collision)


static func _fingerprint(stones: Array[Transform3D], moss: Array[Transform3D]) -> String:
	var samples: PackedStringArray = []
	for index in range(maxi(0, stones.size() - 8), stones.size()):
		var p := stones[index].origin
		samples.append("%.2f,%.2f,%.2f" % [p.x, p.y, p.z])
	for index in range(mini(6, moss.size())):
		var p := moss[index].origin
		samples.append("%.2f,%.2f,%.2f" % [p.x, p.y, p.z])
	return "|".join(samples).sha256_text()
