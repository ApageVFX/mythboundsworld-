extends SceneTree

const WARMUP_FRAMES := 120
const SAMPLE_FRAMES := 360


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := root.get_node("GameState")
	var previous_state: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_village_benchmark_test.json"
	state.reset_progress()
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var encoded: Array = game.settlement_instance_data.world_position
	var center := Vector3(float(encoded[0]), float(encoded[1]), float(encoded[2]))
	game.player.global_position = center + Vector3(0, 0.45, 6.0)
	game.chunk_world.update_streaming(game.player.global_position, true)
	game.chunk_world.process_pending(9)
	for _frame in range(WARMUP_FRAMES):
		await process_frame
	var total_fps := 0.0
	var minimum_fps := 10000.0
	var samples := 0
	var started := Time.get_ticks_msec()
	for _frame in range(SAMPLE_FRAMES):
		await process_frame
		var fps := float(Engine.get_frames_per_second())
		if fps > 0.0:
			total_fps += fps
			minimum_fps = minf(minimum_fps, fps)
			samples += 1
	var elapsed := maxf(0.001, float(Time.get_ticks_msec() - started) / 1000.0)
	var average_fps := total_fps / maxf(1.0, samples)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var loop_fps := SAMPLE_FRAMES / elapsed
	var loaded: bool = bool(game.world_poi_system.is_loaded())
	var villagers := get_nodes_in_group("service_npc").size()
	var passed: bool = average_fps >= 30.0 and loaded and villagers == 5 and nodes <= 1950
	var marker := "MYTHBOUNDS_VILLAGE_BENCHMARK_OK" if passed else "MYTHBOUNDS_VILLAGE_BENCHMARK_FAILED"
	print("%s avg_fps=%.1f min_fps=%.1f loop_fps=%.1f nodes=%d villagers=%d sample_frames=%d" % [marker, average_fps, minimum_fps, loop_fps, nodes, villagers, SAMPLE_FRAMES])
	game.queue_free()
	await process_frame
	state.import_state(previous_state)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_village_benchmark_test.json"))
	quit(0 if passed else 1)
