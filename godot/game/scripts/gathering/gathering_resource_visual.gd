extends RefCounted

## Tanie, przyjazne wizuale zasobow zbierackich. Kazdy kolor/material jest
## pojedyncza grupa MultiMesh, wiec zasob nie tworzy wezla na kazdy voxel.

const VoxelMaterials = preload("res://scripts/materials/voxel_material_library.gd")

const VOXEL_SIZE := 0.16
const VISUAL_VERSION := "gathering_resource_visual_v1"


static func build(parent: Node3D, visual_kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "GatheringVisual"
	root.set_meta("visual_id", "%s_%s" % [VISUAL_VERSION, visual_kind])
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


static func set_depleted(root: Node3D, depleted: bool) -> void:
	if not is_instance_valid(root):
		return
	root.visible = not depleted
	root.set_meta("depleted", depleted)


static func _build_groups(visual_kind: String) -> Array[Dictionary]:
	match visual_kind:
		"gold_ore":
			return _gold_ore_groups()
		"meadow_herb":
			return _herb_groups()
		"ember_bloom":
			return _herb_groups(Color("#c64d38"), Color("#f08b36"), Color("#ffd065"))
		"moonleaf":
			return _herb_groups(Color("#386b71"), Color("#71b6ad"), Color("#b7c8ff"))
		"heartwood_bloom":
			return _herb_groups(Color("#526d42"), Color("#95c96d"), Color("#f0df83"))
		"natural_spring":
			return _spring_groups(false)
		"village_well":
			return _spring_groups(true)
		"branch_tree":
			return _tree_groups()
		"fishing_spot":
			return _fishing_groups()
		"loose_stone":
			return _loose_stone_groups()
		"fallen_wood":
			return _fallen_wood_groups()
	return _gold_ore_groups()


static func _gold_ore_groups() -> Array[Dictionary]:
	var stone: Array[Vector3] = []
	var gold: Array[Vector3] = []
	for y in range(4):
		var radius := 3 - y
		for x in range(-radius, radius + 1):
			for z in range(-radius, radius + 1):
				if abs(x) + abs(z) > radius + 1:
					continue
				stone.append(Vector3(x, y, z) * VOXEL_SIZE)
	for point in [Vector3(-2, 1, 3.05), Vector3(-1, 1, 3.05), Vector3(0, 2, 2.05), Vector3(1, 2, 2.05), Vector3(2, 1, 2.05), Vector3(-2, 2, -2.05)]:
		gold.append(point * VOXEL_SIZE)
	return [
		{"name": "Stone", "material": "stone", "tint": Color("#7b858c"), "positions": stone},
		{"name": "GoldVein", "material": "ore", "tint": Color("#efc858"), "positions": gold},
	]


static func _herb_groups(stem_tint: Color = Color("#489858"), leaf_tint: Color = Color("#77c95d"), flower_tint: Color = Color("#df92cf")) -> Array[Dictionary]:
	var stem: Array[Vector3] = []
	var leaves: Array[Vector3] = []
	var flower: Array[Vector3] = []
	for y in range(5):
		stem.append(Vector3(0, y, 0) * VOXEL_SIZE)
	for point in [Vector3(-1, 1, 0), Vector3(-2, 1, 0), Vector3(1, 2, 0), Vector3(2, 2, 0), Vector3(0, 2, -1), Vector3(0, 2, -2), Vector3(0, 3, 1), Vector3(0, 3, 2)]:
		leaves.append(point * VOXEL_SIZE)
	for point in [Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		flower.append((Vector3(0, 5, 0) + point) * VOXEL_SIZE)
	return [
		{"name": "Stem", "material": "grass", "tint": stem_tint, "positions": stem},
		{"name": "Leaves", "material": "grass", "tint": leaf_tint, "positions": leaves},
		{"name": "Flower", "material": "fabric", "tint": flower_tint, "positions": flower},
	]


static func _spring_groups(is_well: bool) -> Array[Dictionary]:
	var stone: Array[Vector3] = []
	var water: Array[Vector3] = []
	var wood: Array[Vector3] = []
	var radius := 4 if is_well else 3
	for x in range(-radius, radius + 1):
		for z in range(-radius, radius + 1):
			var edge := absi(x) == radius or absi(z) == radius
			if edge and (is_well or posmod(x + z, 2) == 0):
				stone.append(Vector3(x, 0, z) * VOXEL_SIZE)
				if is_well:
					stone.append(Vector3(x, 1, z) * VOXEL_SIZE)
			elif not edge:
				water.append(Vector3(x, 0.15, z) * VOXEL_SIZE)
	if is_well:
		for side in [-radius, radius]:
			for y in range(2, 8):
				wood.append(Vector3(side, y, 0) * VOXEL_SIZE)
		for x in range(-radius, radius + 1):
			wood.append(Vector3(x, 7, 0) * VOXEL_SIZE)
	return [
		{"name": "Rim", "material": "stone", "tint": Color("#839096"), "positions": stone},
		{"name": "Water", "material": "ore", "tint": Color("#55b9cf"), "positions": water},
		{"name": "Frame", "material": "wood", "tint": Color("#79543a"), "positions": wood},
	]


static func _tree_groups() -> Array[Dictionary]:
	var trunk: Array[Vector3] = []
	var branches: Array[Vector3] = []
	var crown: Array[Vector3] = []
	for y in range(9):
		trunk.append(Vector3(0, y, 0) * VOXEL_SIZE)
		trunk.append(Vector3(1, y, 0) * VOXEL_SIZE)
	for side in [-1, 1]:
		for step in range(4):
			branches.append(Vector3(side * (step + 1), 5 + step / 2, 0) * VOXEL_SIZE)
	for y in range(7, 12):
		for x in range(-3, 5):
			for z in range(-2, 3):
				if abs(x) + abs(z) + abs(y - 9) > 5:
					continue
				crown.append(Vector3(x, y, z) * VOXEL_SIZE)
	return [
		{"name": "Trunk", "material": "wood", "tint": Color("#8c633c"), "positions": trunk},
		{"name": "Branches", "material": "wood", "tint": Color("#6f4a31"), "positions": branches},
		{"name": "Crown", "material": "grass", "tint": Color("#5eaa54"), "positions": crown},
	]


static func _fishing_groups() -> Array[Dictionary]:
	var water: Array[Vector3] = []
	var sparkle: Array[Vector3] = []
	var bobber: Array[Vector3] = []
	for x in range(-4, 5):
		for z in range(-4, 5):
			var distance: int = absi(x) + absi(z)
			if distance in [3, 4] or (distance == 5 and posmod(x + z, 2) == 0):
				water.append(Vector3(x, 0, z) * VOXEL_SIZE)
	for point in [Vector3(-3, 0.25, 0), Vector3(3, 0.25, 1), Vector3(0, 0.25, -3), Vector3(2, 0.25, -2)]:
		sparkle.append(point * VOXEL_SIZE)
	bobber.append(Vector3(0, 1, 0) * VOXEL_SIZE)
	bobber.append(Vector3(0, 2, 0) * VOXEL_SIZE)
	return [
		{"name": "WaterRipple", "material": "stone", "tint": Color("#4e9fcb"), "positions": water},
		{"name": "Sparkle", "material": "ore", "tint": Color("#9de8f2"), "positions": sparkle},
		{"name": "Bobber", "material": "fabric", "tint": Color("#e66a68"), "positions": bobber},
	]


static func _loose_stone_groups() -> Array[Dictionary]:
	var stone: Array[Vector3] = []
	var highlights: Array[Vector3] = []
	for point in [
		Vector3(-2, 0, -1), Vector3(-1, 0, -1), Vector3(0, 0, -1), Vector3(1, 0, -1),
		Vector3(-2, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(2, 0, 0),
		Vector3(-1, 0, 1), Vector3(0, 0, 1), Vector3(1, 0, 1),
		Vector3(-1, 1, 0), Vector3(0, 1, -1), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(0, 1, 1),
		Vector3(0, 2, 0),
	]:
		stone.append(point * VOXEL_SIZE)
	for point in [Vector3(-1, 1, -1.02), Vector3(0, 2, -0.02), Vector3(1, 1, -0.02)]:
		highlights.append(point * VOXEL_SIZE)
	return [
		{"name": "Stone", "material": "stone", "tint": Color("#78848a"), "positions": stone},
		{"name": "SoftHighlights", "material": "stone", "tint": Color("#a8b0ae"), "positions": highlights},
	]


static func _fallen_wood_groups() -> Array[Dictionary]:
	var bark: Array[Vector3] = []
	var cut_ends: Array[Vector3] = []
	for x in range(-5, 6):
		for y in range(2):
			for z in range(2):
				bark.append(Vector3(x, y, z) * VOXEL_SIZE)
	for point in [Vector3(-5.02, 0, 0), Vector3(-5.02, 1, 0), Vector3(-5.02, 0, 1), Vector3(-5.02, 1, 1)]:
		cut_ends.append(point * VOXEL_SIZE)
	for point in [Vector3(2, 2, 0), Vector3(3, 3, 0), Vector3(4, 4, 0), Vector3(-1, 2, 1), Vector3(-2, 3, 1)]:
		bark.append(point * VOXEL_SIZE)
	return [
		{"name": "Bark", "material": "wood", "tint": Color("#765036"), "positions": bark},
		{"name": "CutEnds", "material": "wood", "tint": Color("#c09460"), "positions": cut_ends},
	]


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
