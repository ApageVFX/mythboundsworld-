class_name MythboundsProceduralDungeonBuilder
extends RefCounted

## Krok 3+4 proceduralnych lochow: graf -> komorki -> tani runtime 3D.
## Zapomniany Gaj pozostaje recznie zbudowanym lochem tutorialowym.

const Layout := preload("res://scripts/world/dungeon_layout.gd")
const Cells := preload("res://scripts/world/dungeon_cells.gd")
const Landmarks := preload("res://scripts/world/dungeon_landmarks.gd")
const Themes := preload("res://scripts/world/dungeon_themes.gd")
const Props := preload("res://scripts/world/dungeon_props.gd")
const VoxelMaterials := preload("res://scripts/materials/voxel_material_library.gd")

const CELL := 1.0
const FLOOR_THICKNESS := 0.5
const CEILING_THICKNESS := 0.5
const WALL_THICKNESS := 0.5
## Wysokosc wnetrza od podlogi do sufitu. Sciany i kolumny rosna razem z nia,
## bo uzywaja tej samej stalej.
##
## Pochodnie NIE sa do niej przywiazane - wisza na stalej wysokosci
## floor_y + 2.35, czyli na wysokosci glowy. Dzieki temu podniesienie sufitu
## nie unosi zrodel swiatla pod sklepienie. Przy zasiegu 8.5 m swiatlo nadal
## siega gory, ale juz slabo - i o to chodzi: wysokie sale maja ginac w mroku.
const ROOM_HEIGHT := 9.0
const SIDE_DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
]
const MAX_REAL_LIGHTS := 8
const MIN_REAL_LIGHTS := 6


static func build(parent: Node3D, layout_seed: int, tier: int,
		options: Dictionary = {}) -> Node3D:
	var layout := Layout.generate(layout_seed, tier, int(options.get("budget_override", 0)))
	var cell_data := Cells.from_layout(layout)
	var cells: Dictionary = cell_data.get("cells", {})
	# Komnaty-landmarki wycinaja ksztalt wnetrza ZANIM policzymy podloge, sufit
	# i sciany. Sama topologia nasyca sie szybko - bez tego trzydziesci lochow
	# czyta sie jak trzy.
	var landmarks := Landmarks.apply(layout, cells)
	# Motyw zmienia wylacznie kolory i rodzine tekstury, wiec dziala na gotowej
	# geometrii. Wedlug kontraktu to najmocniejsza os roznorodnosci.
	var theme := Themes.pick(layout_seed, str(options.get("biome_id", "")))
	var floor_y := float(options.get("floor_y", 0.0))
	var root := Node3D.new()
	root.name = str(options.get("node_name", "ProceduralDungeon_%d" % layout_seed))
	root.set_meta("dungeon_id", str(options.get("dungeon_id", "procedural_%d" % layout_seed)))
	root.set_meta("layout_seed", layout_seed)
	root.set_meta("tier", int(layout.get("tier", tier)))
	root.set_meta("layout_version", 1)
	root.set_meta("segment_count", (layout.get("segments", []) as Array).size())
	root.set_meta("cell_count", cells.size())
	root.set_meta("doorway_count", (cell_data.get("doorways", []) as Array).size())
	root.set_meta("theme_id", str(theme.get("id", "")))
	root.set_meta("theme_name", str(theme.get("name", "")))
	root.set_meta("landmark_count", landmarks.size())
	root.set_meta("landmark_kinds", landmarks.map(func(entry): return entry["kind"]))
	root.set_meta("layout", layout.duplicate(true))
	if parent != null:
		parent.add_child(root)

	var floor_transforms := _cell_transforms(cells, floor_y - FLOOR_THICKNESS * 0.5)
	var ceiling_transforms := _cell_transforms(cells, floor_y + ROOM_HEIGHT + CEILING_THICKNESS * 0.5)
	var wall_transforms := _wall_transforms(cells, floor_y)
	var torch_transforms := _torch_transforms(layout, cells, floor_y)
	_add_multimesh(root, "FloorTiles", Vector3(CELL, FLOOR_THICKNESS, CELL),
		_theme_material(theme, "floor"), floor_transforms)
	_add_multimesh(root, "CeilingTiles", Vector3(CELL, CEILING_THICKNESS, CELL),
		_theme_material(theme, "ceiling"), ceiling_transforms)
	_add_multimesh(root, "WallTiles", Vector3(WALL_THICKNESS, ROOM_HEIGHT, WALL_THICKNESS),
		_theme_material(theme, "wall"), wall_transforms)
	_add_multimesh(root, "TorchEmbers", Vector3(0.24, 0.42, 0.24),
		_theme_material(theme, "ember"), torch_transforms)

	# Wykonczenie: skrzynie, kosci i gruz. Bez kolizji i bez usuwania komorek,
	# wiec nie rusza ani budzetu fizyki, ani przejezdnosci.
	var props := Props.place(layout, cells, str(theme.get("id", "")), floor_y)
	var prop_colors := Props.colors(str(theme.get("id", "")))
	_add_multimesh(root, "PropChests", Props.CHEST_SIZE,
		VoxelMaterials.create_material("wood", Color(str(prop_colors["chest"])), 8),
		props["chests"])
	_add_multimesh(root, "PropBones", Props.BONE_SIZE,
		VoxelMaterials.create_material("fabric", Color(str(prop_colors["bone"])), 8),
		props["bones"])
	_add_multimesh(root, "PropDebris", Props.DEBRIS_SIZE,
		VoxelMaterials.create_material("stone", Color(str(prop_colors["debris"])), 8),
		props["debris"])

	var collision_body := _add_collisions(root, layout, cell_data, cells, floor_y)
	var markers := _add_markers(root, layout, floor_y)
	_add_discovery_area(root, markers.get("entrance", Vector3.ZERO))
	var light_count := _add_light_pool(root, torch_transforms)

	root.set_meta("floor_instance_count", floor_transforms.size())
	root.set_meta("ceiling_instance_count", ceiling_transforms.size())
	root.set_meta("wall_instance_count", wall_transforms.size())
	root.set_meta("torch_instance_count", torch_transforms.size())
	root.set_meta("chest_count", (props["chests"] as Array).size())
	root.set_meta("prop_instance_count", (props["bones"] as Array).size() + (props["debris"] as Array).size())
	root.set_meta("chest_positions", props["chest_positions"])
	root.set_meta("draw_group_count", 7)
	root.set_meta("collision_shape_count", collision_body.get_child_count())
	root.set_meta("real_light_count", light_count)
	root.set_meta("spawn_marker_count", int(markers.get("spawn_count", 0)))
	root.set_meta("layout_fingerprint", _fingerprint(layout, torch_transforms))
	return root


