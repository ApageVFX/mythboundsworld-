class_name CubeForgeChunkWorld
extends Node3D

const ToonProfile = preload("res://scripts/materials/toon_material_profile.gd")

const SteppedTerrain := preload("res://scripts/world/stepped_terrain.gd")

## Lekki streamer dekoracyjnych chunkow dla pierwszego otwartego obszaru.
##
## Modul celowo nie buduje jeszcze pelnych voxelowych gor. Zapewnia stabilny
## kontrakt streamingu, deterministyczny seed i tanie dekoracje MultiMesh, na
## ktorych mozna pozniej osadzic biomy, spawny i zapis roznic swiata.

signal chunk_loaded(chunk_coord: Vector2i)
signal chunk_unloaded(chunk_coord: Vector2i)
signal chunk_detail_loaded(chunk_coord: Vector2i)
signal chunk_detail_unloaded(chunk_coord: Vector2i)
signal stats_changed(stats: Dictionary)

const DEFAULT_WORLD_SEED := 70421
const DEFAULT_CHUNK_SIZE := 16
const DEFAULT_ACTIVE_CHUNKS := 5
const DEFAULT_VIEW_RADIUS_CHUNKS := 0
const DEFAULT_DETAIL_RADIUS_CHUNKS := 0
const DEFAULT_DECORATIONS_PER_CHUNK := 32
const DEFAULT_BUILD_BUDGET := 2
## Ile chunkow moze DOSTAC szczegoly i kolizje w jednej klatce.
##
## Budowanie chunka bylo budzetowane od zawsze, ale doszywanie szczegolow przy
## przekroczeniu granicy chunka - juz nie: `_reconcile_chunk_details` robilo
## cala prace naraz. Sonda w trybie BIEG pokazala 25 zaciec na 1140 klatek
## (do 83 ms), czyli szarpniecie co trzy czwarte sekundy. Kazde takie
## szarpniecie to byla jedna klatka, w ktorej powstawaly nowe siatki MultiMesh,
## kolidery pni i ksztalt trimesh terenu - wszystko na raz.
const DEFAULT_DETAIL_BUDGET := 1
const VoxelLod := preload("res://scripts/world/voxel_lod.gd")

const DEFAULT_TREE_MODEL_REF := "cubeforge://models/drzewo_bazowe"
const DEFAULT_TREE_SCALE_MIN := 1.35
const DEFAULT_TREE_SCALE_MAX := 1.70
const FAR_TERRAIN_FADE_START := 112.0
const FAR_TERRAIN_FADE_END := 156.0
const FAR_TERRAIN_RING_START := 7
const FAR_TERRAIN_TINT := Color("#4b7d82")
const GROUND_COLORS := [Color("#315f3e"), Color("#305d3d"), Color("#336240")]
const MAX_ACTIVE_CHUNKS := 9
const MAX_VIEW_RADIUS_CHUNKS := 14
const MAX_DECORATIONS_PER_CHUNK := 48

const STREAM_OFFSETS: Array[Vector2i] = [
	Vector2i(0, 0),
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(-1, 1),
	Vector2i(1, -1),
	Vector2i(-1, -1),
]

var world_seed: int = DEFAULT_WORLD_SEED
var chunk_size: int = DEFAULT_CHUNK_SIZE
var active_chunk_limit: int = DEFAULT_ACTIVE_CHUNKS
var view_radius_chunks: int = DEFAULT_VIEW_RADIUS_CHUNKS
var detail_radius_chunks: int = DEFAULT_DETAIL_RADIUS_CHUNKS
var decorations_per_chunk: int = DEFAULT_DECORATIONS_PER_CHUNK
var build_budget_per_frame: int = DEFAULT_BUILD_BUDGET
var detail_budget_per_frame: int = DEFAULT_DETAIL_BUDGET
var decoration_exclusion_rects: Array[Rect2] = []
var tree_model_ref: String = DEFAULT_TREE_MODEL_REF
var tree_model_refs: Array = []
var _tree_variant_count := 0
var tree_scale_min: float = DEFAULT_TREE_SCALE_MIN
var tree_scale_max: float = DEFAULT_TREE_SCALE_MAX

var _follow_target: Node3D
var _center_chunk := Vector2i(2147483647, 2147483647)
var _active_chunks: Dictionary = {}
var _pending_chunks: Array[Vector2i] = []
## Chunki czekajace na szczegoly i kolizje. Osobna kolejka od `_pending_chunks`,
## bo chunk moze juz istniec (teren, material), a dopiero awansowac do promienia
## szczegolu przy ruchu gracza.
var _pending_detail: Array[Vector2i] = []
## Docelowe chunki jako slownik - sprawdzanie przynaleznosci w czasie stalym.
var _desired_lookup: Dictionary = {}
var _desired_count := 0
## Rosnie przy KAZDEJ zmianie stanu chunkow. Pozwala stwierdzic "nic sie nie
## zmienilo" bez przeliczania calej statystyki.
var _state_serial := 0
var _shared_meshes: Dictionary = {}
var _shared_ground_materials: Array[StandardMaterial3D] = []
var _shared_far_ground_materials: Dictionary = {}
var _terrain: RefCounted
var _generation_serial := 0
var _last_stats_fingerprint := ""


