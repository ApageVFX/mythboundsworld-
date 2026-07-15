extends SceneTree

const ChunkWorld := preload("res://scripts/world/chunk_world.gd")

var _checks := 0
var _failures: Array[String] = []
var _stats_events := 0
var _loaded_events := 0
var _unloaded_events := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("CHUNK_WORLD_TEST stage=start")
	var host := Node3D.new()
	root.add_child(host)
	var world = ChunkWorld.attach(host, null, 912367, {
		"active_chunks": 5,
		"decorations_per_chunk": 32,
		"build_budget": 2,
	})
	print("CHUNK_WORLD_TEST stage=attached")
	await _wait_for_stream(world)
	print("CHUNK_WORLD_TEST stage=initial_stream")

	var initial_stats: Dictionary = world.get_stats()
	_check(initial_stats.active_chunks == 5, "streamer laduje piec aktywnych chunkow")
	_check(initial_stats.pending_chunks == 0, "kolejka generowania zostaje oprozniona")
	_check(initial_stats.decoration_instances <= 5 * 36, "dekoracje mieszcza sie w budzecie instancji")
	_check(initial_stats.multimesh_groups <= 5 * 5, "kazdy chunk ma najwyzej piec grup MultiMesh")
	_check(world.world_to_chunk(Vector3(15.9, 0.0, 0.0)) == Vector2i(0, 0), "pozycja przed granica nalezy do chunka zero")
	_check(world.world_to_chunk(Vector3(16.0, 0.0, -0.1)) == Vector2i(1, -1), "granice i ujemne pozycje sa mapowane poprawnie")

	var first_snapshot: Dictionary = world.get_active_chunk_snapshot()
	var first_origin: Dictionary = first_snapshot.get("0,0", {})
	_check(not first_origin.is_empty(), "migawka zawiera chunk startowy")
	_check(str(first_origin.get("fingerprint", "")).length() > 20, "chunk ma diagnostyczny fingerprint dekoracji")

	world.clear()
	_check(world.get_stats().active_chunks == 0, "clear usuwa aktywne chunki")
	world.update_streaming(Vector3.ZERO, true)
	await _wait_for_stream(world)
	print("CHUNK_WORLD_TEST stage=rebuilt")
	var rebuilt_origin: Dictionary = world.get_active_chunk_snapshot().get("0,0", {})
	_check(first_origin.get("seed") == rebuilt_origin.get("seed"), "ten sam seed daje ten sam seed chunka")
	_check(first_origin.get("fingerprint") == rebuilt_origin.get("fingerprint"), "ten sam seed odtwarza identyczne dekoracje")

	var generation_before_move := int(world.get_stats().generation_serial)
	world.stats_changed.connect(func(_stats: Dictionary) -> void: _stats_events += 1)
	world.chunk_loaded.connect(func(_coord: Vector2i) -> void: _loaded_events += 1)
	world.chunk_unloaded.connect(func(_coord: Vector2i) -> void: _unloaded_events += 1)
	world.update_streaming(Vector3(33.0, 0.0, 0.0), true)
	await _wait_for_stream(world)
	print("CHUNK_WORLD_TEST stage=moved")
	var moved_stats: Dictionary = world.get_stats()
	var moved_coords: Array[Vector2i] = world.get_active_chunk_coords()
	_check(moved_stats.center_chunk == Vector2i(2, 0), "centrum streamingu podaza za pozycja")
	_check(moved_coords.has(Vector2i(2, 0)), "nowy centralny chunk jest aktywny")
	_check(not moved_coords.has(Vector2i(-1, 0)), "odlegly chunk zostaje wyladowany")
	_check(int(moved_stats.generation_serial) > generation_before_move, "przesuniecie generuje brakujace chunki")
	_check(_stats_events > 0, "sygnal statystyk informuje o zmianach streamingu")
	_check(_loaded_events > 0, "sygnal chunk_loaded raportuje nowe chunki")
	_check(_unloaded_events > 0, "sygnal chunk_unloaded raportuje usuniete chunki")
	_check(host.get_child_count() == 1, "streamer pozostaje pojedynczym wezlem zarzadzajacym")

	world.clear()
	host.queue_free()
	await process_frame
	if _failures.is_empty():
		print("CUBEFORGE_CHUNK_WORLD_OK checks=%d" % _checks)
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("CUBEFORGE_CHUNK_WORLD_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)


func _wait_for_stream(world: Node) -> void:
	for _frame in range(12):
		if int(world.get_stats().pending_chunks) == 0:
			return
		await process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("CHUNK_WORLD: %s" % message)
