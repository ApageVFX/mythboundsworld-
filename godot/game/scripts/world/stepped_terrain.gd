class_name CubeForgeSteppedTerrain
extends RefCounted

## Deterministyczny, lekki generator schodkowego terenu.
##
## Wysokosc jest probkowana w globalnej siatce, wiec sasiednie chunki zawsze
## korzystaja z tych samych danych na granicy. Kazdy chunk tworzy jeden mesh
## oraz jeden ksztalt kolizji zamiast osobnego wezla dla kazdego voxela.

const CELLS_PER_CHUNK := 8
const STEP_HEIGHT := 0.5
const MIN_LEVEL := -1
const MAX_LEVEL := 2
const START_CLEAR_RADIUS := 7.5

var world_seed: int
var chunk_size: int
var cell_size: float
var _noise := FastNoiseLite.new()
var _flatten_regions: Array[Rect2] = []


func _init(seed_value: int, chunk_size_value: int) -> void:
	world_seed = seed_value
	chunk_size = chunk_size_value
	cell_size = float(chunk_size) / float(CELLS_PER_CHUNK)
	_noise.seed = world_seed
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.035
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = 2
	_noise.fractal_gain = 0.45
	_noise.fractal_lacunarity = 1.9


func set_flatten_regions(regions: Array[Rect2]) -> void:
	_flatten_regions = regions.duplicate()


func get_height_at_world(world_position: Vector3) -> float:
	var global_cell := Vector2i(
		floori(world_position.x / cell_size),
		floori(world_position.z / cell_size)
	)
	return get_height_for_cell(global_cell)


func get_height_for_cell(global_cell: Vector2i) -> float:
	return float(get_level_for_cell(global_cell)) * STEP_HEIGHT


func get_level_for_cell(global_cell: Vector2i) -> int:
	var sample_position := Vector2(
		(global_cell.x + 0.5) * cell_size,
		(global_cell.y + 0.5) * cell_size
	)
	for region in _flatten_regions:
		if region.has_point(sample_position):
			return 0
	# Plaski start chroni miejsce gracza, Miry i pierwszego ogniska.
	if sample_position.length() <= START_CLEAR_RADIUS:
		return 0
	var noise_value := _noise.get_noise_2d(sample_position.x, sample_position.y)
	return clampi(roundi(noise_value * 3.2), MIN_LEVEL, MAX_LEVEL)


func get_chunk_levels(chunk_coord: Vector2i) -> PackedInt32Array:
	var levels := PackedInt32Array()
	levels.resize(CELLS_PER_CHUNK * CELLS_PER_CHUNK)
	for local_z in range(CELLS_PER_CHUNK):
		for local_x in range(CELLS_PER_CHUNK):
			var global_cell := chunk_coord * CELLS_PER_CHUNK + Vector2i(local_x, local_z)
			levels[local_z * CELLS_PER_CHUNK + local_x] = get_level_for_cell(global_cell)
	return levels


func build_chunk(chunk_coord: Vector2i) -> Dictionary:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var levels := get_chunk_levels(chunk_coord)
	var min_level := MAX_LEVEL
	var max_level := MIN_LEVEL

	for local_z in range(CELLS_PER_CHUNK):
		for local_x in range(CELLS_PER_CHUNK):
			var level := levels[local_z * CELLS_PER_CHUNK + local_x]
			min_level = mini(min_level, level)
			max_level = maxi(max_level, level)
			var height := float(level) * STEP_HEIGHT
			var x0 := local_x * cell_size
			var x1 := x0 + cell_size
			var z0 := local_z * cell_size
			var z1 := z0 + cell_size
			var global_cell := chunk_coord * CELLS_PER_CHUNK + Vector2i(local_x, local_z)
			var top_tint := _cell_tint(global_cell)
			_append_quad(
				vertices, normals, colors, indices,
				Vector3(x0, height, z0), Vector3(x0, height, z1),
				Vector3(x1, height, z1), Vector3(x1, height, z0),
				Vector3.UP, top_tint
			)

			_add_step_wall(vertices, normals, colors, indices, global_cell, Vector2i(-1, 0), x0, x1, z0, z1, height, top_tint)
			_add_step_wall(vertices, normals, colors, indices, global_cell, Vector2i(1, 0), x0, x1, z0, z1, height, top_tint)
			_add_step_wall(vertices, normals, colors, indices, global_cell, Vector2i(0, -1), x0, x1, z0, z1, height, top_tint)
			_add_step_wall(vertices, normals, colors, indices, global_cell, Vector2i(0, 1), x0, x1, z0, z1, height, top_tint)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return {
		"mesh": mesh,
		"levels": levels,
		"vertices": vertices.size(),
		"triangles": indices.size() / 3,
		"min_height": float(min_level) * STEP_HEIGHT,
		"max_height": float(max_level) * STEP_HEIGHT,
		"fingerprint": _levels_fingerprint(levels),
	}