static func attach(
	parent: Node3D,
	target: Node3D = null,
	seed_value: int = DEFAULT_WORLD_SEED,
	options: Dictionary = {}
) -> CubeForgeChunkWorld:
	var world := CubeForgeChunkWorld.new()
	world.name = "ChunkWorld"
	world.configure(seed_value, options)
	parent.add_child(world)
	world.set_follow_target(target)
	var initial_position := target.global_position if is_instance_valid(target) else Vector3.ZERO
	world.update_streaming(initial_position, true)
	return world


func configure(seed_value: int = DEFAULT_WORLD_SEED, options: Dictionary = {}) -> void:
	world_seed = seed_value
	chunk_size = clampi(int(options.get("chunk_size", DEFAULT_CHUNK_SIZE)), 8, 32)
	active_chunk_limit = clampi(int(options.get("active_chunks", DEFAULT_ACTIVE_CHUNKS)), 1, MAX_ACTIVE_CHUNKS)
	view_radius_chunks = clampi(
		int(options.get("view_radius_chunks", DEFAULT_VIEW_RADIUS_CHUNKS)),
		0,
		MAX_VIEW_RADIUS_CHUNKS
	)
	detail_radius_chunks = clampi(
		int(options.get("detail_radius_chunks", view_radius_chunks)),
		0,
		view_radius_chunks
	)
	decorations_per_chunk = clampi(
		int(options.get("decorations_per_chunk", DEFAULT_DECORATIONS_PER_CHUNK)),
		8,
		MAX_DECORATIONS_PER_CHUNK
	)
	build_budget_per_frame = clampi(int(options.get("build_budget", DEFAULT_BUILD_BUDGET)), 1, 4)
	detail_budget_per_frame = clampi(int(options.get("detail_budget", DEFAULT_DETAIL_BUDGET)), 1, 8)
	tree_model_ref = str(options.get("tree_model_ref", DEFAULT_TREE_MODEL_REF))
	tree_model_refs = options.get("tree_model_refs", [])
	if tree_model_refs.is_empty():
		tree_model_refs = [tree_model_ref]
	tree_scale_min = clampf(float(options.get("tree_scale_min", DEFAULT_TREE_SCALE_MIN)), 0.5, 4.0)
	tree_scale_max = clampf(float(options.get("tree_scale_max", DEFAULT_TREE_SCALE_MAX)), tree_scale_min, 4.0)
	decoration_exclusion_rects.clear()
	var exclusions: Variant = options.get("decoration_exclusions", [])
	if exclusions is Array:
		for exclusion in exclusions:
			if exclusion is Rect2:
				decoration_exclusion_rects.append(exclusion)
	_terrain = SteppedTerrain.new(world_seed, chunk_size)
	# SteppedTerrain przyjmuje zarowno prosty Rect2 (poziom mediany), jak i
	# slownik z jawnym `level`/`apron`. Nie wolno gubic tego kontraktu tutaj,
	# bo wejscie do lochu wymaga poziomu 0, a wioska mediany terenu.
	var flatten_regions: Array = []
	var flatten_options: Variant = options.get("terrain_flatten_regions", [])
	if flatten_options is Array:
		for region in flatten_options:
			if region is Rect2 or region is Dictionary:
				flatten_regions.append(region)
	_terrain.set_flatten_regions(flatten_regions)
	var carve_regions: Array = []
	var carve_options: Variant = options.get("terrain_carve_regions", [])
	if carve_options is Array:
		for region in carve_options:
			if region is Dictionary:
				carve_regions.append(region)
	_terrain.set_carve_regions(carve_regions)
	_create_shared_resources()


## Wyciecia terenu ustawione PO starcie swiata.
##
## Loch poznaje swoja wysokosc dopiero wtedy, gdy teren juz istnieje - dopiero
## wtedy wiadomo, na jakiej wysokosci wyladuje jego sufit. Dlatego wyciecia
## musza dac sie dolozyc pozniej, a juz zbudowane chunki trzeba przeliczyc:
## trzymaja siatke i kolizje sprzed wyciecia.
func set_terrain_carve_regions(regions: Array) -> void:
	if _terrain == null:
		return
	_terrain.set_carve_regions(regions)
	if _center_chunk.x == 2147483647:
		return
	var centre := Vector3(
		float(_center_chunk.x * chunk_size), 0.0, float(_center_chunk.y * chunk_size))
	clear()
	update_streaming(centre, true)


func set_follow_target(target: Node3D) -> void:
	_follow_target = target
	_wake_process()


func update_streaming(world_position: Vector3, force: bool = false) -> void:
	var requested_center := world_to_chunk(world_position)
	if not force and requested_center == _center_chunk:
		return
	_center_chunk = requested_center
	var desired := _get_desired_coords(requested_center)

	# Slownik zamiast Array.has(). Przy promieniu 10 chunkow lista `desired` ma
	# 221 pozycji, a `_active_chunks` tyle samo - liniowe szukanie dawalo blisko
	# 49 000 porownan w JEDNEJ klatce, dokladnie tej, w ktorej gracz przekracza
	# granice chunka. Czyli w tej, ktora i tak jest najciezsza.
	_desired_lookup.clear()
	for coord in desired:
		_desired_lookup[coord] = true
	_desired_count = desired.size()

	var active_coords: Array = _active_chunks.keys()
	for coord_variant in active_coords:
		var coord: Vector2i = coord_variant
		if not _desired_lookup.has(coord):
			_unload_chunk(coord)

	_pending_chunks.clear()
	for coord in desired:
		if not _active_chunks.has(coord):
			_pending_chunks.append(coord)
	_reconcile_chunk_details()
	_wake_process()
	_emit_stats_if_changed()


