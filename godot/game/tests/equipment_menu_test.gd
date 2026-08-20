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
	var test_save_path := "user://mythbounds_equipment_menu_test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	game_state.save_path = test_save_path
	game_state.reset_progress()
	for item in [
		{"id": "kaptur_zwiadowcy_miry", "count": 1},
		{"id": "pancerz_kamiennego_zuka", "count": 1},
		{"id": "karwasze_runicznego_szlaku", "count": 1},
		{"id": "buty_purrianskiego_tropiciela", "count": 1},
		{"id": "totem_srebrnego_laka", "count": 1},
		{"id": "pierscien_kamiennego_szlaku", "count": 2},
	]:
		game_state.add_item(str(item.id), int(item.count))

	var packed_scene: PackedScene = load("res://scenes/main.tscn")
	_check(packed_scene != null, "main scene loads for equipment menu integration")
	if packed_scene == null:
		_restore(game_state, previous_state, previous_save_path, test_save_path, previous_current_scene)
		_finish()
		return
	var game := packed_scene.instantiate()
	root.add_child(game)
	current_scene = game
	for _frame in range(4):
		await process_frame
	var menu: CanvasLayer = game.equipment_menu
	_check(is_instance_valid(menu) and not menu.is_open(), "equipment controller starts closed")
	_check(menu.get_child_count() == 0, "closed equipment controller does not keep the heavy UI tree")
	game.chunk_world.process_pending(64)
	if is_instance_valid(game.chunk_world):
		game.chunk_world.process_pending(400)
	var baseline_nodes := _count_nodes(game)
	_check(game._open_equipment_menu(), "game controller opens the equipment screen")
	await process_frame
	_check(paused and menu.is_open() and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "opening pauses the world and releases the mouse")
	var panel: Rect2 = menu.get_panel_rect()
	# Patrz komentarz w adventure_menu_test: granica pochodzi z widocznego
	# obszaru, bo window/stretch/scale zmienia baze canvas niezaleznie od okna.
	var canvas: Vector2 = root.get_visible_rect().size
	_check(panel.position.x >= 0.0 and panel.position.y >= 0.0
		and panel.end.x <= canvas.x and panel.end.y <= canvas.y,
		"equipment panel fits the visible canvas (%.0fx%.0f)" % [canvas.x, canvas.y])
	_check((menu.get("_slot_buttons") as Dictionary).size() == 10, "all ten canonical equipment slots are visible")

	_check(menu.select_slot("head"), "head slot can be selected")
	_check("kaptur_zwiadowcy_miry" in menu.get_visible_item_ids(), "slot list contains the owned compatible hood")
	_check(menu.select_item("kaptur_zwiadowcy_miry"), "owned hood can be selected without equipping it")
	var comparison: Dictionary = menu.get_selected_comparison()
	_check(str(game_state.equipped.head).is_empty() and is_equal_approx(float((comparison.deltas as Dictionary).get("armor", 0.0)), 1.0), "empty head slot compares candidate stats against zero")
	_check(menu.request_selected_equip(), "equipment request is emitted for the selected compatible item")
	await process_frame
	await process_frame
	_check(str(game_state.equipped.head) == "kaptur_zwiadowcy_miry", "equip request reaches persistent GameState")
	var live_avatar := game.player.get_node_or_null("PurrianAvatar") as Node3D
	_check(_find_equipped_item(live_avatar, "kaptur_zwiadowcy_miry") != null, "equipped hood appears on the live Purrian")
	_check(menu.request_selected_unequip(), "selected slot can be unequipped")
	await process_frame
	await process_frame
	_check(str(game_state.equipped.head).is_empty() and int(game_state.inventory.get("kaptur_zwiadowcy_miry", 0)) == 1, "unequip clears only the slot and preserves inventory")

	menu.select_slot("ring_1")
	menu.select_item("pierscien_kamiennego_szlaku")
	menu.request_selected_equip()
	await process_frame
	menu.select_slot("ring_2")
	menu.select_item("pierscien_kamiennego_szlaku")
	menu.request_selected_equip()
	await process_frame
	_check(str(game_state.equipped.ring_1) == "pierscien_kamiennego_szlaku" and str(game_state.equipped.ring_2) == "pierscien_kamiennego_szlaku", "two owned ring copies can fill independent ring slots")
	game_state.save_game(game.player.global_position)
	game_state.unequip_slot("ring_2", false, false)
	_check(game_state.load_game() and str(game_state.equipped.ring_2) == "pierscien_kamiennego_szlaku", "save and load restore the exact equipment layout")

	menu.close_menu()
	await process_frame
	await process_frame
	_check(not paused and not menu.is_open(), "closing resumes the world")
	if is_instance_valid(game.chunk_world):
		game.chunk_world.process_pending(400)
	var equipped_closed_nodes := _count_nodes(game)
	_check(menu.get_child_count() == 0 and equipped_closed_nodes <= baseline_nodes + 24, "closing frees the complete menu tree and retains only active wearable nodes")
	for _cycle in range(4):
		game._open_equipment_menu()
		await process_frame
		menu.close_menu()
		await process_frame
		await process_frame
	if is_instance_valid(game.chunk_world):
		game.chunk_world.process_pending(400)
	_check(menu.get_child_count() == 0 and _count_nodes(game) <= equipped_closed_nodes + 5 and not paused, "repeated open-close cycles free the modal tree and keep a stable pause state")
	_send_inventory_key(true)
	await process_frame
	_send_inventory_key(false)
	await process_frame
	_check(menu.is_open() and paused, "mapped I input opens the modal through unhandled input")
	_send_inventory_key(true)
	await process_frame
	_send_inventory_key(false)
	await process_frame
	await process_frame
	_check(not menu.is_open() and not paused, "the same I input closes once without reopening in the same frame")
	game.queue_free()
	await process_frame
	_restore(game_state, previous_state, previous_save_path, test_save_path, previous_current_scene)
	_finish()


func _count_nodes(node: Node) -> int:
	var result := 1
	for child in node.get_children():
		result += _count_nodes(child)
	return result


func _find_equipped_item(node: Node, item_id: String) -> Node:
	if not is_instance_valid(node):
		return null
	if str(node.get_meta("gear_id", node.get_meta("item_id", ""))) == item_id:
		return node
	for child in node.get_children():
		var found := _find_equipped_item(child, item_id)
		if found != null:
			return found
	return null


func _send_inventory_key(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_I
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
		print("MYTHBOUNDS_EQUIPMENT_MENU_OK checks=23")
		quit(0)
	else:
		print("MYTHBOUNDS_EQUIPMENT_MENU_FAILED: ", failures)
		quit(1)
