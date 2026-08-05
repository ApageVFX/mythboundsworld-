extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var state := root.get_node("GameState")
	var previous_state: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_horizon_visual_test.json"
	state.reset_progress()
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.world_clock.import_data({"version": 1, "day": 1, "minute_of_day": 720.0})
	var evidence_camera := Camera3D.new()
	evidence_camera.name = "HorizonEvidenceCamera"
	evidence_camera.position = Vector3(12.0, 10.0, 22.0)
	evidence_camera.fov = 68.0
	evidence_camera.far = 200.0
	game.add_child(evidence_camera)
	evidence_camera.look_at(Vector3(0.0, 1.0, -34.0), Vector3.UP)
	evidence_camera.current = true
	game.hud.visible = false
	for _frame in range(150):
		await process_frame
	# Ten raport ocenia wylacznie teren i mgle. Nowe wielkie korony drzew moga
	# losowo zaslonic caly kadr, wiec chowamy tylko dekoracje w tej scenie QA.
	for chunk in game.chunk_world.get_children():
		var detail: Node = chunk.get_node_or_null("Detail")
		if detail != null:
			detail.visible = false
	if is_instance_valid(game.village_root):
		game.village_root.visible = false
	for npc in get_nodes_in_group("service_npc"):
		npc.visible = false
	await process_frame
	var stats: Dictionary = game.chunk_world.get_stats()
	_check(int(stats.active_chunks) == 221, "visual test finishes the twenty-chunk-wide horizon")
	_check(int(stats.detail_chunks) == 13, "visual test keeps the near detail budget")
	_check(game.world_environment.environment.fog_enabled, "horizon fog is enabled in the live scene")
	var image := root.get_texture().get_image()
	var screenshot_path := "user://mythbounds_horizon_042.png"
	_check(image.save_png(screenshot_path) == OK, "horizon visual evidence saves as PNG")
	game.queue_free()
	await process_frame
	state.import_state(previous_state)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_horizon_visual_test.json"))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_WORLD_HORIZON_VISUAL_OK path=%s" % ProjectSettings.globalize_path(screenshot_path))
		quit(0)
	else:
		print("MYTHBOUNDS_WORLD_HORIZON_VISUAL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
