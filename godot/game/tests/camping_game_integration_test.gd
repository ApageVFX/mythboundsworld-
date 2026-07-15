extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var state := root.get_node("GameState")
	var previous: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_camping_game_integration.json"
	state.reset_progress()
	state.inventory["campfire_kit"] = 1
	state.inventory["travel_bedroll"] = 1
	state.inventory["trail_tent"] = 1
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for _frame in range(5):
		await process_frame
	_check(InputMap.has_action("camp_menu"), "B camp action is mapped")
	_check(is_instance_valid(game.camp_placement_system) and is_instance_valid(game.camp_menu), "game creates camping runtime and compact menu")
	_check(str(game.camp_placement_system.get_definition("tent").display_name) == "Trail Tent", "runtime camping definition comes from CubeForge data")
	_check(game._open_camp_menu() and paused and game.camp_menu.is_open(), "Camp menu opens as a paused English gameplay screen")
	game.camp_menu.select_type("campfire")
	_check(game.camp_menu.request_primary_action(), "ready Campfire Kit enters world preview")
	_check(game.is_camp_preview_active() and not paused, "world preview resumes camera and movement")
	var preview_position: Vector3 = game.player.global_position + Vector3(0, 0, -3.5)
	preview_position.y = game.chunk_world.get_terrain_height_at_world(preview_position)
	var preview_check: Dictionary = game.camp_placement_system.update_preview({
		"valid": true,
		"position": preview_position,
		"normal": Vector3.UP,
		"terrain_tag": "ground",
		"is_clear": true,
	}, game.player.global_position, state.inventory)
	game.camp_menu.set_preview_feedback(preview_check)
	_check(bool(preview_check.success), "flat nearby ground validates")
	game._confirm_camp_preview()
	_check(game.camp_placement_system.has_active_object("campfire"), "confirmation creates one campfire")
	_check(not state.inventory.has("campfire_kit"), "successful placement consumes its kit exactly once")
	_check(not game.camp_menu.is_open() and not paused, "successful placement returns to gameplay")
	var bedroll_position: Vector3 = game.player.global_position + Vector3(3.5, 0, 0)
	bedroll_position.y = game.chunk_world.get_terrain_height_at_world(bedroll_position)
	var bedroll_result: Dictionary = game.camp_placement_system.place("bedroll", {
		"valid": true,
		"position": bedroll_position,
		"normal": Vector3.UP,
		"terrain_tag": "ground",
		"is_clear": true,
	}, game.player.global_position, state.inventory)
	_check(bool(bedroll_result.success) and not state.inventory.has("travel_bedroll"), "bedroll placement is atomic")
	game.world_clock.minute_of_day = 22.0 * 60.0
	game.player.global_position = bedroll_position
	_check(game.try_interact(game.player), "E interaction starts rest at the bedroll")
	_check(game._resting and game.world_clock.is_resting() and is_equal_approx(game.world_clock.speed_multiplier, 5.0), "rest runs world time at five-times speed")
	game.world_clock.advance_game_minutes(game.world_clock.minutes_until_dawn())
	game._update_resting(0.1)
	_check(not game._resting and not game.world_clock.is_resting() and game.player.is_physics_processing(), "dawn wakes the player and restores controls")
	game._sync_runtime_state(false)
	_check((state.world_state.get("placed_camps", {}) as Dictionary).get("objects", []).size() == 2, "placed campsite is prepared for save")
	var exported: Dictionary = state.export_state()
	game.camp_placement_system.remove_camp_object("campfire")
	game.camp_placement_system.import_state(exported.world_state.placed_camps)
	_check(game.camp_placement_system.has_active_object("campfire") and game.camp_placement_system.has_active_object("bedroll"), "camp objects restore from save state")
	game.queue_free()
	await process_frame
	state.import_state(previous)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_camping_game_integration.json"))
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_CAMPING_GAME_INTEGRATION_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_CAMPING_GAME_INTEGRATION_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
