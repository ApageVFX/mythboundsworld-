extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var state := root.get_node("GameState")
	var previous: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_camping_visual_test.json"
	state.reset_progress()
	state.inventory["campfire_kit"] = 1
	state.inventory["travel_bedroll"] = 1
	state.inventory["trail_tent"] = 1
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for _frame in range(12):
		await process_frame
	game._open_camp_menu()
	game.camp_menu.select_type("tent")
	paused = false
	for _frame in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	var menu_path := "user://mythbounds_camp_menu_026.png"
	_check(root.get_texture().get_image().save_png(menu_path) == OK, "Camp menu screenshot saves")
	game.camp_menu.close_menu()
	paused = false
	var base: Vector3 = game.player.global_position
	var placements := {
		"campfire": base + Vector3(-2.2, 0, -3.8),
		"bedroll": base + Vector3(0.0, 0, -4.2),
		"tent": base + Vector3(2.4, 0, -3.9),
	}
	for camp_type in ["campfire", "bedroll", "tent"]:
		var position: Vector3 = placements[camp_type]
		position.y = game.chunk_world.get_terrain_height_at_world(position)
		var result: Dictionary = game.camp_placement_system.place(camp_type, {
			"valid": true,
			"position": position,
			"normal": Vector3.UP,
			"terrain_tag": "ground",
			"is_clear": true,
		}, base, state.inventory)
		_check(bool(result.get("success", false)), "%s renders in campsite" % camp_type)
	game.world_clock.minute_of_day = 16.0 * 60.0 + 20.0
	game.world_clock.advance_game_minutes(1.0)
	game.player.global_position = base + Vector3(-4.5, 0.4, 0.5)
	game.player.set_physics_process(false)
	var target := base + Vector3(0.0, 0.8, -3.8)
	var showcase_camera := Camera3D.new()
	showcase_camera.name = "CampsiteReportCamera"
	showcase_camera.fov = 52.0
	game.add_child(showcase_camera)
	showcase_camera.global_position = target + Vector3(7.5, 4.8, 7.5)
	showcase_camera.look_at(target, Vector3.UP)
	showcase_camera.current = true
	var legend := Label.new()
	legend.text = "PLACED CAMP  ·  Campfire  ·  Travel Bedroll  ·  Trail Tent"
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", 18)
	legend.add_theme_color_override("font_color", Color("#f4d67b"))
	legend.add_theme_color_override("font_outline_color", Color("#10252a"))
	legend.add_theme_constant_override("outline_size", 7)
	legend.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	legend.position.y = 275
	legend.custom_minimum_size.y = 32
	game.hud.add_child(legend)
	for _frame in range(25):
		await process_frame
	await RenderingServer.frame_post_draw
	var site_path := "user://mythbounds_campsite_026.png"
	_check(root.get_texture().get_image().save_png(site_path) == OK, "placed campsite screenshot saves")
	game.queue_free()
	await process_frame
	state.import_state(previous)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_camping_visual_test.json"))
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_CAMPING_VISUAL_OK menu=%s site=%s" % [ProjectSettings.globalize_path(menu_path), ProjectSettings.globalize_path(site_path)])
		quit(0)
	else:
		print("MYTHBOUNDS_CAMPING_VISUAL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
