class_name PurrianVillageBuilder
extends RefCounted

## Deterministic first Purrian village shell. Architecture is grouped by
## material into a handful of MultiMeshes; collisions describe whole buildings
## instead of individual voxels.

const VoxelMaterials := preload("res://scripts/materials/voxel_material_library.gd")

const LAYOUT_VERSION := 1
const DEFAULT_POI_ID := "first_hearth"
const DEFAULT_NAME := "Hearthglow Hamlet"
const DEFAULT_FOOTPRINT := Vector2(24.0, 20.0)
const NPC_ROLES := ["trainer", "recipe_merchant", "blacksmith", "general_merchant"]


const BUILD_SCALE := 2.0


static func build(parent: Node3D = null, definition: Dictionary = {}) -> Node3D:
	var seed_value := int(definition.get("variant_seed", definition.get("seed", 25001)))
	var root := Node3D.new()
	root.name = str(definition.get("node_name", "PurrianVillageHearthglow"))
	root.set_meta("poi_id", str(definition.get("id", DEFAULT_POI_ID)))
	root.set_meta("display_name", str(definition.get("display_name", DEFAULT_NAME)))
	root.set_meta("layout_version", LAYOUT_VERSION)
	root.set_meta("variant_seed", seed_value)
	root.set_meta("footprint_size", definition.get("footprint_size", [DEFAULT_FOOTPRINT.x, DEFAULT_FOOTPRINT.y]))
	if parent != null:
		parent.add_child(root)

	var groups := _build_visual_groups(seed_value)
	var visual_instances := 0
	var draw_groups := 0
	for group_variant in groups:
		var group: Dictionary = group_variant
		var transforms: Array[Transform3D] = group.get("transforms", [])
		if transforms.is_empty():
			continue
		_add_multimesh(
			root,
			str(group.get("name", "VillageVoxels")),
			str(group.get("material", "stone")),
			group.get("tint", Color.WHITE),
			transforms
		)
		visual_instances += transforms.size()
		draw_groups += 1

	var collision_body := _add_collisions(root)
	_add_markers(root, seed_value)
	_add_discovery_area(root, definition)
	var fingerprint := _layout_fingerprint(groups, seed_value)
	root.set_meta("draw_group_count", draw_groups)
	root.set_meta("visual_instance_count", visual_instances)
	root.set_meta("collision_shape_count", collision_body.get_child_count())
	root.set_meta("npc_marker_count", NPC_ROLES.size())
	root.set_meta("layout_fingerprint", fingerprint)
	root.scale = Vector3.ONE * BUILD_SCALE
	return root