func process_pending(max_builds: int = -1) -> int:
	var build_limit := build_budget_per_frame if max_builds < 0 else maxi(0, max_builds)
	var built := 0
	while built < build_limit and not _pending_chunks.is_empty():
		var coord: Vector2i = _pending_chunks.pop_front()
		if not _active_chunks.has(coord):
			_build_chunk(coord)
			built += 1
	# Jawny limit oznacza wywolanie z testu albo z ladowania swiata: tam nie ma
	# gracza, ktory poczulby zacieicie, a kod wolajacy oczekuje, ze po powrocie
	# swiat jest KOMPLETNY (testy sprawdzaja detail_chunks == 13 zaraz po petli).
	# Budzetujemy wylacznie sciezke klatkowa - tylko ona ma cokolwiek wspolnego
	# z plynnoscia.
	_process_pending_detail(_pending_detail.size() if max_builds >= 0 else detail_budget_per_frame)
	_wake_process()
	_emit_stats_if_changed()
	return built


## Doszywanie szczegolow i kolizji, po kilka chunkow na klatke.
func _process_pending_detail(limit: int) -> void:
	var done := 0
	while done < limit and not _pending_detail.is_empty():
		var coord: Vector2i = _pending_detail.pop_front()
		if not _active_chunks.has(coord):
			continue
		# Chunk mogl w miedzyczasie wypasc z promienia szczegolu - gracz zawrocil.
		if not _should_have_detail(coord):
			continue
		var chunk: Node3D = _active_chunks[coord]
		_set_ground_collision(chunk, true)
		_add_chunk_detail(coord, chunk, int(chunk.get_meta("chunk_seed", _seed_for_chunk(coord))))
		done += 1


func _wake_process() -> void:
	set_process(is_instance_valid(_follow_target)
		or not _pending_chunks.is_empty()
		or not _pending_detail.is_empty())


func clear() -> void:
	_pending_chunks.clear()
	_pending_detail.clear()
	_desired_lookup.clear()
	_desired_count = 0
	var coords: Array = _active_chunks.keys()
	for coord_variant in coords:
		_unload_chunk(coord_variant)
	_center_chunk = Vector2i(2147483647, 2147483647)
	set_process(is_instance_valid(_follow_target))
	_emit_stats_if_changed()


func world_to_chunk(world_position: Vector3) -> Vector2i:
	return Vector2i(
		floori(world_position.x / float(chunk_size)),
		floori(world_position.z / float(chunk_size))
	)


func get_active_chunk_coords() -> Array[Vector2i]:
	var coords: Array[Vector2i] = []
	for coord_variant in _active_chunks.keys():
		coords.append(coord_variant)
	coords.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x < b.x or (a.x == b.x and a.y < b.y)
	)
	return coords


func get_detailed_chunk_coords() -> Array[Vector2i]:
	var coords: Array[Vector2i] = []
	for coord_variant in _active_chunks.keys():
		var coord: Vector2i = coord_variant
		var chunk: Node3D = _active_chunks[coord]
		if bool(chunk.get_meta("detail_loaded", false)):
			coords.append(coord)
	coords.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x < b.x or (a.x == b.x and a.y < b.y)
	)
	return coords


func get_active_chunk_snapshot() -> Dictionary:
	var snapshot := {}
	for coord in get_active_chunk_coords():
		var chunk: Node3D = _active_chunks[coord]
		snapshot[_coord_key(coord)] = {
			"coord": coord,
			"seed": int(chunk.get_meta("chunk_seed", 0)),
			"decorations": int(chunk.get_meta("decoration_instances", 0)),
			"multimeshes": int(chunk.get_meta("multimesh_groups", 0)),
			"terrain_vertices": int(chunk.get_meta("terrain_vertices", 0)),
			"terrain_triangles": int(chunk.get_meta("terrain_triangles", 0)),
			"terrain_min_height": float(chunk.get_meta("terrain_min_height", 0.0)),
			"terrain_max_height": float(chunk.get_meta("terrain_max_height", 0.0)),
			"terrain_fingerprint": str(chunk.get_meta("terrain_fingerprint", "")),
			"fingerprint": str(chunk.get_meta("fingerprint", "")),
		}
	return snapshot


