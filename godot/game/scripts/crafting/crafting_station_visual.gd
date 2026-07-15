extends RefCounted

## Przyjazne wizuale czterech stacji. Kazdy preset uzywa maksymalnie trzech
## grup MultiMesh, aby cala stacja pozostala tania na Intel UHD 620.

const VoxelMaterials = preload("res://scripts/materials/voxel_material_library.gd")

const VOXEL_SIZE := 0.14
const VISUAL_VERSION := "crafting_station_visual_v1"


static func build(parent: Node3D, visual_kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "CraftingStationVisual"
	root.set_meta("visual_id", "%s_%s" % [VISUAL_VERSION, visual_kind])
	root.set_meta("station_visual_kind", visual_kind)
	parent.add_child(root)

	var groups := _build_groups(visual_kind)
	var voxel_count := 0
	var draw_group_count := 0
	for group_variant in groups:
		var group: Dictionary = group_variant
		var positions: Array = group.get("positions", [])
		if positions.is_empty():
			continue
		voxel_count += positions.size()
		draw_group_count += 1
		_add_multimesh(
			root,
			str(group.get("name", "Voxels")),
			str(group.get("material", "stone")),
			group.get("tint", Color.WHITE),
			positions
		)
	root.set_meta("voxel_count", voxel_count)
	root.set_meta("draw_group_count", draw_group_count)
	return root


static func set_enabled(root: Node3D, enabled: bool) -> void:
	if not is_instance_valid(root):
		return
	root.visible = enabled
	root.set_meta("enabled", enabled)


static func _build_groups(visual_kind: String) -> Array[Dictionary]:
	match visual_kind:
		"alchemy_table":
			return _alchemy_table_groups()
		"anvil_forge":
			return _anvil_forge_groups()
		"first_aid_kit":
			return _first_aid_groups()
		"campfire_workbench":
			return _campfire_workbench_groups()
	return _alchemy_table_groups()


static func _alchemy_table_groups() -> Array[Dictionary]:
	var wood: Array[Vector3] = []
	var glass: Array[Vector3] = []
	var cloth: Array[Vector3] = []
	_add_block(wood, Vector3i(-5, 5, -2), Vector3i(5, 6, 2))
	for x in [-4, 4]:
		for z in [-2, 2]:
			_add_block(wood, Vector3i(x, 0, z), Vector3i(x, 4, z))
	_add_block(wood, Vector3i(-4, 2, -1), Vector3i(4, 2, 1))
	for point in [Vector3i(-3, 7, 0), Vector3i(-3, 8, 0), Vector3i(0, 7, 0), Vector3i(0, 8, 0), Vector3i(3, 7, 0), Vector3i(3, 8, 0)]:
		glass.append(Vector3(point) * VOXEL_SIZE)
	for point in [Vector3i(-4, 7, -2), Vector3i(-3, 7, -2), Vector3i(-2, 7, -2), Vector3i(2, 7, -2), Vector3i(3, 7, -2), Vector3i(4, 7, -2), Vector3i(0, 7, 2), Vector3i(0, 8, 2)]:
		cloth.append(Vector3(point) * VOXEL_SIZE)
	return [
		{"name": "WarmWood", "material": "wood", "tint": Color("#a8794b"), "positions": wood},
		{"name": "PotionGlass", "material": "ore", "tint": Color("#85d7d2"), "positions": glass},
		{"name": "HerbsAndCloth", "material": "fabric", "tint": Color("#aa6fc1"), "positions": cloth},
	]


static func _anvil_forge_groups() -> Array[Dictionary]:
	var stone: Array[Vector3] = []
	var metal: Array[Vector3] = []
	var ember: Array[Vector3] = []
	_add_block(stone, Vector3i(-6, 0, -3), Vector3i(-1, 2, 3))
	_add_block(stone, Vector3i(-5, 3, -2), Vector3i(-2, 5, 2))
	_add_block(stone, Vector3i(2, 0, -2), Vector3i(5, 1, 2))
	_add_block(metal, Vector3i(3, 2, -1), Vector3i(4, 5, 1))
	_add_block(metal, Vector3i(1, 6, -2), Vector3i(6, 7, 2))
	_add_block(metal, Vector3i(5, 5, -1), Vector3i(7, 6, 1))
	for x in range(-5, -1):
		for z in range(-2, 3):
			ember.append(Vector3(x, 6 + posmod(x + z, 2), z) * VOXEL_SIZE)
	return [
		{"name": "ForgeStone", "material": "stone", "tint": Color("#6f747c"), "positions": stone},
		{"name": "AnvilMetal", "material": "ore", "tint": Color("#8b99a7"), "positions": metal},
		{"name": "FriendlyEmbers", "material": "fabric", "tint": Color("#ee8246"), "positions": ember},
	]


static func _first_aid_groups() -> Array[Dictionary]:
	var box: Array[Vector3] = []
	var cloth: Array[Vector3] = []
	var mark: Array[Vector3] = []
	_add_block(box, Vector3i(-4, 0, -2), Vector3i(4, 4, 2))
	_add_block(cloth, Vector3i(-3, 5, -1), Vector3i(3, 6, 1))
	_add_block(cloth, Vector3i(-5, 1, 3), Vector3i(-1, 2, 4))
	for point in [Vector3i(0, 1, 3), Vector3i(0, 2, 3), Vector3i(0, 3, 3), Vector3i(-1, 2, 3), Vector3i(1, 2, 3)]:
		mark.append(Vector3(point) * VOXEL_SIZE)
	return [
		{"name": "SupplyBox", "material": "wood", "tint": Color("#c59a62"), "positions": box},
		{"name": "CleanBandages", "material": "fabric", "tint": Color("#eee5d2"), "positions": cloth},
		{"name": "AidMark", "material": "fabric", "tint": Color("#d95f62"), "positions": mark},
	]


static func _campfire_workbench_groups() -> Array[Dictionary]:
	var wood: Array[Vector3] = []
	var stone: Array[Vector3] = []
	var flame: Array[Vector3] = []
	_add_block(wood, Vector3i(-7, 5, -2), Vector3i(1, 6, 2))
	for x in [-6, 0]:
		for z in [-2, 2]:
			_add_block(wood, Vector3i(x, 0, z), Vector3i(x, 4, z))
	_add_block(wood, Vector3i(3, 1, -1), Vector3i(7, 2, 0))
	_add_block(wood, Vector3i(4, 1, -2), Vector3i(6, 2, 1))
	for point in [Vector3i(3, 0, -3), Vector3i(5, 0, -4), Vector3i(7, 0, -3), Vector3i(8, 0, -1), Vector3i(7, 0, 1), Vector3i(5, 0, 2), Vector3i(3, 0, 1), Vector3i(2, 0, -1)]:
		stone.append(Vector3(point) * VOXEL_SIZE)
	for point in [Vector3i(5, 1, -1), Vector3i(5, 2, -1), Vector3i(5, 3, -1), Vector3i(4, 2, -1), Vector3i(6, 2, -1), Vector3i(5, 4, -1)]:
		flame.append(Vector3(point) * VOXEL_SIZE)
	return [
		{"name": "WorkbenchAndLogs", "material": "wood", "tint": Color("#91613c"), "positions": wood},
		{"name": "CampfireRing", "material": "stone", "tint": Color("#85898b"), "positions": stone},
		{"name": "WarmFlame", "material": "fabric", "tint": Color("#f2a33f"), "positions": flame},
	]


static func _add_block(positions: Array[Vector3], minimum: Vector3i, maximum: Vector3i) -> void:
	for x in range(minimum.x, maximum.x + 1):
		for y in range(minimum.y, maximum.y + 1):
			for z in range(minimum.z, maximum.z + 1):
				positions.append(Vector3(x, y, z) * VOXEL_SIZE)


static func _add_multimesh(root: Node3D, node_name: String, material_kind: String, tint: Color, positions: Array) -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * VOXEL_SIZE
	cube.material = VoxelMaterials.create_material(material_kind, tint, 8)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = cube
	multimesh.instance_count = positions.size()
	for index in range(positions.size()):
		multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, positions[index]))
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	root.add_child(instance)
