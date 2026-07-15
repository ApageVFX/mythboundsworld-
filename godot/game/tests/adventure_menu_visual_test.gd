extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game_state := root.get_node("GameState")
	var previous_state: Dictionary = game_state.export_state()
	var previous_save_path: String = game_state.save_path
	var previous_current_scene := current_scene
	game_state.save_path = "user://mythbounds_adventure_menu_visual_test.json"
	game_state.reset_progress()
	var packed_scene: PackedScene = load("res://scenes/main.tscn")
	if packed_scene == null:
		push_error("MYTHBOUNDS_ADVENTURE_MENU_VISUAL_FAILED: main scene")
		quit(1)
		return
	var game := packed_scene.instantiate()
	root.add_child(game)
	current_scene = game
	for _frame in range(10):
		await process_frame
	game.profession_system.gain_skill_xp("first_aid", 30)
	game._open_adventure_menu("professions")
	game.adventure_menu.select_profession("first_aid")
	# The visual harness keeps rendering active while the real game remains paused.
	paused = false
	for _frame in range(20):
		await process_frame
	await RenderingServer.frame_post_draw
	var panel: Rect2 = game.adventure_menu.get_panel_rect()
	_check(panel.position.x >= 0.0 and panel.position.y >= 0.0 and panel.end.x <= 1280.0 and panel.end.y <= 720.0, "adventure menu fits 1280x720")
	_check(game.adventure_menu.get_visible_profession_ids().size() == 6, "all six profession cards are rendered")
	var image := root.get_texture().get_image()
	var screenshot_path := "user://mythbounds_adventure_menu_024.png"
	_check(image.save_png(screenshot_path) == OK, "adventure menu visual evidence saves as PNG")
	game.adventure_menu.close_menu()
	game.queue_free()
	await process_frame
	current_scene = previous_current_scene if is_instance_valid(previous_current_scene) else null
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_ADVENTURE_MENU_VISUAL_OK path=%s" % ProjectSettings.globalize_path(screenshot_path))
		quit(0)
	else:
		print("MYTHBOUNDS_ADVENTURE_MENU_VISUAL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
