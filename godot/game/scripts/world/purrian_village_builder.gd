class_name PurrianVillageBuilder
extends RefCounted

## Deterministic first Purrian village shell. Architecture is grouped by
## material into a handful of MultiMeshes; collisions describe whole buildings
## instead of individual voxels.

const VoxelMaterials := preload("res://scripts/materials/voxel_material_library.gd")

const LAYOUT_VERSION := 2
const DEFAULT_POI_ID := "first_hearth"
const DEFAULT_NAME := "Hearthglow Hamlet"
const NPC_ROLES := ["trainer", "recipe_merchant", "blacksmith", "general_merchant"]

const BUILD_SCALE := 2.0

## Skala domow. 4x liniowo (40 x 20 x 33 m) okazalo sie za duze - to byly
## katedry, nie domy. 2x daje 20 m x 10 m x 16 m, czyli CZTEROKROTNA
## powierzchnie wzgledem ukladu v1 przy sensownej wysokosci (10 m to
## okolo 5.5 wzrostu postaci).
const HOUSE_SCALE := 2.0

## Uklad wioski jest opisany DZIALKAMI, a nie recznie wpisanymi pudelkami.
## Dzieki temu da sie dolozyc budynek klasowy albo stragan bez ruszania
## geometrii - wystarczy dopisac wiersz.
##
##   kind: "house" | "stall" | "class" | "well"
##   pos:  srodek dzialki w jednostkach lokalnych
##   size: szerokosc x glebokosc bryly (przed HOUSE_SCALE)
##   face: kierunek wejscia (-Z = na plac)
const PLOTS := [
	# --- mieszkalne, cztery rogi placu ---
	{"id": "dom_pn_zach", "kind": "house", "pos": Vector2(-19, -18), "size": Vector2(5.0, 4.1), "face": Vector2(0, 1)},
	{"id": "dom_pn_wsch", "kind": "house", "pos": Vector2(19, -18), "size": Vector2(5.5, 4.1), "face": Vector2(0, 1)},
	{"id": "dom_pd_zach", "kind": "house", "pos": Vector2(-19, 18), "size": Vector2(5.0, 4.5), "face": Vector2(0, -1)},
	{"id": "dom_pd_wsch", "kind": "house", "pos": Vector2(19, 18), "size": Vector2(5.5, 4.5), "face": Vector2(0, -1)},
	# --- budynki klasowe, pierzeja polnocna ---
	{"id": "gildia_wojownika", "kind": "class", "class_id": "wojownik", "pos": Vector2(-15, -33), "size": Vector2(4.6, 4.0), "face": Vector2(0, 1)},
	{"id": "gildia_lowcy", "kind": "class", "class_id": "lowca", "pos": Vector2(0, -36), "size": Vector2(5.0, 4.2), "face": Vector2(0, 1)},
	{"id": "gildia_maga", "kind": "class", "class_id": "mag", "pos": Vector2(15, -33), "size": Vector2(4.6, 4.0), "face": Vector2(0, 1)},
	# --- bazar: piec straganow w rzedzie, pierzeja poludniowa ---
	{"id": "stragan_1", "kind": "stall", "pos": Vector2(-16, 33), "size": Vector2(2.6, 2.2), "face": Vector2(0, -1)},
	{"id": "stragan_2", "kind": "stall", "pos": Vector2(-8, 33), "size": Vector2(2.6, 2.2), "face": Vector2(0, -1)},
	{"id": "stragan_3", "kind": "stall", "pos": Vector2(0, 33), "size": Vector2(2.6, 2.2), "face": Vector2(0, -1)},
	{"id": "stragan_4", "kind": "stall", "pos": Vector2(8, 33), "size": Vector2(2.6, 2.2), "face": Vector2(0, -1)},
	{"id": "stragan_5", "kind": "stall", "pos": Vector2(16, 33), "size": Vector2(2.6, 2.2), "face": Vector2(0, -1)},
]