## Material powierzchni wprost z motywu. Rodzina wskazuje teksture, kolor ja
## przebarwia - dlatego jeden motyw wystarczy, zeby loch czytal sie inaczej.
static func _theme_material(theme: Dictionary, key: String) -> StandardMaterial3D:
	var surface: Dictionary = Themes.surface(theme, key)
	return VoxelMaterials.create_material(
		str(surface.get("family", "stone")), Color(str(surface.get("color", "#817d76"))), 8)


static func clear(parent: Node3D, dungeon_id: String) -> void:
	for child in parent.get_children():
		if child is Node3D and str(child.get_meta("dungeon_id", "")) == dungeon_id:
			child.queue_free()


static func _cell_transforms(cells: Dictionary, y: float) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	for cell in _sorted_cells(cells):
		transforms.append(Transform3D(Basis.IDENTITY,
			Vector3(float(cell.x) * CELL, y, float(cell.y) * CELL)))
	return transforms


static func _wall_transforms(cells: Dictionary, floor_y: float) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	var y := floor_y + ROOM_HEIGHT * 0.5
	for cell in _sorted_cells(cells):
		for dir in SIDE_DIRS:
			if cells.has(cell + dir):
				continue
			transforms.append(Transform3D(Basis.IDENTITY, Vector3(
				(float(cell.x) + float(dir.x) * 0.5) * CELL, y,
				(float(cell.y) + float(dir.y) * 0.5) * CELL)))
	return transforms


