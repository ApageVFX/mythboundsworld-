extends RefCounted

## Zapomniany Gaj - ZAMKNIETY, PODZIEMNY loch.
##
## Poprzednia wersja byla odkryta ruina na powierzchni: posadzka, kilka glazow
## i mech. Nie mialo to ani scian, ani sufitu - gracz stal na placu pod niebem.
##
## Teraz to prawdziwy loch:
##   * podloga, SCIANY na kazdej krawedzi z pustka i SUFIT nad kazda komorka,
##   * cala bryla siedzi PONIZEJ terenu (DEPTH), a na powierzchnie wychodzi
##     tylko tunel wejsciowy,
##   * uklad jest dwa razy wiekszy niz poprzedni.
##
## ZASADA SWIATA: pod ziemie i w gore moga wchodzic WYLACZNIE lochy. Wioski
## i inne budowle szukaja plaskiego terenu przez SteppedTerrain.find_flat_site()
## i stoja na powierzchni. Tylko ten builder kopie ponizej zera.

const VoxelMaterialLibrary := preload("res://scripts/materials/voxel_material_library.gd")

const DUNGEON_ID := "zapomniany_gaj"
const DUNGEON_NAME := "Zapomniany Gaj"
const LAYOUT_VERSION := 2
const DEFAULT_SEED := 200731

## Rozmiar komorki ukladu w metrach.
const CELL := 1.0
## Wysokosc wnetrza od posadzki do sufitu.
## Ta sama wysokosc co w lochach proceduralnych - tutorial nie moze byc
## ciasniejszy od tego, co gracz zobaczy pozniej.
const ROOM_HEIGHT := 9.0
const WALL_THICKNESS := 1.0
const CEILING_THICKNESS := 1.0
## Ile litej skaly zostaje MIEDZY sufitem lochu a powierzchnia terenu.
##
## To jedyny margines, ktory trzyma loch pod ziemia. Teren nie jest bryla,
## tylko powierzchnia z kolizja: gdy sufit wyjdzie ponad nia, powierzchnia
## przechodzi przez wnetrze sali i gracz ma w srodku niewidzialna sciane.
## Dokladnie to sie stalo przy podniesieniu ROOM_HEIGHT z 5 na 9 m - caly
## trzymetrowy zapas zostal zjedzony i loch "wypelnil sie terenem".
const ROCK_ABOVE_CEILING := 3.0
## Jak gleboko pod powierzchnia lezy posadzka lochu.
##
## LICZONA, nie wpisana. Wpisana liczba byla cicha pulapka: wystarczylo podniesc
## sufit i loch przestawal byc pod ziemia, a nic w kodzie o tym nie mowilo.
## Teraz glebokosc podaza za wysokoscia sal sama.
const DEPTH := ROOM_HEIGHT + CEILING_THICKNESS + ROCK_ABOVE_CEILING

## Uklad jest 2x wiekszy niz w wersji 1.
## v1: arena 13 x 13, korytarz 5 szeroki na 15 dlugi.
## v2: arena 26 x 26, korytarz 10 szeroki na 30 dlugi.
const ARENA_HALF := 13
const ARENA_BACK := -25
const CORRIDOR_HALF := 5
const CORRIDOR_END := 30
const PORTAL_HALF := 3

## Cztery sasiedztwa komorki. Typowana stala, bo literal w petli daje Variant
## i `cell + dir` traci typ - na tym wykladal sie parser przy budowie paczki.
## Przy okazji tablica nie alokuje sie ponownie dla kazdej komorki podlogi.
const SIDE_DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
]


