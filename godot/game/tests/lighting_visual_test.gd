extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var state := root.get_node("GameState")
	var previous_state: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_lighting_visual_test.json"
	state.reset_progress()
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.world_clock.import_data({"version": 1, "day": 1, "minute_of_day": 720.0})

	var encoded: Array = game.settlement_instance_data.get(
		"world_position",
		game.settlement_instance_data.get("position", [0.0, 0.0, 0.0])
	)
	var focus := Vector3(float(encoded[0]), float(encoded[1]), float(encoded[2]))
	game.player.global_position = focus + Vector3(0.0, 0.5, 4.0)
	game.chunk_world.update_streaming(game.player.global_position, true)
	game.chunk_world.process_pending(220)

	var camera := Camera3D.new()
	camera.name = "LightingEvidenceCamera"
	camera.position = focus + Vector3(31.0, 22.0, 34.0)
	camera.fov = 58.0
	camera.far = 170.0
	game.add_child(camera)
	camera.look_at(focus + Vector3(0.0, 2.0, 0.0), Vector3.UP)
	camera.current = true
	game.hud.visible = false
	for _frame in range(180):
		await process_frame
	await RenderingServer.frame_post_draw

	_check(game.world_environment.environment.background_mode == Environment.BG_SKY,
		"lighting scene uses the live procedural sky")
	_check(game.sun_light.shadow_enabled, "the live sun casts shadows")
	_check(is_instance_valid(game.village_root), "First Hearth is present in the lighting scene")
	var image := root.get_texture().get_image()
	var screenshot_path := "user://mythbounds_lighting_visual.png"
	_check(image.save_png(screenshot_path) == OK, "lighting comparison screenshot saves")
	var absolute_path := ProjectSettings.globalize_path(screenshot_path)
	print("MYTHBOUNDS_LIGHTING_VISUAL_PATH=", absolute_path)

	# Drugi kadr odpowiada realnej wysokosci kamery gracza przy wejsciu do osady.
	camera.position = focus + Vector3(0.0, 4.8, 24.0)
	camera.fov = 65.0
	camera.look_at(focus + Vector3(0.0, 1.8, 0.0), Vector3.UP)
	for _frame in range(20):
		await process_frame
	await RenderingServer.frame_post_draw
	var gameplay_path := "user://mythbounds_lighting_gameplay.png"
	_check(root.get_texture().get_image().save_png(gameplay_path) == OK,
		"gameplay-height lighting screenshot saves")
	print("MYTHBOUNDS_LIGHTING_GAMEPLAY_PATH=", ProjectSettings.globalize_path(gameplay_path))

	game.queue_free()
	await process_frame
	state.import_state(previous_state)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_lighting_visual_test.json"))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_LIGHTING_VISUAL_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_LIGHTING_VISUAL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
