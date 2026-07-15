extends SceneTree

const WorldPoiSystem := preload("res://scripts/world/world_poi_system.gd")

var _checks := 0
var _failures: Array[String] = []
var _build_calls := 0
var _unload_calls := 0
var _late_build_calls := 0


class FakeChunkWorld:
	extends Node
	signal chunk_loaded(chunk_coord: Vector2i)
	signal chunk_unloaded(chunk_coord: Vector2i)

	var chunk_size := 16
	var active: Array[Vector2i] = []

	func get_active_chunk_coords() -> Array[Vector2i]:
		return active.duplicate()

	func load_coord(coord: Vector2i) -> void:
		if active.has(coord):
			return
		active.append(coord)
		chunk_loaded.emit(coord)

	func unload_coord(coord: Vector2i) -> void:
		if not active.has(coord):
			return
		active.erase(coord)
		chunk_unloaded.emit(coord)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var chunks := FakeChunkWorld.new()
	host.add_child(chunks)
	var system := WorldPoiSystem.new()
	host.add_child(system)
	var definition := {
		"id": "test_village",
		"world_position": [16.0, 0.5, 16.0],
		"footprint_size": [20.0, 20.0],
		"rotation_quarters": 3,
	}
	var configured := system.configure(
		chunks,
		definition,
		func(_definition: Dictionary) -> Node3D:
			_build_calls += 1
			var instance := Node3D.new()
			instance.name = "BuiltPoi_%d" % _build_calls
			return instance,
		func(_instance: Node3D, _definition: Dictionary) -> void:
			_unload_calls += 1
	)
	_check(configured, "valid definition configures the POI streamer")
	var covered: Array[Vector2i] = system.get_covered_chunk_coords()
	_check(covered.size() == 4, "20x20 footprint centered on a boundary covers four chunks")
	for expected in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		_check(covered.has(expected), "covered chunks contain %s" % expected)
	_check(not system.is_loaded() and _build_calls == 0, "POI stays unloaded before any covered chunk is active")

	chunks.load_coord(Vector2i(0, 0))
	var first := system.get_loaded_instance()
	_check(is_instance_valid(first) and _build_calls == 1, "first covered chunk builds exactly one instance")
	_check(first.position.is_equal_approx(Vector3(16.0, 0.5, 16.0)), "system applies persisted world position")
	_check(is_equal_approx(first.rotation.y, 3.0 * PI * 0.5), "system applies persisted quarter rotation")
	chunks.load_coord(Vector2i(1, 0))
	chunks.load_coord(Vector2i(1, 1))
	_check(system.get_loaded_instance() == first and _build_calls == 1, "additional covered chunks never duplicate the POI")

	chunks.unload_coord(Vector2i(0, 0))
	chunks.unload_coord(Vector2i(1, 0))
	_check(system.is_loaded() and _unload_calls == 0, "POI remains while any footprint chunk is active")
	chunks.unload_coord(Vector2i(1, 1))
	_check(not system.is_loaded() and _unload_calls == 1, "last covered chunk unloads the POI once")

	chunks.load_coord(Vector2i(0, 1))
	_check(system.is_loaded() and _build_calls == 2, "returning to the footprint creates one fresh instance")
	chunks.load_coord(Vector2i(0, 1))
	_check(_build_calls == 2, "duplicate chunk signal source state does not duplicate the instance")
	var stats: Dictionary = system.get_stats()
	_check(int(stats.covered_chunks) == 4 and int(stats.active_covered_chunks) == 1, "stats expose footprint and active coverage")
	_check(int(stats.build_count) == 2 and int(stats.unload_count) == 1, "stats expose deterministic lifecycle counts")

	# Configuration after chunks are already active must reconcile immediately.
	var second_system := WorldPoiSystem.new()
	host.add_child(second_system)
	var second_ok := second_system.configure(chunks, definition, func(_definition: Dictionary) -> Node3D:
		_late_build_calls += 1
		return Node3D.new()
	)
	_check(second_ok and second_system.is_loaded() and _late_build_calls == 1, "late attachment reconciles existing active chunks")

	system.clear()
	second_system.clear()
	host.queue_free()
	await process_frame
	_finish()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("WORLD_POI: %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("MYTHBOUNDS_WORLD_POI_OK checks=%d" % _checks)
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("MYTHBOUNDS_WORLD_POI_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)