static func build(parent: Node3D, seed_value: int = DEFAULT_SEED) -> Node3D:
	var root := Node3D.new()
	root.name = "ZapomnianyGajDungeon"
	root.set_meta("dungeon_id", DUNGEON_ID)
	root.set_meta("dungeon_name", DUNGEON_NAME)
	root.set_meta("layout_version", LAYOUT_VERSION)
	root.set_meta("seed", seed_value)
	root.set_meta("is_underground", true)
	parent.add_child(root)

	var cells := _layout_cells()
	var floor_transforms := _floor_transforms(cells)
	var ceiling_transforms := _ceiling_transforms(cells)
	var wall_transforms := _wall_transforms(cells)
	var ramp_transforms := _entrance_ramp_transforms()
	var stone_transforms := _prop_transforms(seed_value, cells)
	var moss_transforms := _moss_transforms(seed_value, cells)

	_add_multimesh(root, "FloorTiles", Vector3(CELL, 0.5, CELL),
		VoxelMaterialLibrary.create_material("stone", Color("#b7aa94"), 8),
		floor_transforms)
	# Sufit to osobna grupa - bez niego loch jest tylko dziura w ziemi.
	_add_multimesh(root, "CeilingSlabs", Vector3(CELL, CEILING_THICKNESS, CELL),
		VoxelMaterialLibrary.create_material("stone", Color("#6f6a61"), 8),
		ceiling_transforms)
	_add_multimesh(root, "Walls", Vector3(1.0, 1.0, 1.0),
		VoxelMaterialLibrary.create_material("stone", Color("#8a847a"), 8),
		wall_transforms)
	_add_multimesh(root, "EntranceRamp", Vector3(1.0, 1.0, 1.0),
		VoxelMaterialLibrary.create_material("stone", Color("#9d9689"), 8),
		ramp_transforms)
	_add_multimesh(root, "RuinsStone", Vector3(0.96, 0.96, 0.96),
		VoxelMaterialLibrary.create_material("stone", Color("#938d83"), 8),
		stone_transforms)
	_add_multimesh(root, "MossAccents", Vector3(0.58, 0.08, 0.58),
		VoxelMaterialLibrary.create_material("grass", Color("#668952"), 8),
		moss_transforms)

	var floor_body := _add_floor_collision(root, cells)
	var shell_body := _add_shell_collision(root, cells, ceiling_transforms)
	var ruins_body := _add_ruins_collision(root, stone_transforms)
	_add_ramp_collision(root, ramp_transforms)
	_add_public_markers(root)
	_add_discovery_area(root)

	var collision_count := (floor_body.get_child_count() + shell_body.get_child_count()
		+ ruins_body.get_child_count() + 1)
	root.set_meta("draw_group_count", 6)
	root.set_meta("floor_instance_count", floor_transforms.size())
	root.set_meta("ceiling_instance_count", ceiling_transforms.size())
	root.set_meta("wall_instance_count", wall_transforms.size())
	root.set_meta("stone_instance_count", stone_transforms.size())
	root.set_meta("moss_instance_count", moss_transforms.size())
	root.set_meta("collision_shape_count", collision_count)
	root.set_meta("interior_cell_count", cells.size())
	root.set_meta("floor_depth", -DEPTH)
	root.set_meta("layout_fingerprint", _fingerprint(stone_transforms, moss_transforms))
	return root


static func clear(parent: Node3D) -> void:
	var previous := parent.get_node_or_null("ZapomnianyGajDungeon")
	if previous != null:
		previous.queue_free()


# ------------------------------------------------------------------ uklad
## Zbior komorek podlogi. To jest jedyne zrodlo prawdy o ksztalcie wnetrza -
## sciany, sufit i kolizje wyprowadzamy z niego, wiec nie da sie dodac sali
## i zapomniec o scianie.
static func _layout_cells() -> Dictionary:
	var cells := {}
	# Korytarz od bramy do areny.
	for z in range(1, CORRIDOR_END + 1):
		for x in range(-CORRIDOR_HALF, CORRIDOR_HALF + 1):
			cells[Vector2i(x, z)] = true
	# Przedsionek tuz za brama - szerszy, zeby wejscie czytalo sie jak wrota.
	for z in range(CORRIDOR_END - 5, CORRIDOR_END + 1):
		for x in range(-CORRIDOR_HALF - 3, CORRIDOR_HALF + 4):
			cells[Vector2i(x, z)] = true
	# Arena bossa.
	for z in range(ARENA_BACK, 1):
		for x in range(-ARENA_HALF, ARENA_HALF + 1):
			cells[Vector2i(x, z)] = true
	# Dwie boczne komory - lamia pudelkowaty obrys areny.
	for z in range(-18, -8):
		for x in range(ARENA_HALF + 1, ARENA_HALF + 9):
			cells[Vector2i(x, z)] = true
			cells[Vector2i(-x, z)] = true
	return cells