static func _torch_transforms(layout: Dictionary, cells: Dictionary,
		floor_y: float) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	var seed := int(layout.get("seed", 1))
	for segment_variant in layout.get("segments", []):
		var segment: Dictionary = segment_variant
		if str(segment.get("kind", "")) == Layout.KIND_ENTRANCE:
			continue
		var rect: Rect2i = segment.get("rect", Rect2i())
		var centre := rect.position + rect.size / 2
		var candidates := [
			Vector2i(rect.position.x, centre.y),
			Vector2i(rect.end.x - 1, centre.y),
			Vector2i(centre.x, rect.position.y),
			Vector2i(centre.x, rect.end.y - 1),
		]
		var chosen: Vector2i = candidates[posmod(seed + int(segment.get("id", 0)) * 17, candidates.size())]
		if cells.has(chosen):
			transforms.append(Transform3D(Basis.IDENTITY,
				Vector3(float(chosen.x), floor_y + 2.35, float(chosen.y))))
	return transforms


static func _add_collisions(root: Node3D, layout: Dictionary, cell_data: Dictionary,
		cells: Dictionary, floor_y: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "DungeonCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	# Jedna plyta podlogi i sufitu na segment; osobne male plyty tylko dla drzwi.
	for segment_variant in layout.get("segments", []):
		var rect: Rect2i = segment_variant.get("rect", Rect2i())
		_add_rect_collision_pair(body, rect, floor_y)
	for doorway_variant in cell_data.get("doorways", []):
		var doorway_cells: Array = doorway_variant.get("cells", [])
		if doorway_cells.is_empty():
			continue
		_add_rect_collision_pair(body, _bounds_for_cells(doorway_cells), floor_y)
	for run in _wall_collision_runs(cells, floor_y):
		_add_box(body, run["size"], run["position"])
	return body


static func _add_rect_collision_pair(body: StaticBody3D, rect: Rect2i,
		floor_y: float) -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	var size := Vector3(float(rect.size.x), FLOOR_THICKNESS, float(rect.size.y))
	var centre := Vector3(
		float(rect.position.x) + (float(rect.size.x) - 1.0) * 0.5,
		floor_y - FLOOR_THICKNESS * 0.5,
		float(rect.position.y) + (float(rect.size.y) - 1.0) * 0.5)
	_add_box(body, size, centre)
	centre.y = floor_y + ROOM_HEIGHT + CEILING_THICKNESS * 0.5
	size.y = CEILING_THICKNESS
	_add_box(body, size, centre)


static func _wall_collision_runs(cells: Dictionary, floor_y: float) -> Array[Dictionary]:
	var horizontal := {}
	var vertical := {}
	for cell in _sorted_cells(cells):
		for dir in SIDE_DIRS:
			if cells.has(cell + dir):
				continue
			if dir.y != 0:
				var z_key := float(cell.y) + float(dir.y) * 0.5
				if not horizontal.has(z_key):
					horizontal[z_key] = []
				(horizontal[z_key] as Array).append(cell.x)
			else:
				var x_key := float(cell.x) + float(dir.x) * 0.5
				if not vertical.has(x_key):
					vertical[x_key] = []
				(vertical[x_key] as Array).append(cell.y)
	var runs: Array[Dictionary] = []
	for fixed in horizontal.keys():
		_append_runs(runs, horizontal[fixed], float(fixed), true, floor_y)
	for fixed in vertical.keys():
		_append_runs(runs, vertical[fixed], float(fixed), false, floor_y)
	return runs


static func _append_runs(out: Array[Dictionary], coordinates: Array, fixed: float,
		horizontal: bool, floor_y: float) -> void:
	if coordinates.is_empty():
		return
	coordinates.sort()
	var start := int(coordinates[0])
	var previous := start
	for index in range(1, coordinates.size() + 1):
		var current := int(coordinates[index]) if index < coordinates.size() else previous + 2
		if current == previous + 1:
			previous = current
			continue
		var length := previous - start + 1
		var midpoint := (float(start) + float(previous)) * 0.5
		var position := Vector3(midpoint, floor_y + ROOM_HEIGHT * 0.5, fixed) \
			if horizontal else Vector3(fixed, floor_y + ROOM_HEIGHT * 0.5, midpoint)
		var size := Vector3(float(length), ROOM_HEIGHT, WALL_THICKNESS) \
			if horizontal else Vector3(WALL_THICKNESS, ROOM_HEIGHT, float(length))
		out.append({"size": size, "position": position})
		start = current
		previous = current


static func _add_markers(root: Node3D, layout: Dictionary, floor_y: float) -> Dictionary:
	var entrance_position := Vector3.ZERO
	var spawn_root := Node3D.new()
	spawn_root.name = "SpawnMarkers"
	root.add_child(spawn_root)
	var spawn_count := 0
	for segment_variant in layout.get("segments", []):
		var segment: Dictionary = segment_variant
		var rect: Rect2i = segment.get("rect", Rect2i())
		var centre := Vector3(float(rect.position.x) + (float(rect.size.x) - 1.0) * 0.5,
			floor_y + 0.15, float(rect.position.y) + (float(rect.size.y) - 1.0) * 0.5)
		var kind := str(segment.get("kind", ""))
		if kind == Layout.KIND_ENTRANCE:
			var entrance := Marker3D.new()
			entrance.name = "EntranceMarker"
			entrance.position = centre
			entrance.set_meta("marker_type", "entrance")
			root.add_child(entrance)
			entrance_position = centre
		elif kind == Layout.KIND_BOSS:
			var boss := Marker3D.new()
			boss.name = "BossSpawn"
			boss.position = centre
			boss.set_meta("marker_type", "boss_spawn")
			boss.set_meta("spawn_id", "segment_%02d_boss" % int(segment.get("id", 0)))
			root.add_child(boss)
		else:
			var spawn := Marker3D.new()
			spawn.name = "Spawn_%02d" % int(segment.get("id", 0))
			spawn.position = centre
			spawn.set_meta("spawn_id", "segment_%02d_pack_0" % int(segment.get("id", 0)))
			spawn.set_meta("segment_kind", kind)
			spawn_root.add_child(spawn)
			spawn_count += 1
	return {"entrance": entrance_position, "spawn_count": spawn_count}


static func _add_discovery_area(root: Node3D, entrance_position: Vector3) -> void:
	var area := Area3D.new()
	area.name = "DiscoveryArea"
	area.position = entrance_position + Vector3.UP
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	area.set_meta("location_id", str(root.get_meta("dungeon_id", "")))
	root.add_child(area)
	var shape := BoxShape3D.new()
	shape.size = Vector3(6.0, 3.0, 6.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	area.add_child(collision)


static func _add_light_pool(root: Node3D, torches: Array[Transform3D]) -> int:
	if torches.is_empty():
		return 0
	var pool := Node3D.new()
	pool.name = "TorchLightPool"
	root.add_child(pool)
	var count := mini(MAX_REAL_LIGHTS, maxi(MIN_REAL_LIGHTS, torches.size()))
	count = mini(count, torches.size())
	for index in range(count):
		var light := OmniLight3D.new()
		light.name = "TorchLight_%02d" % index
		light.position = torches[index * torches.size() / count].origin
		light.light_color = Color("#ffb15c")
		light.light_energy = 1.25
		light.omni_range = 8.5
		light.shadow_enabled = index < 2
		pool.add_child(light)
	return count


static func _add_multimesh(root: Node3D, node_name: String, cube_size: Vector3,
		material: Material, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.size = cube_size
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multi
	instance.material_override = material
	root.add_child(instance)


static func _add_box(body: StaticBody3D, size: Vector3, position: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = position
	body.add_child(collision)


static func _bounds_for_cells(values: Array) -> Rect2i:
	var low := Vector2i(1 << 30, 1 << 30)
	var high := Vector2i(-(1 << 30), -(1 << 30))
	for value in values:
		var cell: Vector2i = value
		low.x = mini(low.x, cell.x)
		low.y = mini(low.y, cell.y)
		high.x = maxi(high.x, cell.x)
		high.y = maxi(high.y, cell.y)
	return Rect2i(low, high - low + Vector2i.ONE)


static func _sorted_cells(cells: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for key in cells.keys():
		result.append(key as Vector2i)
	result.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	return result


static func _fingerprint(layout: Dictionary, torches: Array[Transform3D]) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	var fields := PackedStringArray([
		str(layout.get("seed", 0)), str(layout.get("tier", 0)),
		str(layout.get("budget", 0)), str(layout.get("spine_length", 0)),
	])
	for segment_variant in layout.get("segments", []):
		var segment: Dictionary = segment_variant
		fields.append("%s:%s:%s" % [segment.get("id", 0), segment.get("kind", ""), segment.get("rect", Rect2i())])
	for torch in torches:
		fields.append(str(torch.origin))
	context.update("|".join(fields).to_utf8_buffer())
	return context.finish().hex_encode()
