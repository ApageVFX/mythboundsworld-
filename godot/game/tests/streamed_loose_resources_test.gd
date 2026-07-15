extends SceneTree

const ChunkWorld = preload("res://scripts/world/chunk_world.gd")
const LooseResources = preload("res://scripts/gathering/streamed_loose_resources.gd")

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var world = ChunkWorld.attach(host, null, 24681357, {
		"active_chunks": 5,
		"decorations_per_chunk": 8,
		"build_budget": 4,
	})
	var resources = LooseResources.new()
	resources.name = "StreamedLooseResources"
	host.add_child(resources)
	_check(resources.bind_chunk_world(world), "streamer binds to the chunk-world signal contract")
	world.process_pending(9)
	await process_frame

	var origin := Vector2i.ZERO
	var first_snapshot: Array[Dictionary] = resources.get_chunk_snapshot(origin)
	_check(resources.get_resource_count() == 10, "one stone and one fallen-wood node load with every active chunk")
	_check(resources.get_loaded_chunk_coords() == world.get_active_chunk_coords(), "loaded chunk registry matches ChunkWorld")
	for coord in world.get_active_chunk_coords():
		_check(resources.get_resource_ids_for_chunk(coord).size() == 2, "chunk %s owns exactly two loose resources" % coord)
	_check(not resources.is_processing(), "resource streamer performs no per-frame polling")
	_check(first_snapshot.size() == 2, "chunk snapshot exposes both deterministic resources")

	var seen_types := PackedStringArray()
	var first_positions := {}
	for entry in first_snapshot:
		var stable_id := str(entry.stable_id)
		var resource_type := str(entry.resource_type)
		var resource = resources.get_resource(stable_id)
		seen_types.append(resource_type)
		first_positions[stable_id] = entry.position
		_check(stable_id.contains("_xp0_zp0_0"), "%s has a coordinate-derived stable ID" % resource_type)
		_check(resource != null and resource.display_name in ["Loose Stone", "Fallen Wood"], "%s has an English player-facing name" % resource_type)
		_check(entry.position.x >= 2.0 and entry.position.x <= 14.0, "%s stays inside the chunk on X" % resource_type)
		_check(entry.position.z >= 2.0 and entry.position.z <= 14.0, "%s stays inside the chunk on Z" % resource_type)
		_check(is_equal_approx(entry.position.y, world.get_terrain_height_at_world(entry.position)), "%s sits on deterministic terrain height" % resource_type)
	seen_types.sort()
	_check(seen_types == PackedStringArray(["fallen_wood", "loose_stone"]), "chunk contains the expected resource types")

	world.update_streaming(Vector3(40.0, 0.0, 0.0), true)
	world.process_pending(9)
	await process_frame
	_check(not resources.get_loaded_chunk_coords().has(origin), "unloaded chunks are removed from the resource registry")
	_check(resources.get_resource_count() == 10, "streaming keeps only resources for active chunks")
	for stable_id in first_positions.keys():
		_check(resources.get_resource(stable_id) == null, "%s is cleaned up after chunk unload" % stable_id)

	world.update_streaming(Vector3.ZERO, true)
	world.process_pending(9)
	await process_frame
	var rebuilt_snapshot: Array[Dictionary] = resources.get_chunk_snapshot(origin)
	_check(rebuilt_snapshot.size() == 2, "returning to a chunk rebuilds both resources")
	for entry in rebuilt_snapshot:
		_check(first_positions.has(entry.stable_id), "%s keeps the same stable ID after reload" % entry.stable_id)
		_check((first_positions[entry.stable_id] as Vector3).is_equal_approx(entry.position), "%s keeps the same seeded position after reload" % entry.stable_id)

	world.clear()
	host.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("CUBEFORGE_STREAMED_LOOSE_RESOURCES_OK checks=%d" % _checks)
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("CUBEFORGE_STREAMED_LOOSE_RESOURCES_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("STREAMED_LOOSE_RESOURCES: %s" % message)
