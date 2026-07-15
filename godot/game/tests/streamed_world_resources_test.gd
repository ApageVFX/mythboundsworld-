extends SceneTree

const ChunkWorld = preload("res://scripts/world/chunk_world.gd")
const DangerRegions = preload("res://scripts/world/danger_region_system.gd")
const WorldResources = preload("res://scripts/gathering/streamed_world_resources.gd")

var failures := PackedStringArray()
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var world = ChunkWorld.attach(host, null, 13579, {"active_chunks": 5, "detail_radius_chunks": 1, "decorations_per_chunk": 0, "build_budget": 8})
	var streamer = WorldResources.new()
	host.add_child(streamer)
	streamer.configure([
		{"id":"starter_herb","display_name":"Starter Herb","placement":"chunk","visual_kind":"meadow_herb","danger_regions":"trailhead_green","spawn_chance":1.0,"yields":"srebrnik_lakowy, 1, 1, 1","respawn_seconds":30},
		{"id":"deep_herb","display_name":"Deep Herb","placement":"chunk","visual_kind":"heartwood_bloom","danger_regions":"deepwild","spawn_chance":1.0,"yields":"serce_puszczy, 1, 1, 1","respawn_seconds":30},
		{"id":"test_spring","display_name":"Test Spring","placement":"chunk","visual_kind":"natural_spring","danger_regions":"trailhead_green, deepwild","spawn_chance":1.0,"required_items":"pusta_fiolka, 1","consume_required_items":true,"yields":"fiolka_wody, 1, 1, 1","respawn_seconds":30},
	], DangerRegions.new([]))
	_check(streamer.bind_chunk_world(world), "regional streamer binds to detailed chunk signals")
	world.process_pending(12)
	await process_frame
	var origin_snapshot: Array[Dictionary] = streamer.get_chunk_snapshot(Vector2i.ZERO)
	_check(origin_snapshot.size() == 2, "starter chunk contains its tier herb and spring")
	_check(_types(origin_snapshot) == PackedStringArray(["starter_herb", "test_spring"]), "region filtering excludes the deep herb near spawn")
	_check(not streamer.is_processing(), "streamer performs no per-frame polling")
	var first_id := str(origin_snapshot[0].stable_id)
	var first_position: Vector3 = origin_snapshot[0].position
	var first_resource = streamer.get_resource(first_id)
	first_resource.begin_harvest(first_position, {})
	first_resource.complete_harvest()
	_check(first_resource.is_depleted, "harvested regional node becomes depleted")
	world.update_streaming(Vector3(112.0, 0.0, 0.0), true)
	world.process_pending(20)
	await process_frame
	var deep_coord := Vector2i(7, 0)
	var deep_snapshot: Array[Dictionary] = streamer.get_chunk_snapshot(deep_coord)
	_check(_types(deep_snapshot) == PackedStringArray(["deep_herb", "test_spring"]), "Deepwild streams its own herb tier")
	world.update_streaming(Vector3.ZERO, true)
	world.process_pending(20)
	await process_frame
	var restored = streamer.get_resource(first_id)
	_check(restored != null and restored.is_depleted, "unload and reload preserves depleted state")
	_check(restored != null and restored.global_position.is_equal_approx(first_position), "seeded placement remains stable after reload")
	var exported: Dictionary = streamer.export_state()
	_check(int(exported.version) == 1 and int(exported.world_seed) == 13579, "save payload is versioned and world-seed bound")
	world.clear()
	host.queue_free()
	await process_frame
	_finish()


func _types(snapshot: Array[Dictionary]) -> PackedStringArray:
	var result := PackedStringArray()
	for entry in snapshot: result.append(str(entry.resource_type))
	result.sort()
	return result


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition: failures.append(label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_STREAMED_WORLD_RESOURCES_OK checks=%d" % checks)
		quit(0)
	else:
		for failure in failures: push_error(failure)
		quit(1)
