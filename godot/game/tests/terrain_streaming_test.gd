extends SceneTree

const ChunkWorld := preload("res://scripts/world/chunk_world.gd")
const SteppedTerrain := preload("res://scripts/world/stepped_terrain.gd")

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var seed_value := 70421
	var terrain_a = SteppedTerrain.new(seed_value, 16)
	var terrain_b = SteppedTerrain.new(seed_value, 16)
	var terrain_other = SteppedTerrain.new(seed_value + 1, 16)
	var sample_cells := [
		Vector2i(-21, 8), Vector2i(-1, -1), Vector2i.ZERO,
		Vector2i(7, 11), Vector2i(32, -19), Vector2i(93, 54),
	]
	for cell in sample_cells:
		_check(terrain_a.get_level_for_cell(cell) == terrain_b.get_level_for_cell(cell),
			"ten sam seed daje identyczny poziom komorki %s" % cell)

	var far_chunk := Vector2i(4, -3)
	var first_build: Dictionary = terrain_a.build_chunk(far_chunk)
	var repeated_build: Dictionary = terrain_b.build_chunk(far_chunk)
	_check(first_build.fingerprint == repeated_build.fingerprint, "powtorna budowa chunka ma identyczny fingerprint")
	_check(first_build.vertices == repeated_build.vertices, "powtorna budowa chunka ma identyczny budzet wierzcholkow")
	_check(_mesh_uses_visible_top_winding(first_build.mesh), "gorne powierzchnie terenu maja widoczny clockwise winding Godota")
	_check(terrain_a.get_chunk_levels(far_chunk) != terrain_other.get_chunk_levels(far_chunk), "inny seed zmienia profil odleglego chunka")

	var minimum_seen := 999.0
	var maximum_seen := -999.0
	for z in range(-64, 65):
		for x in range(-64, 65):
			var height: float = terrain_a.get_height_for_cell(Vector2i(x, z))
			minimum_seen = minf(minimum_seen, height)
			maximum_seen = maxf(maximum_seen, height)
			_check(height >= SteppedTerrain.MIN_LEVEL * SteppedTerrain.STEP_HEIGHT, "wysokosc nie spada ponizej dolnego limitu")
			_check(height <= SteppedTerrain.MAX_LEVEL * SteppedTerrain.STEP_HEIGHT, "wysokosc nie przekracza gornego limitu")
	_check(minimum_seen < maximum_seen, "teren ma rzeczywiste zroznicowanie wysokosci")

	# Cala strefa startowa uzywana przez spawn, Mire i stol obozowy pozostaje Y=0.
	for point in [Vector3(0.0, 0.0, 5.0), Vector3(2.0, 0.0, 4.0), Vector3(4.3, 0.0, 4.5)]:
		_check(is_zero_approx(terrain_a.get_height_at_world(point)), "punkt startowy %s pozostaje plaski" % point)

	var seam := _find_stepped_seam(terrain_a)
	_check(not seam.is_empty(), "znaleziono granice chunkow z uskokiem do testu")
	if not seam.is_empty():
		var left_coord: Vector2i = seam.left_coord
		var right_coord := left_coord + Vector2i.RIGHT
		var local_z: int = seam.local_z
		var left_cell := left_coord * SteppedTerrain.CELLS_PER_CHUNK + Vector2i(SteppedTerrain.CELLS_PER_CHUNK - 1, local_z)
		var right_cell := right_coord * SteppedTerrain.CELLS_PER_CHUNK + Vector2i(0, local_z)
		var left_levels: PackedInt32Array = terrain_a.get_chunk_levels(left_coord)
		var right_levels: PackedInt32Array = terrain_a.get_chunk_levels(right_coord)
		_check(left_levels[local_z * SteppedTerrain.CELLS_PER_CHUNK + SteppedTerrain.CELLS_PER_CHUNK - 1] == terrain_a.get_level_for_cell(left_cell),
			"lewy chunk probkuje globalna komorke na szwie")
		_check(right_levels[local_z * SteppedTerrain.CELLS_PER_CHUNK] == terrain_a.get_level_for_cell(right_cell),
			"prawy chunk probkuje kolejna globalna komorke bez przesuniecia")
		var left_height := terrain_a.get_height_for_cell(left_cell)
		var right_height := terrain_a.get_height_for_cell(right_cell)
		var high_build: Dictionary
		var boundary_x: float
		if left_height > right_height:
			high_build = terrain_a.build_chunk(left_coord)
			boundary_x = 16.0
		else:
			high_build = terrain_a.build_chunk(right_coord)
			boundary_x = 0.0
		var z0: float = local_z * terrain_a.cell_size
		var z1: float = z0 + terrain_a.cell_size
		_check(_mesh_has_bridge(high_build.mesh, boundary_x, z0, z1, left_height, right_height),
			"wyzszy chunk domyka pionowa scianka uskok na szwie")

	_check(int(first_build.vertices) <= 1024, "pojedynczy chunk miesci sie w budzecie 1024 wierzcholkow")
	_check(int(first_build.triangles) <= 512, "pojedynczy chunk miesci sie w budzecie 512 trojkatow")

	var host := Node3D.new()
	root.add_child(host)
	var world = ChunkWorld.attach(host, null, seed_value, {
		"active_chunks": 5,
		"decorations_per_chunk": 32,
		"build_budget": 2,
	})
	while int(world.get_stats().pending_chunks) > 0:
		world.process_pending(4)
	var stats: Dictionary = world.get_stats()
	_check(stats.active_chunks == 5, "streamer utrzymuje piec chunkow")
	_check(int(stats.terrain_triangles) <= 5 * 512, "piec chunkow zachowuje budzet geometrii")
	_check(_count_nodes(world) <= 55, "teren i dekoracje zachowuja budzet 55 wezlow")
	_check(_count_render_nodes(world) <= 30, "teren i dekoracje zachowuja budzet 30 wezlow renderujacych")
	_check(_count_named_nodes(world, "GroundVisual") == 5, "kazdy chunk ma dokladnie jeden mesh terenu")
	_check(_count_named_nodes(world, "GroundCollision") == 5, "kazdy chunk ma dokladnie jeden ksztalt kolizji terenu")

	world.clear()
	host.queue_free()
	await process_frame
	if _failures.is_empty():
		print("CUBEFORGE_TERRAIN_STREAMING_OK checks=%d height_range=%.1f..%.1f" % [_checks, minimum_seen, maximum_seen])
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("CUBEFORGE_TERRAIN_STREAMING_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)


func _find_stepped_seam(terrain) -> Dictionary:
	for chunk_z in range(-5, 6):
		for chunk_x in range(-5, 5):
			var left_coord := Vector2i(chunk_x, chunk_z)
			for local_z in range(SteppedTerrain.CELLS_PER_CHUNK):
				var left_cell := left_coord * SteppedTerrain.CELLS_PER_CHUNK + Vector2i(SteppedTerrain.CELLS_PER_CHUNK - 1, local_z)
				var right_cell := left_cell + Vector2i.RIGHT
				if terrain.get_level_for_cell(left_cell) != terrain.get_level_for_cell(right_cell):
					return {"left_coord": left_coord, "local_z": local_z}
	return {}


func _mesh_has_bridge(mesh: ArrayMesh, boundary_x: float, z0: float, z1: float, height_a: float, height_b: float) -> bool:
	var arrays: Array = mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var low := minf(height_a, height_b)
	var high := maxf(height_a, height_b)
	var found := {"low_z0": false, "low_z1": false, "high_z0": false, "high_z1": false}
	for vertex in vertices:
		if not is_equal_approx(vertex.x, boundary_x):
			continue
		if is_equal_approx(vertex.y, low) and is_equal_approx(vertex.z, z0): found.low_z0 = true
		if is_equal_approx(vertex.y, low) and is_equal_approx(vertex.z, z1): found.low_z1 = true
		if is_equal_approx(vertex.y, high) and is_equal_approx(vertex.z, z0): found.high_z0 = true
		if is_equal_approx(vertex.y, high) and is_equal_approx(vertex.z, z1): found.high_z1 = true
	return found.low_z0 and found.low_z1 and found.high_z0 and found.high_z1


func _mesh_uses_visible_top_winding(mesh: ArrayMesh) -> bool:
	var arrays: Array = mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if indices.size() < 3:
		return false
	var a_index := indices[0]
	var b_index := indices[1]
	var c_index := indices[2]
	var geometric_normal := (vertices[b_index] - vertices[a_index]).cross(vertices[c_index] - vertices[a_index])
	return geometric_normal.dot(normals[a_index]) < 0.0


func _count_nodes(node: Node) -> int:
	var count := 1
	for child in node.get_children():
		count += _count_nodes(child)
	return count


func _count_render_nodes(node: Node) -> int:
	var count := 1 if node is MeshInstance3D or node is MultiMeshInstance3D else 0
	for child in node.get_children():
		count += _count_render_nodes(child)
	return count


func _count_named_nodes(node: Node, target_name: String) -> int:
	var count := 1 if node.name == target_name else 0
	for child in node.get_children():
		count += _count_named_nodes(child, target_name)
	return count


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("TERRAIN_STREAMING: %s" % message)