## Gorna krawedz sufitu wzgledem punktu zaczepienia lochu.
## Powyzej tej wysokosci teren moze zostac - nie wchodzi juz do wnetrza.
static func ceiling_top_offset() -> float:
	return -DEPTH + ROOM_HEIGHT + CEILING_THICKNESS


## Posadzka wzgledem punktu zaczepienia lochu.
static func floor_offset() -> float:
	return -DEPTH


## Obrys rowu, ktory musi zostac wykopany przed wejsciem, wzgledem punktu
## zaczepienia lochu.
##
## Rampa idzie wzdluz osi Z od konca korytarza w gore: 1 m do przodu na kazde
## 0.5 m wzniosu, wiec jej dlugosc to dokladnie dwie glebokosci. Trzy metry
## zapasu na koncu, zeby wylot nie stykal sie ze sciana wykopu.
static func entrance_trench_rect() -> Rect2:
	var half := float(PORTAL_HALF) * CELL + WALL_THICKNESS + 1.0
	return Rect2(
		Vector2(-half, float(CORRIDOR_END) * CELL),
		Vector2(half * 2.0, DEPTH * 2.0 + 3.0)
	)


static func _floor_y() -> float:
	return -DEPTH


static func _floor_transforms(cells: Dictionary) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var y := _floor_y()
	for key in _sorted_cells(cells):
		var cell: Vector2i = key
		out.append(Transform3D(Basis.IDENTITY,
			Vector3(float(cell.x) * CELL, y - 0.25, float(cell.y) * CELL)))
	return out


static func _ceiling_transforms(cells: Dictionary) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var y := _floor_y() + ROOM_HEIGHT + CEILING_THICKNESS * 0.5
	for key in _sorted_cells(cells):
		var cell: Vector2i = key
		out.append(Transform3D(Basis.IDENTITY,
			Vector3(float(cell.x) * CELL, y, float(cell.y) * CELL)))
	return out


## Sciana staje tam, gdzie komorka podlogi graniczy z pustka. Brama to jedyna
## przerwa - liczona wprost, zeby nie dalo sie jej przypadkiem zamurowac.
static func _wall_transforms(cells: Dictionary) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var y := _floor_y() + ROOM_HEIGHT * 0.5
	var basis := Basis.IDENTITY.scaled(Vector3(WALL_THICKNESS, ROOM_HEIGHT, WALL_THICKNESS))
	for key in _sorted_cells(cells):
		var cell: Vector2i = key
		for dir in SIDE_DIRS:
			var neighbour := cell + dir
			if cells.has(neighbour):
				continue
			if _is_portal(cell, dir):
				continue
			out.append(Transform3D(basis, Vector3(
				float(cell.x + dir.x) * CELL, y, float(cell.y + dir.y) * CELL)))
	return out


## Brama: przerwa w scianie na koncu korytarza.
static func _is_portal(cell: Vector2i, dir: Vector2i) -> bool:
	return (dir == Vector2i(0, 1)
		and cell.y == CORRIDOR_END
		and absi(cell.x) <= PORTAL_HALF)


## Rampa z bramy na powierzchnie. Bez niej loch jest szczelny i nie da sie
## do niego wejsc.
static func _entrance_ramp_transforms() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var floor_y := _floor_y()
	var steps := int(ceil(DEPTH / 0.5))
	for i in range(steps):
		var z := float(CORRIDOR_END + 1 + i) * CELL
		var top := floor_y + float(i + 1) * 0.5
		var thickness := top - floor_y + 1.0
		out.append(Transform3D(
			Basis.IDENTITY.scaled(Vector3(float(PORTAL_HALF) * 2.0 * CELL, thickness, CELL)),
			Vector3(0.0, top - thickness * 0.5, z)))
		# Sciany boczne rampy, zeby gracz z niej nie spadl.
		for side in [-1.0, 1.0]:
			out.append(Transform3D(
				Basis.IDENTITY.scaled(Vector3(WALL_THICKNESS, ROOM_HEIGHT * 0.6, CELL)),
				Vector3(side * (float(PORTAL_HALF) * CELL + WALL_THICKNESS * 0.5),
					top + ROOM_HEIGHT * 0.3, z)))
	return out