func get_stats() -> Dictionary:
	var decoration_count := 0
	var multimesh_count := 0
	var terrain_vertices := 0
	var terrain_triangles := 0
	var detail_chunks := 0
	var collision_chunks := 0
	for chunk_variant in _active_chunks.values():
		var chunk: Node3D = chunk_variant
		if bool(chunk.get_meta("detail_loaded", false)):
			detail_chunks += 1
		if chunk.has_node("Ground"):
			collision_chunks += 1
		decoration_count += int(chunk.get_meta("decoration_instances", 0))
		multimesh_count += int(chunk.get_meta("multimesh_groups", 0))
		terrain_vertices += int(chunk.get_meta("terrain_vertices", 0))
		terrain_triangles += int(chunk.get_meta("terrain_triangles", 0))
	return {
		"world_seed": world_seed,
		"chunk_size": chunk_size,
		"center_chunk": _center_chunk,
		"active_chunks": _active_chunks.size(),
		"pending_chunks": _pending_chunks.size(),
		"pending_detail": _pending_detail.size(),
		# Liczba z cache. Wczesniej bylo tu _get_desired_coords(...).size(), czyli
		# zbudowanie i POSORTOWANIE 221-elementowej listy lambda z GDScriptu -
		# przy kazdym odczycie statystyk, tylko po to, zeby poznac jej dlugosc.
		"target_chunks": _desired_count,
		"detail_chunks": detail_chunks,
		"collision_chunks": collision_chunks,
		"view_radius_chunks": view_radius_chunks,
		"view_diameter_chunks": view_radius_chunks * 2,
		"horizon_distance": float(view_radius_chunks * chunk_size),
		"horizon_fade_start": FAR_TERRAIN_FADE_START,
		"horizon_fade_end": FAR_TERRAIN_FADE_END,
		"decoration_instances": decoration_count,
		"multimesh_groups": multimesh_count,
		"terrain_vertices": terrain_vertices,
		"terrain_triangles": terrain_triangles,
		"terrain_cells_per_chunk": SteppedTerrain.CELLS_PER_CHUNK,
		"generation_serial": _generation_serial,
		"tree_model_ref": tree_model_ref,
		"custom_tree_mesh": _shared_meshes.has("trees"),
		"tree_scale_min": tree_scale_min,
		"tree_scale_max": tree_scale_max,
	}


func get_terrain_height_at_world(world_position: Vector3) -> float:
	return _terrain.get_height_at_world(world_position) if _terrain != null else 0.0


func get_terrain_height_for_cell(global_cell: Vector2i) -> float:
	return _terrain.get_height_for_cell(global_cell) if _terrain != null else 0.0


func get_terrain_cell_size() -> float:
	return _terrain.cell_size if _terrain != null else float(chunk_size) / SteppedTerrain.CELLS_PER_CHUNK


func _process(_delta: float) -> void:
	if is_instance_valid(_follow_target):
		update_streaming(_follow_target.global_position)
	process_pending()


func _get_desired_coords(center: Vector2i) -> Array[Vector2i]:
	var desired: Array[Vector2i] = []
	if view_radius_chunks > 0:
		for z_offset in range(-view_radius_chunks, view_radius_chunks + 1):
			for x_offset in range(-view_radius_chunks, view_radius_chunks + 1):
				if absi(x_offset) + absi(z_offset) <= view_radius_chunks:
					desired.append(center + Vector2i(x_offset, z_offset))
		desired.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var offset_a := a - center
			var offset_b := b - center
			var distance_a := absi(offset_a.x) + absi(offset_a.y)
			var distance_b := absi(offset_b.x) + absi(offset_b.y)
			if distance_a != distance_b:
				return distance_a < distance_b
			if offset_a.y != offset_b.y:
				return offset_a.y < offset_b.y
			return offset_a.x < offset_b.x
		)
		return desired
	for index in range(active_chunk_limit):
		desired.append(center + STREAM_OFFSETS[index])
	return desired


func _build_chunk(coord: Vector2i) -> void:
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [coord.x, coord.y]
	chunk.position = Vector3(coord.x * chunk_size, 0.0, coord.y * chunk_size)
	chunk.set_meta("chunk_coord", coord)
	var chunk_seed := _seed_for_chunk(coord)
	chunk.set_meta("chunk_seed", chunk_seed)
	add_child(chunk)

	_add_ground(chunk, chunk_seed)
	chunk.set_meta("decoration_instances", 0)
	chunk.set_meta("multimesh_groups", 0)
	chunk.set_meta("fingerprint", "")
	chunk.set_meta("detail_loaded", false)
	_active_chunks[coord] = chunk
	_set_ground_collision(chunk, _should_have_detail(coord))
	if _should_have_detail(coord):
		_add_chunk_detail(coord, chunk, chunk_seed)
	_generation_serial += 1
	chunk_loaded.emit(coord)


func _add_chunk_detail(coord: Vector2i, chunk: Node3D, chunk_seed: int) -> void:
	if bool(chunk.get_meta("detail_loaded", false)):
		return
	var detail := Node3D.new()
	detail.name = "Detail"
	chunk.add_child(detail)
	var rng := RandomNumberGenerator.new()
	rng.seed = chunk_seed
	var decoration_data := _make_decoration_transforms(rng, coord)
	var fingerprint_parts := PackedStringArray()
	var decoration_instances := 0
	var multimesh_groups := 0
	var decoration_lod := VoxelLod.level_for_ring(_terrain_ring(coord))
	var group_names := ["grass", "flowers", "stones", "trees", "trunks", "crowns"]
	for variant_index in range(_tree_variant_count):
		group_names.append("trees_%d" % variant_index)
	for group_name in group_names:
		var transforms: Array[Transform3D] = decoration_data.get(group_name, [] as Array[Transform3D])
		if transforms.is_empty():
			continue
		_add_multimesh(detail, group_name, transforms, decoration_lod)
		if group_name in ["trees", "trunks"] or group_name.begins_with("trees_"):
			_add_tree_colliders(chunk, transforms)
		decoration_instances += transforms.size()
		multimesh_groups += 1
		for transform in transforms:
			fingerprint_parts.append("%s:%d:%d:%d" % [
				group_name.left(1),
				roundi(transform.origin.x * 100.0),
				roundi(transform.origin.y * 100.0),
				roundi(transform.origin.z * 100.0),
			])

	chunk.set_meta("decoration_instances", decoration_instances)
	chunk.set_meta("multimesh_groups", multimesh_groups)
	chunk.set_meta("fingerprint", ",".join(fingerprint_parts))
	chunk.set_meta("detail_loaded", true)
	_state_serial += 1
	chunk_detail_loaded.emit(coord)


