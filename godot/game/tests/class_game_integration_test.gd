extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := root.get_node("GameState")
	var previous_state: Dictionary = game_state.export_state()
	var previous_save_path: String = game_state.save_path
	var test_save_path := "user://cubeforge_class_game_integration_test.json"
	game_state.save_path = test_save_path
	game_state.reset_progress()
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	if game.get_script() == null:
		push_error("FAIL: main game script did not compile")
		quit(1)
		return

	var menu: CanvasLayer = game.class_menu
	_check(is_instance_valid(menu), "game creates the class selection modal")
	_check(InputMap.has_action("class_menu"), "project maps the class menu action")
	_check(menu.layer > game.hud.layer and menu.process_mode == Node.PROCESS_MODE_WHEN_PAUSED, "modal stays above HUD and processes while paused")
	_check(game._open_class_menu(), "class action controller accepts a valid open request")
	_check(paused and menu.is_open(), "class action opens the modal and pauses gameplay")
	_check(not game._open_class_menu(), "class modal cannot reopen while the tree is paused")
	_check(menu.select_class("shaman") and menu.select_specialization("shaman_storm_weaver"), "modal exposes the Shaman path")
	_check(menu.confirm_selection(), "class selection confirms through the game controller")
	_check(not paused and not menu.is_open(), "confirmation closes the modal and resumes gameplay")
	_check(game_state.player_class == "shaman" and game_state.specialization == "shaman_storm_weaver", "confirmed selection reaches persistent game state")
	_check(game.player.ability_controller.name == "ShamanAbilities", "selection reconfigures the live player controller")

	var shaman_runtime_state: Dictionary = game_state.export_state()
	game_state.set_player_class("warrior", "warrior_blademaster")
	game_state.import_state(shaman_runtime_state)
	Input.action_press("quick_load")
	game._process(0.0)
	Input.action_release("quick_load")
	_check(game_state.player_class == "warrior", "quick load restores the class stored on disk")
	_check(game.player.ability_controller.get_script() == load("res://scripts/warrior_abilities.gd"), "quick load rebuilds the live player controller")

	var station: Node3D = game.crafting_stations[0]
	_check(game.crafting_menu.open_for_station(station.get_summary()), "crafting menu can be opened for conflict test")
	_check(not game._open_class_menu(), "class modal is blocked while crafting is open")
	game.crafting_menu.close_menu()
	_check(game._open_class_menu(), "class modal can reopen after crafting closes")
	menu.hide_menu(true)
	_check(not paused and not menu.is_open(), "cancelling the modal restores gameplay")

	game.queue_free()
	await process_frame
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("CUBEFORGE_CLASS_GAME_INTEGRATION_OK")
		quit(0)
	else:
		print("CUBEFORGE_CLASS_GAME_INTEGRATION_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
