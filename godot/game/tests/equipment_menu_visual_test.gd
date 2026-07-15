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
	var test_save_path := "user://mythbounds_equipment_menu_visual_test.json"
	game_state.save_path = test_save_path
	game_state.reset_progress()
	for item_id in ["kaptur_zwiadowcy_miry", "pancerz_kamiennego_zuka", "karwasze_runicznego_szlaku", "nogawice_zielonego_szlaku", "buty_purrianskiego_tropiciela", "totem_srebrnego_laka", "pierscien_kamiennego_szlaku", "amulet_straznika_gaju"]:
		game_state.add_item(item_id, 2 if item_id == "pierscien_kamiennego_szlaku" else 1)
	var packed_scene: PackedScene = load("res://scenes/main.tscn")
	if packed_scene == null:
		push_error("MYTHBOUNDS_EQUIPMENT_MENU_VISUAL_FAILED: main scene")
		quit(1)
		return
	var game := packed_scene.instantiate()
	root.add_child(game)
	current_scene = game
	for _frame in range(8):
		await process_frame
	game_state.equip_item_to_slot("kaptur_zwiadowcy_miry", "head", false, false)
	game_state.equip_item_to_slot("pancerz_kamiennego_zuka", "chest", false, false)
	game_state.equip_item_to_slot("karwasze_runicznego_szlaku", "hands", false, false)
	game_state.equip_item_to_slot("nogawice_zielonego_szlaku", "legs", false, false)
	game_state.equip_item_to_slot("buty_purrianskiego_tropiciela", "feet", false, false)
	game_state.equip_item_to_slot("totem_srebrnego_laka", "off_hand", false, false)
	game_state.equip_item_to_slot("amulet_straznika_gaju", "amulet", false, false)
	game._open_equipment_menu()
	var menu: CanvasLayer = game.equipment_menu
	menu.select_slot("legs")
	menu.select_item("nogawice_zielonego_szlaku")
	for _frame in range(30):
		await process_frame
	await RenderingServer.frame_post_draw
	var panel: Rect2 = menu.get_panel_rect()
	_check(panel.position.x >= 0.0 and panel.position.y >= 0.0 and panel.end.x <= 1280.0 and panel.end.y <= 720.0, "equipment screen fits 1280x720")
	_check(menu.get_preview_node_count() > 10, "3D preview contains the equipped Purrian and wearable modules")
	var image := root.get_texture().get_image()
	var screenshot_path := "user://mythbounds_equipment_screen_023.png"
	_check(image.save_png(screenshot_path) == OK, "equipment screen visual evidence saves as PNG")
	menu.close_menu()
	game.queue_free()
	await process_frame
	current_scene = previous_current_scene if is_instance_valid(previous_current_scene) else null
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_EQUIPMENT_MENU_VISUAL_OK path=%s" % ProjectSettings.globalize_path(screenshot_path))
		quit(0)
	else:
		print("MYTHBOUNDS_EQUIPMENT_MENU_VISUAL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
