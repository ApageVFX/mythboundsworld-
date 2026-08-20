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
	var test_save_path := "user://mythbounds_adventure_menu_test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	game_state.save_path = test_save_path
	game_state.reset_progress()
	var packed_scene: PackedScene = load("res://scenes/main.tscn")
	_check(packed_scene != null, "main scene loads for adventure menu integration")
	if packed_scene == null:
		_restore(game_state, previous_state, previous_save_path, test_save_path, previous_current_scene)
		_finish()
		return
	var game := packed_scene.instantiate()
	root.add_child(game)
	current_scene = game
	for _frame in range(4):
		await process_frame
	var menu: CanvasLayer = game.adventure_menu
	var professions: Node = game.profession_system
	_check(is_instance_valid(menu) and not menu.is_open(), "adventure controller starts closed")
	_check(InputMap.has_action("professions_menu"), "project maps the professions menu action")
	_check(menu.get_child_count() == 0, "closed controller keeps no heavy UI tree")
	game.chunk_world.process_pending(64)
	# Streaming przy promieniu 8 buduje chunki jeszcze w trakcie testu —
	# domykamy go przed pomiarem, bo kontrakt dotyczy wyciekow UI.
	if is_instance_valid(game.chunk_world):
		game.chunk_world.process_pending(400)
	var baseline_nodes := _count_nodes(game)
	_check(game._open_adventure_menu("professions"), "game controller opens the professions page")
	await process_frame
	_check(paused and menu.is_open() and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "opening pauses the world and releases the mouse")
	var panel: Rect2 = menu.get_panel_rect()
	# Granice bierzemy z rzeczywistego obszaru rysowania, nie ze stalej 1280x720.
	# Po wprowadzeniu window/stretch/scale baza w jednostkach canvas jest wieksza
	# od rozmiaru okna, wiec zaszyta liczba przestala opisywac ekran. Regula sie
	# nie zmienia - panel ma sie miescic w widocznym obszarze - zmienia sie tylko
	# sposob, w jaki ten obszar poznajemy.
	var canvas: Vector2 = root.get_visible_rect().size
	_check(panel.position.x >= 0.0 and panel.position.y >= 0.0
		and panel.end.x <= canvas.x and panel.end.y <= canvas.y,
		"panel fits the visible canvas (%.0fx%.0f)" % [canvas.x, canvas.y])
	_check(menu.get_visible_profession_ids() == PackedStringArray(["mining", "herbalism", "fishing", "first_aid", "alchemy", "blacksmithing"]), "menu exposes six professions in a stable player-facing order")
	var first_aid: Dictionary = menu.get_selected_profession_snapshot()
	_check(str(first_aid.id) == "first_aid" and str(first_aid.display_name) == "First Aid", "First Aid is the default English profession")
	_check(str(first_aid.display_role) == "Secondary" and int(first_aid.max_level) == 100, "First Aid exposes the canonical category and skill cap")
	_check(int(first_aid.level) == 1 and int(first_aid.xp) == 0 and int(first_aid.xp_to_next) == 100, "profession detail shows current progression")
	_check((first_aid.future_unlocks as Array).any(func(entry: Dictionary) -> bool: return str(entry.id) == "prosty_bandaz"), "First Aid detail contains its bandage recipe")
	_check(not menu.select_profession("tailoring") and menu.select_profession("mining"), "selection rejects non-canonical professions and accepts Mining")
	_check(menu.select_tab("character") and menu.get_selected_tab() == "character", "Character tab is available inside the same journal")
	_check(menu.select_tab("professions") and menu.select_profession("first_aid"), "Professions tab can restore the First Aid detail")
	var inventory_before: Dictionary = game_state.inventory.duplicate(true)
	professions.gain_skill_xp("first_aid", 30)
	await process_frame
	var progressed: Dictionary = menu.get_selected_profession_snapshot()
	_check(int(progressed.xp) == 30 and int(progressed.total_xp) == 30, "open menu reacts to live profession XP")
	_check(game_state.inventory == inventory_before, "read-only journal never crafts remotely or mutates inventory")
	menu.equipment_requested.emit()
	await process_frame
	_check(not menu.is_open() and game.equipment_menu.is_open() and paused, "Equipment tab atomically switches to the existing equipment screen")
	game.equipment_menu.close_menu()
	await process_frame
	_check(not paused, "closing the switched equipment screen resumes gameplay")
	for _cycle in range(3):
		game._open_adventure_menu("professions")
		await process_frame
		menu.close_menu()
		await process_frame
		await process_frame
	if is_instance_valid(game.chunk_world):
		game.chunk_world.process_pending(400)
	_check(menu.get_child_count() == 0 and _count_nodes(game) <= baseline_nodes + 5, "repeated open-close cycles release the lazy UI tree")
	_send_professions_key(true)
	await process_frame
	_send_professions_key(false)
	await process_frame
	_check(menu.is_open() and paused, "mapped P input opens the journal")
	_send_professions_key(true)
	await process_frame
	_send_professions_key(false)
	await process_frame
	await process_frame
	_check(not menu.is_open() and not paused, "the same P input closes the journal once")
	game.queue_free()
	await process_frame
	_restore(game_state, previous_state, previous_save_path, test_save_path, previous_current_scene)
	_finish()


func _count_nodes(node: Node) -> int:
	var result := 1
	for child in node.get_children():
		result += _count_nodes(child)
	return result


func _send_professions_key(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_P
	event.pressed = pressed
	Input.parse_input_event(event)


func _restore(game_state: Node, previous_state: Dictionary, previous_save_path: String, test_save_path: String, previous_current_scene: Node) -> void:
	current_scene = previous_current_scene if is_instance_valid(previous_current_scene) else null
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_ADVENTURE_MENU_OK checks=21")
		quit(0)
	else:
		print("MYTHBOUNDS_ADVENTURE_MENU_FAILED: ", failures)
		quit(1)
