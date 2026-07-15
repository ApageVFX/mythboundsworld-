extends SceneTree

const WARMUP_FRAMES := 120
const SAMPLE_FRAMES := 360


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game_state := root.get_node("GameState")
	var previous_state: Dictionary = game_state.export_state()
	var previous_save_path: String = game_state.save_path
	var previous_current_scene := current_scene
	var test_save_path := "user://mythbounds_equipment_menu_benchmark.json"
	game_state.save_path = test_save_path
	game_state.reset_progress()
	for item_id in ["kaptur_zwiadowcy_miry", "pancerz_kamiennego_zuka", "karwasze_runicznego_szlaku", "buty_purrianskiego_tropiciela", "totem_srebrnego_laka", "pierscien_kamiennego_szlaku", "amulet_straznika_gaju"]:
		game_state.add_item(item_id, 2 if item_id == "pierscien_kamiennego_szlaku" else 1)
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		push_error("MYTHBOUNDS_EQUIPMENT_MENU_BENCHMARK_FAILED: main scene missing")
		quit(1)
		return
	var game := scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	for definition in [
		["kaptur_zwiadowcy_miry", "head"],
		["pancerz_kamiennego_zuka", "chest"],
		["karwasze_runicznego_szlaku", "hands"],
		["buty_purrianskiego_tropiciela", "feet"],
		["totem_srebrnego_laka", "off_hand"],
		["pierscien_kamiennego_szlaku", "ring_1"],
		["pierscien_kamiennego_szlaku", "ring_2"],
		["amulet_straznika_gaju", "amulet"],
	]:
		game_state.equip_item_to_slot(str(definition[0]), str(definition[1]), false, false)
	game._open_equipment_menu()
	game.equipment_menu.select_slot("chest")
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
	var preview_nodes := int(game.equipment_menu.get_preview_node_count())
	var passed: bool = average_fps >= 30.0 and nodes <= 1000 and preview_nodes > 10 and bool(game.equipment_menu.is_open())
	var marker := "MYTHBOUNDS_EQUIPMENT_MENU_BENCHMARK_OK" if passed else "MYTHBOUNDS_EQUIPMENT_MENU_BENCHMARK_FAILED"
	print("%s avg_fps=%.1f min_fps=%.1f loop_fps=%.1f nodes=%d preview_nodes=%d sample_frames=%d" % [marker, average_fps, minimum_fps, frame_rate, nodes, preview_nodes, SAMPLE_FRAMES])
	game.equipment_menu.close_menu()
	game.queue_free()
	await process_frame
	current_scene = previous_current_scene if is_instance_valid(previous_current_scene) else null
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	quit(0 if passed else 1)