# --------------------------------------------------------------- detale
static func _prop_transforms(seed_value: int, cells: Dictionary) -> Array[Transform3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array[Transform3D] = []
	var y := _floor_y()
	# Kolumny w arenie - oslona w walce z bossem i podparcie sufitu.
	for point in [Vector2i(-8, -6), Vector2i(8, -6), Vector2i(-8, -18), Vector2i(8, -18)]:
		out.append(Transform3D(
			Basis.IDENTITY.scaled(Vector3(2.2, ROOM_HEIGHT, 2.2)),
			Vector3(float(point.x) * CELL, y + ROOM_HEIGHT * 0.5, float(point.y) * CELL)))
	# Rozsypane glazy. Ziarno zmienia detale, nigdy uklad scian.
	for _i in range(28):
		var keys := _sorted_cells(cells)
		var cell: Vector2i = keys[rng.randi_range(0, keys.size() - 1)]
		var scale := rng.randf_range(0.6, 1.5)
		out.append(Transform3D(
			Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale, scale * 0.7, scale)),
			Vector3(float(cell.x) * CELL, y + scale * 0.35, float(cell.y) * CELL)))
	return out


static func _moss_transforms(seed_value: int, cells: Dictionary) -> Array[Transform3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 977
	var out: Array[Transform3D] = []
	var y := _floor_y()
	var keys := _sorted_cells(cells)
	for _i in range(70):
		var cell: Vector2i = keys[rng.randi_range(0, keys.size() - 1)]
		out.append(Transform3D(
			Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(
				Vector3(rng.randf_range(0.7, 1.4), 1.0, rng.randf_range(0.7, 1.4))),
			Vector3(float(cell.x) * CELL, y + 0.04, float(cell.y) * CELL)))
	return out


static func _sorted_cells(cells: Dictionary) -> Array:
	var list: Array = cells.keys()
	list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y or (a.y == b.y and a.x < b.x)
	)
	return list


# -------------------------------------------------------------- kolizje
static func _add_floor_collision(root: Node3D, cells: Dictionary) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "DungeonFloorCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	# Jedna plyta na cala arene i jedna na korytarz zamiast setek kostek.
	_add_box(body, Vector3(float(ARENA_HALF) * 2.0 + 18.0, 1.0,
		float(-ARENA_BACK) + 1.0),
		Vector3(0.0, _floor_y() - 0.5, float(ARENA_BACK) * 0.5))
	_add_box(body, Vector3(float(CORRIDOR_HALF) * 2.0 + 8.0, 1.0, float(CORRIDOR_END)),
		Vector3(0.0, _floor_y() - 0.5, float(CORRIDOR_END) * 0.5))
	return body


static func _add_shell_collision(root: Node3D, cells: Dictionary,
		ceilings: Array[Transform3D]) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "DungeonShellCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	# Wizualne kostki zostaja w MultiMesh, natomiast fizyka dostaje scalone
	# poziome i pionowe odcinki obrysu. Koszt zalezy od liczby zakretow, nie od
	# liczby wszystkich komorek lochu.
	for run in _wall_collision_runs(cells):
		_add_box(body, run["size"], run["position"])
	# Sufit wystarczy jako dwie plyty - gracz i tak w nie tylko uderza z dolu.
	if not ceilings.is_empty():
		var y := _floor_y() + ROOM_HEIGHT + CEILING_THICKNESS * 0.5
		_add_box(body, Vector3(float(ARENA_HALF) * 2.0 + 18.0, CEILING_THICKNESS,
			float(-ARENA_BACK) + 1.0), Vector3(0.0, y, float(ARENA_BACK) * 0.5))
		_add_box(body, Vector3(float(CORRIDOR_HALF) * 2.0 + 8.0, CEILING_THICKNESS,
			float(CORRIDOR_END)), Vector3(0.0, y, float(CORRIDOR_END) * 0.5))
	return body


static func _wall_collision_runs(cells: Dictionary) -> Array[Dictionary]:
	var horizontal := {}
	var vertical := {}
	for key in _sorted_cells(cells):
		var cell: Vector2i = key
		for dir in SIDE_DIRS:
			if cells.has(cell + dir) or _is_portal(cell, dir):
				continue
			if dir.y != 0:
				var z := cell.y + dir.y
				if not horizontal.has(z):
					horizontal[z] = []
				(horizontal[z] as Array).append(cell.x)
			else:
				var x := cell.x + dir.x
				if not vertical.has(x):
					vertical[x] = []
				(vertical[x] as Array).append(cell.y)

	var runs: Array[Dictionary] = []
	var horizontal_keys: Array = horizontal.keys()
	horizontal_keys.sort()
	for z_variant in horizontal_keys:
		_append_wall_runs(runs, horizontal[z_variant], int(z_variant), true)
	var vertical_keys: Array = vertical.keys()
	vertical_keys.sort()
	for x_variant in vertical_keys:
		_append_wall_runs(runs, vertical[x_variant], int(x_variant), false)
	return runs