func _add_step_wall(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	colors: PackedColorArray,
	indices: PackedInt32Array,
	global_cell: Vector2i,
	direction: Vector2i,
	x0: float,
	x1: float,
	z0: float,
	z1: float,
	height: float,
	top_tint: Color
) -> void:
	var neighbor_height := get_height_for_cell(global_cell + direction)
	if neighbor_height >= height:
		return
	if direction == Vector2i(-1, 0):
		_append_quad(vertices, normals, colors, indices,
			Vector3(x0, height, z0), Vector3(x0, neighbor_height, z0),
			Vector3(x0, neighbor_height, z1), Vector3(x0, height, z1), Vector3.LEFT, top_tint.darkened(0.10))
	elif direction == Vector2i(1, 0):
		_append_quad(vertices, normals, colors, indices,
			Vector3(x1, height, z1), Vector3(x1, neighbor_height, z1),
			Vector3(x1, neighbor_height, z0), Vector3(x1, height, z0), Vector3.RIGHT, top_tint.darkened(0.10))
	elif direction == Vector2i(0, -1):
		_append_quad(vertices, normals, colors, indices,
			Vector3(x1, height, z0), Vector3(x1, neighbor_height, z0),
			Vector3(x0, neighbor_height, z0), Vector3(x0, height, z0), Vector3.FORWARD, top_tint.darkened(0.14))
	else:
		_append_quad(vertices, normals, colors, indices,
			Vector3(x0, height, z1), Vector3(x0, neighbor_height, z1),
			Vector3(x1, neighbor_height, z1), Vector3(x1, height, z1), Vector3.BACK, top_tint.darkened(0.14))


func _append_quad(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	colors: PackedColorArray,
	indices: PackedInt32Array,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	normal: Vector3,
	color: Color
) -> void:
	var start := vertices.size()
	vertices.append_array(PackedVector3Array([a, b, c, d]))
	normals.append_array(PackedVector3Array([normal, normal, normal, normal]))
	colors.append_array(PackedColorArray([color, color, color, color]))
	# Godot treats clockwise triangles as front faces. The previous order had
	# correct authored normals but counter-clockwise indices, so the terrain
	# tops were removed by back-face culling and only step walls remained.
	indices.append_array(PackedInt32Array([start, start + 2, start + 1, start, start + 3, start + 2]))


func _cell_tint(global_cell: Vector2i) -> Color:
	# Cztery bardzo bliskie odcienie rozbijaja wielka plaska powierzchnie, ale
	# nie zdradzaja granic chunkow. Hash jest globalny, wiec szwy pozostaja stale.
	var mixed := absi(global_cell.x * 73856093 ^ global_cell.y * 19349663 ^ world_seed)
	var value: float = [0.95, 0.98, 1.01, 1.04][mixed & 3]
	return Color(value * 0.97, value, value * 0.95, 1.0)


func _levels_fingerprint(levels: PackedInt32Array) -> String:
	var hash_value := 2166136261
	for level in levels:
		hash_value = int((hash_value ^ (level + 17)) * 16777619) & 0x7fffffff
	return "%08x" % hash_value