static func _build_visual_groups(seed_value: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var timber: Array[Transform3D] = []
	var roofs: Array[Transform3D] = []
	var stone: Array[Transform3D] = []
	var cloth: Array[Transform3D] = []
	var glow: Array[Transform3D] = []
	var building_centers := [Vector3(-7.2, 0.0, -5.4), Vector3(7.1, 0.0, -5.2), Vector3(-7.0, 0.0, 5.3), Vector3(7.0, 0.0, 5.4)]
	# One grouped meadow slab prevents visual holes while streamed terrain
	# changes chunk ownership below the POI footprint.
	_append_box(roofs, Vector3(0, -0.14, 0), Vector3(23.5, 0.25, 23.5))
	for index in range(building_centers.size()):
		var center: Vector3 = building_centers[index]
		var width := 5.0 if index % 2 == 0 else 5.5
		var depth := 4.1 if index < 2 else 4.5
		_append_box(timber, center + Vector3(0, 1.25, 0), Vector3(width, 2.5, depth))
		_append_box(timber, center + Vector3(0, 2.72, 0), Vector3(width + 0.25, 0.24, depth + 0.25))
		_append_box(roofs, center + Vector3(0, 3.02, 0), Vector3(width + 0.95, 0.38, depth + 0.95))
		_append_box(roofs, center + Vector3(0, 3.36, 0), Vector3(width - 0.15, 0.32, depth + 0.35))
		_append_box(stone, center + Vector3(0, 0.12, 0), Vector3(width + 0.25, 0.24, depth + 0.25))
		var front_sign := center + Vector3(0, 1.45, -depth * 0.5 - 0.035)
		_append_box(cloth, front_sign, Vector3(0.9, 0.78, 0.07))
		_append_box(glow, center + Vector3(width * 0.30, 1.65, -depth * 0.5 - 0.08), Vector3(0.22, 0.30, 0.14))

	# Crossroads and a compact well make the silhouette readable from the trail.
	_append_box(stone, Vector3(0, 0.035, 0), Vector3(3.2, 0.07, 17.0))
	_append_box(stone, Vector3(0, 0.04, 0), Vector3(19.0, 0.08, 2.6))
	for point in [Vector3(-1.1, 0.34, -1.1), Vector3(1.1, 0.34, -1.1), Vector3(-1.1, 0.34, 1.1), Vector3(1.1, 0.34, 1.1)]:
		_append_box(stone, point, Vector3(0.65, 0.68, 0.65))
	for x in [-1.05, 1.05]:
		_append_box(timber, Vector3(x, 1.55, 0), Vector3(0.18, 2.4, 0.18))
	_append_box(timber, Vector3(0, 2.65, 0), Vector3(2.3, 0.18, 0.18))
	_append_box(roofs, Vector3(0, 2.88, 0), Vector3(2.8, 0.25, 1.15))

	# Seed changes accents, never walkable geometry or collision placement.
	for index in range(6):
		var side := -1.0 if index % 2 == 0 else 1.0
		var z := rng.randf_range(-7.8, 7.8)
		_append_box(timber, Vector3(side * 10.1, 0.75, z), Vector3(0.16, 1.5, 0.16))
		_append_box(glow, Vector3(side * 10.1, 1.58, z), Vector3(0.24, 0.30, 0.24))
	for index in range(4):
		var banner_x := -3.2 + index * 2.15
		var banner_z := -8.6 if posmod(index + seed_value, 2) == 0 else 8.6
		_append_box(cloth, Vector3(banner_x, 1.35, banner_z), Vector3(0.62, 1.05, 0.08))
	return [
		{"name": "Amberwood", "material": "wood", "tint": Color("#9a6842"), "transforms": timber},
		{"name": "MossRoofs", "material": "grass", "tint": Color("#638654"), "transforms": roofs},
		{"name": "TrailStone", "material": "stone", "tint": Color("#8c908a"), "transforms": stone},
		{"name": "VillageCloth", "material": "fabric", "tint": Color("#b65c5f"), "transforms": cloth},
		{"name": "LanternGlow", "material": "ore", "tint": Color("#f4c35b"), "transforms": glow},
	]


static func _add_collisions(root: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "VillageCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	_add_collision_box(body, Vector3(24.0, 0.25, 24.0), Vector3(0, -0.14, 0))
	_add_collision_box(body, Vector3(5.0, 3.0, 4.1), Vector3(-7.2, 1.5, -5.4))
	_add_collision_box(body, Vector3(5.5, 3.0, 4.1), Vector3(7.1, 1.5, -5.2))
	_add_collision_box(body, Vector3(5.0, 3.0, 4.5), Vector3(-7.0, 1.5, 5.3))
	_add_collision_box(body, Vector3(5.5, 3.0, 4.5), Vector3(7.0, 1.5, 5.4))
	_add_collision_box(body, Vector3(2.8, 0.75, 2.8), Vector3(0, 0.375, 0))
	return body


static func _add_markers(root: Node3D, seed_value: int) -> void:
	var npc_markers := Node3D.new()
	npc_markers.name = "NpcMarkers"
	root.add_child(npc_markers)
	var definitions := [
		{"name": "Trainer", "role": "trainer", "position": Vector3(-4.0, 0.15, -1.7), "rotation": 1},
		{"name": "RecipeMerchant", "role": "recipe_merchant", "position": Vector3(3.8, 0.15, -1.8), "rotation": 3},
		{"name": "Blacksmith", "role": "blacksmith", "position": Vector3(4.6, 0.15, 2.1), "rotation": 3},
		{"name": "GeneralMerchant", "role": "general_merchant", "position": Vector3(-4.2, 0.15, 2.0), "rotation": 1},
	]
	for index in range(definitions.size()):
		var marker_data: Dictionary = definitions[index]
		var marker := Marker3D.new()
		marker.name = str(marker_data.name)
		marker.position = marker_data.position
		marker.rotation.y = int(marker_data.rotation) * PI * 0.5
		marker.set_meta("role_id", str(marker_data.role))
		marker.set_meta("stable_id", "hearthglow_%s" % str(marker_data.role))
		marker.set_meta("look_seed", seed_value + index * 101)
		npc_markers.add_child(marker)

	var station_markers := Node3D.new()
	station_markers.name = "StationMarkers"
	root.add_child(station_markers)
	var anvil := Marker3D.new()
	anvil.name = "AnvilForge"
	anvil.position = Vector3(6.0, 0.15, 1.3)
	anvil.rotation.y = PI
	anvil.set_meta("station_type", "anvil_forge")
	anvil.set_meta("stable_id", "hearthglow_anvil")
	station_markers.add_child(anvil)

	var entrance := Marker3D.new()
	entrance.name = "EntranceMarker"
	entrance.position = Vector3(0, 0.15, 9.4)
	entrance.rotation.y = PI
	entrance.set_meta("marker_type", "entrance")
	root.add_child(entrance)


static func _add_discovery_area(root: Node3D, definition: Dictionary) -> void:
	var size := DEFAULT_FOOTPRINT
	var encoded: Variant = definition.get("footprint_size", null)
	if encoded is Vector2:
		size = encoded
	elif encoded is Array and encoded.size() >= 2:
		size = Vector2(float(encoded[0]), float(encoded[1]))
	var area := Area3D.new()
	area.name = "DiscoveryArea"
	area.position.y = 1.1
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	area.set_meta("location_id", str(definition.get("id", DEFAULT_POI_ID)))
	area.set_meta("name_key", str(definition.get("name_key", "settlement.first_hearth.name")))
	root.add_child(area)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(maxf(2.0, size.x - 1.0), 2.2, maxf(2.0, size.y - 1.0))
	collision.shape = shape
	area.add_child(collision)


static func _append_box(transforms: Array[Transform3D], position: Vector3, size: Vector3, rotation_y: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, rotation_y).scaled(size)
	transforms.append(Transform3D(basis, position))


static func _add_multimesh(root: Node3D, node_name: String, material_kind: String, tint: Color, transforms: Array[Transform3D]) -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	cube.material = VoxelMaterials.create_material(material_kind, tint, 8)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = cube
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	# Jedna mapa cienia na duza grupe jest tania, a bez niej cale budynki
	# wygladaja jak przyklejone do ziemi. Drobna tkanina i swiatla jej nie rzucaja.
	instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if node_name in ["Amberwood", "MossRoofs", "TrailStone"]
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	root.add_child(instance)


static func _add_collision_box(body: StaticBody3D, size: Vector3, position: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = position
	body.add_child(collision)


static func _layout_fingerprint(groups: Array[Dictionary], seed_value: int) -> String:
	var parts := PackedStringArray(["v%d" % LAYOUT_VERSION, "s%d" % seed_value])
	for group in groups:
		parts.append(str(group.get("name", "")))
		var transforms: Array[Transform3D] = group.get("transforms", [])
		for transform in transforms:
			parts.append("%d,%d,%d,%d,%d,%d" % [
				roundi(transform.origin.x * 100.0),
				roundi(transform.origin.y * 100.0),
				roundi(transform.origin.z * 100.0),
				roundi(transform.basis.x.length() * 100.0),
				roundi(transform.basis.y.length() * 100.0),
				roundi(transform.basis.z.length() * 100.0),
			])
	return "|".join(parts).sha256_text()