## Obrys calej osady w jednostkach lokalnych - z tego wynika prostokat, ktory
## teren ma wyrownac pod budowe.
const LAYOUT_EXTENT := Vector2(56.0, 50.0)
const DEFAULT_FOOTPRINT := Vector2(LAYOUT_EXTENT.x * BUILD_SCALE, LAYOUT_EXTENT.y * BUILD_SCALE)


## Prostokat, ktory teren ma wyrownac pod ta osade (w metrach swiata).
static func get_flatten_rect(centre: Vector2 = Vector2.ZERO) -> Rect2:
	var size := DEFAULT_FOOTPRINT + Vector2(12.0, 12.0)
	return Rect2(centre - size * 0.5, size)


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

	# Plac: jedna plyta pod calym ukladem. Zapobiega dziurom, gdy strumieniowany
	# teren zmienia wlasciciela chunku pod osada.
	_append_box(stone, Vector3(0, -0.14, 0),
		Vector3(LAYOUT_EXTENT.x, 0.25, LAYOUT_EXTENT.y))
	# Krzyzujace sie drogi wyznaczaja plac targowy i pierzeje.
	_append_box(stone, Vector3(0, 0.04, 0), Vector3(9.0, 0.08, LAYOUT_EXTENT.y - 8.0))
	_append_box(stone, Vector3(0, 0.05, 0), Vector3(LAYOUT_EXTENT.x - 8.0, 0.08, 9.0))

	for plot_variant in PLOTS:
		var plot: Dictionary = plot_variant
		var kind := str(plot.get("kind", "house"))
		var pos: Vector2 = plot.get("pos", Vector2.ZERO)
		var base: Vector2 = plot.get("size", Vector2(5.0, 4.0))
		var face: Vector2 = plot.get("face", Vector2(0, -1))
		var centre := Vector3(pos.x, 0.0, pos.y)
		match kind:
			"stall":
				_build_stall(timber, roofs, cloth, glow, centre, base, face, rng)
			"class":
				_build_class_hall(timber, roofs, stone, cloth, glow, centre, base, face,
					str(plot.get("class_id", "")))
			_:
				_build_house(timber, roofs, stone, cloth, glow, centre, base, face)

	# Studnia na srodku placu - punkt orientacyjny widoczny z kazdej pierzei.
	for point in [Vector3(-2.2, 0.7, -2.2), Vector3(2.2, 0.7, -2.2),
			Vector3(-2.2, 0.7, 2.2), Vector3(2.2, 0.7, 2.2)]:
		_append_box(stone, point, Vector3(1.3, 1.4, 1.3))
	for x in [-2.1, 2.1]:
		_append_box(timber, Vector3(x, 3.1, 0), Vector3(0.36, 4.8, 0.36))
	_append_box(timber, Vector3(0, 5.3, 0), Vector3(4.6, 0.36, 0.36))
	_append_box(roofs, Vector3(0, 5.8, 0), Vector3(5.6, 0.5, 2.3))

	# Latarnie wzdluz drog. Ziarno zmienia akcenty, nigdy geometrie chodzenia.
	for index in range(10):
		var side := -1.0 if index % 2 == 0 else 1.0
		var along := rng.randf_range(-LAYOUT_EXTENT.y * 0.42, LAYOUT_EXTENT.y * 0.42)
		_append_box(timber, Vector3(side * 6.0, 1.5, along), Vector3(0.32, 3.0, 0.32))
		_append_box(glow, Vector3(side * 6.0, 3.2, along), Vector3(0.48, 0.6, 0.48))
	return [
		{"name": "Amberwood", "material": "wood", "tint": Color("#9a6842"), "transforms": timber},
		{"name": "MossRoofs", "material": "grass", "tint": Color("#638654"), "transforms": roofs},
		{"name": "TrailStone", "material": "stone", "tint": Color("#8c908a"), "transforms": stone},
		{"name": "VillageCloth", "material": "fabric", "tint": Color("#b65c5f"), "transforms": cloth},
		{"name": "LanternGlow", "material": "ore", "tint": Color("#f4c35b"), "transforms": glow},
	]


