extends SceneTree

const ChunkWorld = preload("res://scripts/world/chunk_world.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var excluded_chunk := Rect2(Vector2(32.0, -16.0), Vector2(16.0, 16.0))
	var world = ChunkWorld.attach(host, null, 70421, {
		"chunk_size": 16,
		"active_chunks": 1,
		"decorations_per_chunk": 30,
		"build_budget": 1,
		"decoration_exclusions": [excluded_chunk],
		"terrain_flatten_regions": [{"rect": excluded_chunk, "level": 0, "apron": 0.0}],
	})
	world.update_streaming(Vector3(38.0, 0.0, -14.0), true)
	_check(world.process_pending(1) == 1, "dungeon chunk builds with an exclusion region")
	var snapshot: Dictionary = world.get_active_chunk_snapshot()
	_check(snapshot.has("2,-1"), "expected dungeon chunk coordinate is active")
	var chunk: Dictionary = snapshot.get("2,-1", {})
	_check(int(chunk.get("decorations", -1)) == 0 and int(chunk.get("multimeshes", -1)) == 0, "world decorations are fully suppressed inside the arena chunk")
	_check(int(chunk.get("terrain_triangles", 0)) > 0, "decoration exclusion preserves streamed terrain and collision")
	_check(is_zero_approx(world.get_terrain_height_at_world(Vector3(38.0, 0.0, -14.0))), "dungeon terrain exclusion flattens the arena floor")
	if failures.is_empty():
		print("CUBEFORGE_DUNGEON_EXCLUSION_OK checks=5")
		quit(0)
	else:
		print("CUBEFORGE_DUNGEON_EXCLUSION_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
