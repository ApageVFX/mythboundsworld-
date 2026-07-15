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
	var world = ChunkWorld.attach(host, null, 1357911, {
		"active_chunks": 1,
		"decorations_per_chunk": 8,
		"build_budget": 4,
	})
	var resources = LooseResources.new()
	host.add_child(resources)
	_check(resources.bind_chunk_world(world), "stateful streamer binds successfully")
	world.process_pending(9)
	await process_frame

	var stone_id := "loose_stone_xp0_zp0_0"
	var stone = resources.get_resource(stone_id)
	_check(stone != null, "stable stone node is available")
	var yields: Array[Dictionary] = stone.harvest_immediately(stone.global_position, {"mining": 1})
	_check(not yields.is_empty() and stone.is_depleted, "harvesting changes resource state before save")
	var saved: Dictionary = resources.export_state()
	_check(saved.version == 1 and saved.world_seed == 1357911, "export carries a version and world identity")
	_check((saved.resources as Array).size() == 2, "export includes both active resource records")

	world.clear()
	await process_frame
	_check(resources.get_resource_count() == 0, "unload removes live nodes without dropping saved state")
	_check((resources.export_state().resources as Array).size() == 2, "unloaded resource state remains exportable")
	world.update_streaming(Vector3.ZERO, true)
	world.process_pending(9)
	await process_frame
	stone = resources.get_resource(stone_id)
	_check(stone != null and stone.is_depleted and stone.harvest_count == 1, "chunk reload restores depletion and harvest count")

	resources.unbind_chunk_world()
	resources.queue_free()
	await process_frame
	var restored = LooseResources.new()
	host.add_child(restored)
	var payload_with_noise := saved.duplicate(true)
	payload_with_noise.resources.append({"stable_id": "Bad-ID", "resource_type": "loose_stone", "state": {}})
	_check(restored.import_state(payload_with_noise), "valid save imports while malformed entries are ignored")
	_check(restored.bind_chunk_world(world), "state imported before binding accepts the matching world seed")
	await process_frame
	stone = restored.get_resource(stone_id)
	_check(stone != null and stone.is_depleted and stone.harvest_count == 1, "fresh streamer restores imported active-chunk state")
	_check((restored.export_state().resources as Array).size() == 2, "sanitization excludes malformed records")

	var wrong_seed := saved.duplicate(true)
	wrong_seed.world_seed = 999
	_check(not restored.import_state(wrong_seed), "save from a different world seed is rejected")
	_check(not restored.import_state({"version": 99, "world_seed": 1357911, "resources": []}), "unsupported state version is rejected")

	world.clear()
	host.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("CUBEFORGE_STREAMED_LOOSE_RESOURCE_STATE_OK checks=%d" % _checks)
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("CUBEFORGE_STREAMED_LOOSE_RESOURCE_STATE_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("STREAMED_LOOSE_RESOURCE_STATE: %s" % message)