## Dom mieszkalny. Wymiary bryly mnozy HOUSE_SCALE, wiec zmiana wielkosci
## domow to jedna stala, a nie przepisywanie ukladu.
static func _build_house(timber: Array[Transform3D], roofs: Array[Transform3D],
		stone: Array[Transform3D], cloth: Array[Transform3D], glow: Array[Transform3D],
		centre: Vector3, base: Vector2, face: Vector2) -> void:
	var width := base.x * HOUSE_SCALE
	var depth := base.y * HOUSE_SCALE
	var height := 2.5 * HOUSE_SCALE
	_append_box(stone, centre + Vector3(0, 0.24, 0), Vector3(width + 1.0, 0.5, depth + 1.0))
	_append_box(timber, centre + Vector3(0, height * 0.5 + 0.5, 0), Vector3(width, height, depth))
	_append_box(timber, centre + Vector3(0, height + 0.62, 0),
		Vector3(width + 1.0, 0.5, depth + 1.0))
	_append_box(roofs, centre + Vector3(0, height + 1.5, 0),
		Vector3(width + 3.8, 1.5, depth + 3.8))
	_append_box(roofs, centre + Vector3(0, height + 2.8, 0),
		Vector3(width - 0.6, 1.3, depth + 1.4))
	# Drzwi i szyld od strony placu - stad `face`.
	var front := centre + Vector3(face.x * (width * 0.5 + 0.2), 0.0,
		face.y * (depth * 0.5 + 0.2))
	_append_box(cloth, front + Vector3(0, height * 0.55, 0), Vector3(3.6, 3.1, 0.3))
	_append_box(glow, front + Vector3(width * 0.22, height * 0.66, 0),
		Vector3(0.9, 1.2, 0.56))


## Stragan bazarowy: lada, cztery slupki i plocienny daszek.
static func _build_stall(timber: Array[Transform3D], roofs: Array[Transform3D],
		cloth: Array[Transform3D], glow: Array[Transform3D],
		centre: Vector3, base: Vector2, face: Vector2,
		rng: RandomNumberGenerator) -> void:
	var w := base.x * HOUSE_SCALE * 0.55
	var d := base.y * HOUSE_SCALE * 0.55
	_append_box(timber, centre + Vector3(0, 1.6, 0), Vector3(w, 1.4, d * 0.5))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_append_box(timber,
				centre + Vector3(sx * w * 0.46, 2.6, sz * d * 0.46),
				Vector3(0.3, 5.2, 0.3))
	# Daszek celowo pochylony ku placu, zeby bazar czytal sie jako pierzeja.
	_append_box(cloth, centre + Vector3(0, 5.4, -face.y * 0.4),
		Vector3(w + 1.2, 0.3, d + 1.2))
	_append_box(cloth, centre + Vector3(0, 4.9, face.y * (d * 0.55)),
		Vector3(w + 1.2, 1.1, 0.25))
	if rng.randf() > 0.45:
		_append_box(glow, centre + Vector3(w * 0.3, 3.4, 0), Vector3(0.5, 0.6, 0.5))