func _remove_chunk_detail(coord: Vector2i, chunk: Node3D) -> void:
	if not bool(chunk.get_meta("detail_loaded", false)):
		return
	var detail := chunk.get_node_or_null("Detail")
	if is_instance_valid(detail):
		chunk.remove_child(detail)
		detail.queue_free()
	_free_tree_colliders(chunk)
	chunk.set_meta("decoration_instances", 0)
	chunk.set_meta("multimesh_groups", 0)
	chunk.set_meta("fingerprint", "")
	chunk.set_meta("detail_loaded", false)
	_state_serial += 1
	chunk_detail_unloaded.emit(coord)


## Wywolywane przy KAZDYM przekroczeniu granicy chunka, wiec musi byc tanie.
##
## Podzial pracy wedlug kosztu:
##   natychmiast - podmiana materialu (gotowe zasoby, sam przypis) i ZDEJMOWANIE
##                 szczegolow (usuniecie wezla to nic),
##   do kolejki  - DOKLADANIE szczegolow i kolizji, bo to budowa siatek
##                 MultiMesh, koliderow pni i ksztaltu trimesh terenu.
##
## Wyjatkiem jest chunk pod graczem: jego kolizja musi istniec w tej samej
## klatce, inaczej gracz przelecialby przez teren. W praktyce ten chunk ma juz
## kolizje z poprzedniej pozycji, ale nie opieramy na tym bezpieczenstwa.
func _reconcile_chunk_details() -> void:
	_pending_detail.clear()
	for coord_variant in _active_chunks.keys():
		var coord: Vector2i = coord_variant
		var chunk: Node3D = _active_chunks[coord]
		_set_ground_material(chunk, coord)
		if not _should_have_detail(coord):
			_set_ground_collision(chunk, false)
			_remove_chunk_detail(coord, chunk)
			continue
		if bool(chunk.get_meta("detail_loaded", false)):
			_set_ground_collision(chunk, true)
			continue
		if coord == _center_chunk:
			_set_ground_collision(chunk, true)
			_add_chunk_detail(coord, chunk, int(chunk.get_meta("chunk_seed", _seed_for_chunk(coord))))
		else:
			_pending_detail.append(coord)


func _should_have_detail(coord: Vector2i) -> bool:
	if view_radius_chunks <= 0:
		return true
	var offset := coord - _center_chunk
	return absi(offset.x) + absi(offset.y) <= detail_radius_chunks


func _exit_tree() -> void:
	# Rezerwy PhysicsServer3D nie zwalniaja sie same przy zamknieciu drzewa.
	for chunk_variant in _active_chunks.values():
		var chunk := chunk_variant as Node3D
		if is_instance_valid(chunk):
			_free_tree_colliders(chunk)


func _unload_chunk(coord: Vector2i) -> void:
	if not _active_chunks.has(coord):
		return
	var chunk: Node3D = _active_chunks[coord]
	_remove_chunk_detail(coord, chunk)
	_active_chunks.erase(coord)
	if is_instance_valid(chunk):
		chunk.queue_free()
	_state_serial += 1
	chunk_unloaded.emit(coord)


func _add_ground(chunk: Node3D, chunk_seed: int) -> void:
	var terrain_data: Dictionary = _terrain.build_chunk(chunk.get_meta("chunk_coord"))
	var terrain_mesh: ArrayMesh = terrain_data.mesh
	var visual := MeshInstance3D.new()
	visual.name = "GroundVisual"
	visual.mesh = terrain_mesh
	# Teren odbiera cienie drzew i budynkow, ale nie musi sam przechodzic przez
	# shadow pass. Normale scianek wystarczaja dla polmetrowych stopni.
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(visual)
	_set_ground_material(chunk, chunk.get_meta("chunk_coord"), chunk_seed)
	chunk.set_meta("terrain_vertices", int(terrain_data.vertices))
	chunk.set_meta("terrain_triangles", int(terrain_data.triangles))
	chunk.set_meta("terrain_min_height", float(terrain_data.min_height))
	chunk.set_meta("terrain_max_height", float(terrain_data.max_height))
	chunk.set_meta("terrain_fingerprint", str(terrain_data.fingerprint))


func _set_ground_collision(chunk: Node3D, enabled: bool) -> void:
	var existing := chunk.get_node_or_null("Ground")
	if enabled:
		if is_instance_valid(existing):
			return
		var visual := chunk.get_node_or_null("GroundVisual") as MeshInstance3D
		if visual == null or visual.mesh == null:
			return
		# Chunk w calosci wyciety pod loch nie ma powierzchni, wiec nie ma tez
		# z czego zbudowac ksztaltu kolizji.
		if visual.mesh.get_surface_count() == 0:
			return
		var body := StaticBody3D.new()
		body.name = "Ground"
		body.collision_layer = 1
		body.collision_mask = 0
		chunk.add_child(body)
		var collision := CollisionShape3D.new()
		collision.name = "GroundCollision"
		collision.shape = visual.mesh.create_trimesh_shape()
		body.add_child(collision)
	elif is_instance_valid(existing):
		chunk.remove_child(existing)
		existing.queue_free()


