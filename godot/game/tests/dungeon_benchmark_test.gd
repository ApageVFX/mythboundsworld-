extends SceneTree

const WARMUP_FRAMES := 120
const SAMPLE_FRAMES := 360


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := root.get_node("GameState")
	var previous_state: Dictionary = game_state.export_state()
	var previous_save_path: String = game_state.save_path
	var test_save_path := "user://cubeforge_dungeon_benchmark_test.json"
	game_state.save_path = test_save_path
	game_state.reset_progress()
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		push_error("CUBEFORGE_DUNGEON_BENCHMARK_FAILED: main scene missing")
		quit(1)
		return
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	game.player.global_position = game.dungeon_root.to_global(Vector3(0.0, 0.45, -1.0))
	game._on_dungeon_entered(game.player)
	for _frame in range(WARMUP_FRAMES):
		await process_frame
	var total_fps := 0.0
	var minimum_fps := 10000.0
	var valid_samples := 0
	var started := Time.get_ticks_msec()
	for _frame in range(SAMPLE_FRAMES):
		await process_frame
		var fps := float(Engine.get_frames_per_second())
		if fps > 0.0:
			total_fps += fps
			minimum_fps = minf(minimum_fps, fps)
			valid_samples += 1
	var elapsed := maxf(0.001, (Time.get_ticks_msec() - started) / 1000.0)
	var average_fps := total_fps / maxf(1.0, valid_samples)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var frame_rate := SAMPLE_FRAMES / elapsed
	var boss_active := get_nodes_in_group("dungeon_bosses").size() == 1
	var passed := average_fps >= 30.0 and nodes <= 1000 and boss_active
	var marker := "CUBEFORGE_DUNGEON_BENCHMARK_OK" if passed else "CUBEFORGE_DUNGEON_BENCHMARK_FAILED"
	print("%s avg_fps=%.1f min_fps=%.1f loop_fps=%.1f nodes=%d boss_active=%s sample_frames=%d" % [marker, average_fps, minimum_fps, frame_rate, nodes, boss_active, SAMPLE_FRAMES])
	game.queue_free()
	await process_frame
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	quit(0 if passed else 1)