## Budynek klasowy - wyzszy od mieszkalnego, z wieza i barwnym sztandarem,
## zeby gracz z daleka wiedzial, gdzie szukac trenera swojej klasy.
static func _build_class_hall(timber: Array[Transform3D], roofs: Array[Transform3D],
		stone: Array[Transform3D], cloth: Array[Transform3D], glow: Array[Transform3D],
		centre: Vector3, base: Vector2, face: Vector2, class_id: String) -> void:
	var width := base.x * HOUSE_SCALE
	var depth := base.y * HOUSE_SCALE
	var height := 3.4 * HOUSE_SCALE
	_append_box(stone, centre + Vector3(0, 0.4, 0), Vector3(width + 2.0, 0.8, depth + 2.0))
	_append_box(stone, centre + Vector3(0, height * 0.28, 0),
		Vector3(width, height * 0.55, depth))
	_append_box(timber, centre + Vector3(0, height * 0.78, 0),
		Vector3(width - 0.8, height * 0.5, depth - 0.8))
	_append_box(roofs, centre + Vector3(0, height + 1.2, 0),
		Vector3(width + 4.2, 1.8, depth + 4.2))
	# Wieza sygnalizacyjna po stronie wejscia.
	var tower := centre + Vector3(-face.y * (width * 0.34), 0.0, face.x * (depth * 0.34))
	_append_box(stone, tower + Vector3(0, height * 0.9, 0),
		Vector3(width * 0.28, height * 1.8, depth * 0.28))
	_append_box(roofs, tower + Vector3(0, height * 1.85, 0),
		Vector3(width * 0.4, 1.6, depth * 0.4))
	_append_box(glow, tower + Vector3(0, height * 1.6, 0),
		Vector3(width * 0.16, 1.2, depth * 0.16))
	# Sztandar klasy przy wejsciu.
	var front := centre + Vector3(face.x * (width * 0.5 + 0.6), 0.0,
		face.y * (depth * 0.5 + 0.6))
	_append_box(cloth, front + Vector3(0, height * 0.6, 0), Vector3(2.6, 5.4, 0.3))
	if not class_id.is_empty():
		_append_box(glow, front + Vector3(0, height * 0.92, 0), Vector3(1.1, 1.1, 0.4))


static func _add_collisions(root: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "VillageCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	# Plyta placu.
	_add_collision_box(body, Vector3(LAYOUT_EXTENT.x, 0.25, LAYOUT_EXTENT.y),
		Vector3(0, -0.14, 0))
	# Kolizje wynikaja z TEJ SAMEJ tablicy dzialek co geometria - dzieki temu
	# nie da sie dolozyc budynku i zapomniec o kolizji.
	for plot_variant in PLOTS:
		var plot: Dictionary = plot_variant
		var kind := str(plot.get("kind", "house"))
		var pos: Vector2 = plot.get("pos", Vector2.ZERO)
		var base: Vector2 = plot.get("size", Vector2(5.0, 4.0))
		var w := base.x * HOUSE_SCALE
		var d := base.y * HOUSE_SCALE
		match kind:
			"stall":
				# Sam blat - pod daszkiem gracz ma przechodzic.
				_add_collision_box(body,
					Vector3(w * 0.55, 1.4, d * 0.28),
					Vector3(pos.x, 1.6, pos.y))
			"class":
				_add_collision_box(body, Vector3(w, 3.4 * HOUSE_SCALE, d),
					Vector3(pos.x, 3.4 * HOUSE_SCALE * 0.5, pos.y))
			_:
				_add_collision_box(body, Vector3(w, 2.5 * HOUSE_SCALE + 0.5, d),
					Vector3(pos.x, (2.5 * HOUSE_SCALE + 0.5) * 0.5, pos.y))
	# Studnia.
	_add_collision_box(body, Vector3(5.6, 1.5, 5.6), Vector3(0, 0.75, 0))
	return body


static func _add_markers(root: Node3D, seed_value: int) -> void:
	var npc_markers := Node3D.new()
	npc_markers.name = "NpcMarkers"
	root.add_child(npc_markers)
	# NPC stoja PRZED odpowiednimi budynkami, a nie w losowych punktach placu.
	# Trener przy gildii lowcy, kowal przy gildii wojownika, kupcy na bazarze.
	var definitions := [
		{"name": "Trainer", "role": "trainer", "position": Vector3(0.0, 0.15, -28.0), "rotation": 0},
		# Kowal pracuje przy fizycznym kowadle. Dzieki temu rozmowa i przycisk
		# "Use forge" otwieraja ten sam obiekt, bez zdalnego craftingu.
		{"name": "Blacksmith", "role": "blacksmith", "position": Vector3(5.5, 0.15, 1.3), "rotation": 90},
		{"name": "RecipeMerchant", "role": "recipe_merchant", "position": Vector3(-8.0, 0.15, 28.0), "rotation": 2},
		{"name": "GeneralMerchant", "role": "general_merchant", "position": Vector3(8.0, 0.15, 28.0), "rotation": 2},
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