func _set_ground_material(chunk: Node3D, coord: Vector2i, chunk_seed: int = -1) -> void:
	var visual := chunk.get_node_or_null("GroundVisual") as MeshInstance3D
	if visual == null:
		return
	var resolved_seed := chunk_seed if chunk_seed >= 0 else int(chunk.get_meta("chunk_seed", 0))
	var ring := _terrain_ring(coord)
	var palette: Array = _shared_far_ground_materials.get(ring, _shared_ground_materials)
	visual.material_override = palette[resolved_seed % palette.size()]


func _is_far_terrain(coord: Vector2i) -> bool:
	return _terrain_ring(coord) >= FAR_TERRAIN_RING_START


func _terrain_ring(coord: Vector2i) -> int:
	var offset := coord - _center_chunk
	return absi(offset.x) + absi(offset.y)


func set_horizon_tint(color: Color) -> void:
	for ring in range(FAR_TERRAIN_RING_START, view_radius_chunks + 1):
		var palette: Array = _shared_far_ground_materials.get(ring, [])
		var blend := _far_ring_blend(ring)
		for index in range(mini(palette.size(), GROUND_COLORS.size())):
			var material := palette[index] as StandardMaterial3D
			material.albedo_color = GROUND_COLORS[index].lerp(color, blend)


func _make_decoration_transforms(rng: RandomNumberGenerator, coord: Vector2i) -> Dictionary:
	var grass: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	var tree_variants: Array = []
	for _variant_index in range(maxi(1, _tree_variant_count)):
		var bucket: Array[Transform3D] = []
		tree_variants.append(bucket)
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var tree_count := clampi(decorations_per_chunk / 20, 1, 2)
	var stone_count := clampi(decorations_per_chunk / 8, 2, 6)
	var flower_count := clampi(decorations_per_chunk / 10, 1, 4)
	var grass_count := maxi(4, decorations_per_chunk - tree_count - stone_count - flower_count)

	for _index in range(grass_count):
		var position := _random_local_position(rng, coord, 0.22)
		if _is_decoration_excluded(position, coord):
			continue
		var scale := rng.randf_range(0.72, 1.18)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale, rng.randf_range(0.7, 1.3), scale))
		grass.append(Transform3D(basis, position))
	for _index in range(flower_count):
		var position := _random_local_position(rng, coord, 0.24)
		if not _is_decoration_excluded(position, coord):
			flowers.append(Transform3D(Basis.IDENTITY, position))
	for _index in range(stone_count):
		var position := _random_local_position(rng, coord, 0.18)
		if _is_decoration_excluded(position, coord):
			continue
		var scale := rng.randf_range(0.55, 1.0)
		stones.append(Transform3D(Basis.IDENTITY.scaled(Vector3(scale, rng.randf_range(0.5, 0.85), scale)), position))
	# LAS bierze sie z tego samego szumu co rzezba terenu, a nie z RNG per chunk.
	# Dzieki temu ma polany i zageszczenia zamiast rownomiernej sypanki, jest
	# deterministyczny i nie zmienia sie miedzy wejsciami do gry.
	# `tree_count` zostaje tylko jako awaryjny limit, gdyby terenu nie bylo.
	var uses_custom_tree := _shared_meshes.has("trees")
	var props: Array = []
	if _terrain != null and _terrain.has_method("get_chunk_props"):
		props = _terrain.call("get_chunk_props", coord)
	if props.is_empty():
		for _index in range(tree_count):
			var fallback := _random_local_position(rng, coord, 0.02 if uses_custom_tree else 0.8)
			if _is_decoration_excluded(fallback, coord):
				continue
			var fallback_scale := rng.randf_range(tree_scale_min, tree_scale_max)
			var fallback_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) \
				* Basis.from_scale(Vector3.ONE * fallback_scale)
			if uses_custom_tree:
				tree_variants[rng.randi_range(0, maxi(0, _tree_variant_count - 1))] \
					.append(Transform3D(fallback_basis, fallback))
			else:
				trunks.append(Transform3D(fallback_basis, fallback))
				crowns.append(Transform3D(fallback_basis,
					fallback + Vector3(0.0, 2.05 * fallback_scale, 0.0)))
	else:
		for prop in props:
			var kind := str(prop.get("kind", "tree_mid"))
			var position: Vector3 = prop.get("local", Vector3.ZERO)
			if _is_decoration_excluded(position, coord):
				continue
			# Obrot losujemy z pozycji, a nie z RNG chunku - inaczej to samo
			# drzewo obracaloby sie przy kazdym przeladowaniu chunku.
			var spin := TAU * fposmod(sin(position.x * 12.9898 + position.z * 78.233) * 43758.5453, 1.0)
			if kind == "rock":
				var rock_scale := clampf(float(prop.get("scale", 1.0)) * 0.5, 0.35, 1.1)
				stones.append(Transform3D(
					Basis(Vector3.UP, spin).scaled(Vector3(rock_scale, rock_scale * 0.8, rock_scale)),
					position))
				continue
			# Drzewa maja gorowac nad postacia (1.75 m), a nie siegac jej ramion.
			# Male ~3 m, srednie ~8 m, duze ~15 m.
			var kind_scale := 1.2
			if kind == "tree_big":
				kind_scale = 2.9
			elif kind == "tree_mid":
				kind_scale = 1.8
			var tree_scale := clampf(float(prop.get("scale", 1.0)) * kind_scale,
				tree_scale_min * 0.5, tree_scale_max * 3.2)
			var tree_basis := Basis(Vector3.UP, spin) * Basis.from_scale(Vector3.ONE * tree_scale)
			var placed := position + Vector3(0.0, 0.02 if uses_custom_tree else 0.8, 0.0)
			if uses_custom_tree:
				var variant := absi(int(position.x * 7.0 + position.z * 13.0)) \
					% maxi(1, _tree_variant_count)
				tree_variants[variant].append(Transform3D(tree_basis, placed))
			else:
				trunks.append(Transform3D(tree_basis, placed))
				crowns.append(Transform3D(tree_basis, placed + Vector3(0.0, 2.05 * tree_scale, 0.0)))
	var result := {
		"grass": grass,
		"flowers": flowers,
		"stones": stones,
		"trees": trees,
		"trunks": trunks,
		"crowns": crowns,
	}
	for variant_index in range(tree_variants.size()):
		result["trees_%d" % variant_index] = tree_variants[variant_index]
	return result


