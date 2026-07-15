extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var state := root.get_node("GameState")
	var previous_state: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_village_visual_test.json"
	state.reset_progress()
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var encoded: Array = game.settlement_instance_data.world_position
	var center := Vector3(float(encoded[0]), float(encoded[1]), float(encoded[2]))
	game.player.global_position = center + Vector3(0, 0.45, 9.0)
	game.player._camera_rig.rotation.y = 0.0
	game.chunk_world.update_streaming(game.player.global_position, true)
	game.chunk_world.process_pending(9)
	for _frame in range(90):
		await process_frame
	_check(game.world_poi_system.is_loaded(), "visual test streams First Hearth")
	_check(get_nodes_in_group("service_npc").size() == 5, "visual evidence includes four services and quest giver Mira")
	var image := root.get_texture().get_image()
	var village_path := "user://mythbounds_first_hearth_025.png"
	_check(image.save_png(village_path) == OK, "village visual evidence saves as PNG")

	var merchant: Area3D
	for value in get_nodes_in_group("service_npc"):
		if str(value.get("role_id")) == "recipe_merchant":
			merchant = value
			break
	state.gold = 20
	game.player.global_position = merchant.global_position
	_check(game.try_interact(game.player), "visual test opens the recipe merchant menu")
	for _frame in range(8):
		await process_frame
	_check(game.village_service_menu.get_panel_rect().size.x <= 1280 and game.village_service_menu.get_panel_rect().size.y <= 720, "service menu fits 1280x720")
	var menu_image := root.get_texture().get_image()
	var menu_path := "user://mythbounds_village_services_025.png"
	_check(menu_image.save_png(menu_path) == OK, "service menu visual evidence saves as PNG")
	game.queue_free()
	await process_frame
	state.import_state(previous_state)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_village_visual_test.json"))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_VILLAGE_VISUAL_OK village=%s menu=%s" % [ProjectSettings.globalize_path(village_path), ProjectSettings.globalize_path(menu_path)])
		quit(0)
	else:
		print("MYTHBOUNDS_VILLAGE_VISUAL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