static func _append_wall_runs(out: Array[Dictionary], coordinates: Array,
		fixed_coordinate: int, horizontal: bool) -> void:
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
		var midpoint := (float(start) + float(previous)) * 0.5 * CELL
		var y := _floor_y() + ROOM_HEIGHT * 0.5
		if horizontal:
			out.append({
				"size": Vector3(float(length) * CELL, ROOM_HEIGHT, WALL_THICKNESS),
				"position": Vector3(midpoint, y, float(fixed_coordinate) * CELL),
			})
		else:
			out.append({
				"size": Vector3(WALL_THICKNESS, ROOM_HEIGHT, float(length) * CELL),
				"position": Vector3(float(fixed_coordinate) * CELL, y, midpoint),
			})
		start = current
		previous = current


static func _add_ruins_collision(root: Node3D, props: Array[Transform3D]) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "DungeonRuinsCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	# Kolizje dostaja tylko kolumny (pierwsze cztery bryly) - glazy sa dekoracja.
	for i in range(mini(4, props.size())):
		_add_box(body, Vector3(2.2, ROOM_HEIGHT, 2.2), props[i].origin)
	return body


## Kolizja rampy wejsciowej i jej barierek.
##
## Rampa byla RYSOWANA, ale nie trafiala do zadnej funkcji kolizji - stopnie
## istnialy tylko wizualnie i gracz przez nie przelatywal. Bryly bierzemy wprost
## z transformat siatki, zeby to, co widac, i to, po czym da sie chodzic, nie
## mogly sie rozjechac przy kolejnej zmianie ksztaltu rampy.
static func _add_ramp_collision(root: Node3D, ramp: Array[Transform3D]) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "RampCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	for transform in ramp:
		_add_box(body, transform.basis.get_scale(), transform.origin)
	return body


static func _add_box(body: StaticBody3D, size: Vector3, position: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = position
	body.add_child(collision)


# --------------------------------------------------------------- markery
static func _add_public_markers(root: Node3D) -> void:
	var entrance := Marker3D.new()
	entrance.name = "EntranceMarker"
	# Wejscie jest na POWIERZCHNI, na gorze rampy.
	entrance.position = Vector3(0.0, 0.15, float(CORRIDOR_END + 1) * CELL + DEPTH * 2.0)
	entrance.rotation.y = PI
	entrance.set_meta("marker_type", "entrance")
	root.add_child(entrance)

	var boss := Marker3D.new()
	boss.name = "BossSpawn"
	boss.position = Vector3(0.0, _floor_y() + 0.15, float(ARENA_BACK) * 0.5)
	boss.set_meta("marker_type", "boss_spawn")
	root.add_child(boss)


static func _add_discovery_area(root: Node3D) -> void:
	var area := Area3D.new()
	area.name = "DiscoveryArea"
	area.position = Vector3(0.0, 1.0, float(CORRIDOR_END) * CELL + DEPTH * 1.6)
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	area.set_meta("location_id", DUNGEON_ID)
	root.add_child(area)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(float(PORTAL_HALF) * 2.0 * CELL, 3.0, 4.0)
	collision.shape = shape
	area.add_child(collision)


# ------------------------------------------------------------ pomocnicze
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
	for i in range(transforms.size()):
		multi.set_instance_transform(i, transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multi
	instance.material_override = material
	root.add_child(instance)


static func _fingerprint(stone: Array[Transform3D], moss: Array[Transform3D]) -> String:
	var hash_value := 2166136261
	for t in stone:
		hash_value = int((hash_value ^ int(t.origin.x * 8.0 + t.origin.z * 16.0 + 41)) * 16777619) & 0x7fffffff
	for t in moss:
		hash_value = int((hash_value ^ int(t.origin.x * 4.0 + t.origin.z * 12.0 + 17)) * 16777619) & 0x7fffffff
	return "%08x" % hash_value
