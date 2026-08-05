extends SceneTree

const ChunkWorld := preload("res://scripts/world/chunk_world.gd")
const LooseResources := preload("res://scripts/gathering/streamed_loose_resources.gd")

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var world = ChunkWorld.attach(host, null, 70421, {
		"chunk_size": 16,
		"view_radius_chunks": 14,
		"detail_radius_chunks": 2,
		"decorations_per_chunk": 30,
		"build_budget": 4,
	})
	while int(world.get_stats().pending_chunks) > 0:
		world.process_pending(8)
	var stats: Dictionary = world.get_stats()
	var coords: Array[Vector2i] = world.get_active_chunk_coords()
	_check(stats.active_chunks == 421, "diamond radius fourteen creates 421 terrain chunks")
	_check(stats.detail_chunks == 13, "diamond radius two keeps 13 detailed chunks")
	_check(stats.collision_chunks == 13, "only nearby terrain keeps physics collision")
	_check(stats.view_diameter_chunks == 28, "configured world is twenty-eight chunks wide")
	_check(is_equal_approx(float(stats.horizon_distance), 224.0), "horizon reaches 224 metres from the player")
	_check(coords.has(Vector2i(14, 0)) and coords.has(Vector2i(-14, 0)), "cardinal horizon reaches both edges")
	_check(not coords.has(Vector2i(14, 1)), "diamond budget excludes coordinates beyond radius fourteen")

	var resources := LooseResources.new()
	host.add_child(resources)
	_check(resources.bind_chunk_world(world), "loose resources bind to the detail stream")
	_check(resources.get_resource_count() == 26, "only 13 nearby chunks receive interactive loose resources")

	world.update_streaming(Vector3(16.1, 0.0, 0.0), true)
	while int(world.get_stats().pending_chunks) > 0:
		world.process_pending(8)
	stats = world.get_stats()
	_check(stats.center_chunk == Vector2i(1, 0), "horizon follows the player by chunk")
	_check(stats.active_chunks == 421 and stats.detail_chunks == 13, "streaming preserves both terrain and detail budgets")
	_check(stats.collision_chunks == 13, "streaming moves the nearby collision budget with the player")
	_check(resources.get_resource_count() == 26, "resource budget remains constant after streaming")

	resources.unbind_chunk_world()
	world.clear()
	host.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_WORLD_HORIZON_OK checks=%d" % checks)
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