func _random_local_position(rng: RandomNumberGenerator, coord: Vector2i, height: float) -> Vector3:
	var margin := 1.0
	var position := Vector3(
		rng.randf_range(margin, chunk_size - margin),
		0.0,
		rng.randf_range(margin, chunk_size - margin)
	)
	# Startowa przestrzen wokol (0, 0) pozostaje czytelna dla gracza i NPC.
	var chunk_origin := Vector2(coord.x * chunk_size, coord.y * chunk_size)
	var global_position_2d := chunk_origin + Vector2(position.x, position.z)
	if global_position_2d.length() < 3.25:
		var outward := global_position_2d.normalized() if not global_position_2d.is_zero_approx() else Vector2.RIGHT
		global_position_2d = outward * 4.25
		position.x = clampf(global_position_2d.x - chunk_origin.x, margin, chunk_size - margin)
		position.z = clampf(global_position_2d.y - chunk_origin.y, margin, chunk_size - margin)
	position.y = get_terrain_height_at_world(Vector3(
		chunk_origin.x + position.x,
		0.0,
		chunk_origin.y + position.z
	)) + height
	return position


func _is_decoration_excluded(local_position: Vector3, coord: Vector2i) -> bool:
	var world_point := Vector2(
		coord.x * chunk_size + local_position.x,
		coord.y * chunk_size + local_position.z
	)
	for exclusion in decoration_exclusion_rects:
		if exclusion.has_point(world_point):
			return true
	return false


## `lod` wybiera grubsza siatke dla dalszych pierscieni. Sonda wydajnosci
## pokazala, ze drzewa to okolo 95% prymitywow otwartego swiata, wiec to
## najwazniejsze miejsce w calym streamingu.
func _add_multimesh(chunk: Node3D, group_name: String, transforms: Array[Transform3D],
		lod: int = 0) -> void:
	var mesh_key := group_name
	if lod > 0 and _shared_meshes.has("%s_lod%d" % [group_name, lod]):
		mesh_key = "%s_lod%d" % [group_name, lod]
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _shared_meshes[mesh_key]
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.name = group_name.capitalize()
	instance.multimesh = multimesh
	# Cien kosztuje drugi przebieg po calej geometrii. Przy drzewie po 4700
	# trojkatow to podwojenie rachunku, a cienia z 30 metrow i tak nie widac.
	var casts_shadow := (group_name in ["trees", "trunks", "crowns"]
		or group_name.begins_with("trees_")) and lod <= 1
	instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if casts_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	chunk.add_child(instance)


func _create_shared_resources() -> void:
	_shared_meshes.clear()
	_shared_ground_materials.clear()
	_shared_far_ground_materials.clear()
	_shared_meshes["grass"] = _make_box_mesh(Vector3(0.11, 0.42, 0.11), Color("#467a49"))
	_shared_meshes["flowers"] = _make_box_mesh(Vector3(0.17, 0.17, 0.17), Color("#d9bd69"))
	_shared_meshes["stones"] = _make_box_mesh(Vector3(0.68, 0.52, 0.62), Color("#687a76"))
	_shared_meshes["trunks"] = _make_box_mesh(Vector3(0.66, 1.8, 0.66), Color("#624937"))
	_shared_meshes["crowns"] = _make_box_mesh(Vector3(2.35, 1.8, 2.35), Color("#315f3e"))
	var database: Node = null
	var main_loop := Engine.get_main_loop()
	if main_loop is SceneTree:
		database = main_loop.root.get_node_or_null("KostkaDB")
	_tree_variant_count = 0
	if is_instance_valid(database):
		for ref_variant in tree_model_refs:
			var tree_asset: Dictionary = database.get_model_asset(str(ref_variant))
			if tree_asset.is_empty():
				continue
			var tree_mesh: ArrayMesh = database.build_voxel_mesh(tree_asset)
			if tree_mesh.get_surface_count() > 0:
				var group := "trees_%d" % _tree_variant_count
				_shared_meshes[group] = tree_mesh
				# Grubsze warianty tego samego drzewa dla dalszych pierscieni.
				# Budowane raz przy starcie, wiec streaming ich nie kosztuje.
				for level in range(1, VoxelLod.FACTORS.size()):
					var reduced := VoxelLod.reduce(tree_asset, level)
					var reduced_mesh: ArrayMesh = database.build_voxel_mesh(reduced)
					if reduced_mesh.get_surface_count() > 0:
						_shared_meshes["%s_lod%d" % [group, level]] = reduced_mesh
				_tree_variant_count += 1
	if _tree_variant_count > 0:
		_shared_meshes["trees"] = _shared_meshes["trees_0"]
		for level in range(1, VoxelLod.FACTORS.size()):
			var key := "trees_0_lod%d" % level
			if _shared_meshes.has(key):
				_shared_meshes["trees_lod%d" % level] = _shared_meshes[key]
	# Roznice na poziomie pojedynczych kratek sa w vertex colors terenu. Palety
	# chunkow pozostaja niemal identyczne, zeby nie bylo widac kwadratowych szwow.
	for color in GROUND_COLORS:
		_shared_ground_materials.append(_make_material(color))
	for ring in range(FAR_TERRAIN_RING_START, view_radius_chunks + 1):
		var palette: Array[StandardMaterial3D] = []
		var blend := _far_ring_blend(ring)
		for color in GROUND_COLORS:
			palette.append(_make_far_ground_material(color.lerp(FAR_TERRAIN_TINT, blend), ring >= 12))
		_shared_far_ground_materials[ring] = palette


func _make_box_mesh(size: Vector3, color: Color) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _make_material(color)
	return mesh


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return ToonProfile.apply(material, true)


func _make_far_ground_material(color: Color, unshaded: bool) -> StandardMaterial3D:
	var material := _make_material(color)
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _far_ring_blend(ring: int) -> float:
	return clampf(float(ring - FAR_TERRAIN_RING_START + 1) / float(view_radius_chunks - FAR_TERRAIN_RING_START + 1), 0.0, 1.0)


func _seed_for_chunk(coord: Vector2i) -> int:
	var mixed := world_seed & 0x7fffffff
	mixed = (mixed * 1103515245 + 12345) & 0x7fffffff
	mixed = (mixed + coord.x * 73856093 + coord.y * 19349663) & 0x7fffffff
	mixed = (mixed ^ ((coord.x * coord.y + 31) * 83492791)) & 0x7fffffff
	return maxi(1, mixed)


func _coord_key(coord: Vector2i) -> String:
	return "%d,%d" % [coord.x, coord.y]


## Odcisk liczymy z licznikow, ktore juz mamy - NIE z pelnej statystyki.
##
## Wczesniej ta funkcja wolala get_stats() przy kazdym wywolaniu, a wolana jest
## z process_pending(), czyli CO KLATKE. get_stats obchodzi wszystkie 221 chunkow
## i czyta z kazdego po szesc metadanych, a na koniec budowala jeszcze
## posortowana liste docelowych chunkow. Wynik byl porownywany z poprzednim
## i w zdecydowanej wiekszosci klatek wyrzucany. Cala ta praca sluzyla wylacznie
## stwierdzeniu, ze nie byla potrzebna.
func _emit_stats_if_changed() -> void:
	var fingerprint := "%d:%d:%d:%d" % [
		_state_serial,
		_generation_serial,
		_pending_chunks.size(),
		_pending_detail.size(),
	]
	if fingerprint == _last_stats_fingerprint:
		return
	_last_stats_fingerprint = fingerprint
	stats_changed.emit(get_stats())


func _add_tree_colliders(chunk: Node3D, transforms: Array[Transform3D]) -> void:
	# Kolizje pni przez PhysicsServer3D: zero dodatkowych wezlow sceny,
	# wiec budzet wezlow chunka i benchmarki UHD 620 pozostaja nietkniete.
	if not is_inside_tree():
		return
	var space := get_world_3d().space
	var rids: Array = chunk.get_meta("tree_collider_rids", [])
	for transform in transforms:
		var tree_scale := transform.basis.get_scale().x
		var body := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_set_space(body, space)
		PhysicsServer3D.body_set_collision_layer(body, 1)
		PhysicsServer3D.body_set_collision_mask(body, 0)
		var shape := PhysicsServer3D.cylinder_shape_create()
		PhysicsServer3D.shape_set_data(shape, {"radius": 0.42 * tree_scale, "height": 4.2 * tree_scale})
		PhysicsServer3D.body_add_shape(body, shape)
		PhysicsServer3D.body_set_state(
			body,
			PhysicsServer3D.BODY_STATE_TRANSFORM,
			Transform3D(Basis.IDENTITY, chunk.global_transform * transform.origin + Vector3(0.0, 2.1 * tree_scale, 0.0))
		)
		rids.append(body)
		rids.append(shape)
	chunk.set_meta("tree_collider_rids", rids)


func _free_tree_colliders(chunk: Node3D) -> void:
	for rid in chunk.get_meta("tree_collider_rids", []):
		PhysicsServer3D.free_rid(rid)
	chunk.set_meta("tree_collider_rids", [])
