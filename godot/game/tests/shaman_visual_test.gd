extends SceneTree

var failures: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game_state := root.get_node("GameState")
	var previous_state: Dictionary = game_state.export_state()
	var previous_save_path: String = game_state.save_path
	var test_save_path := "user://cubeforge_shaman_visual_test.json"
	game_state.save_path = test_save_path
	game_state.reset_progress()
	game_state.set_player_class("shaman", "shaman_spirit_caller")
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game_state.equip_item_to_slot("kostur_poczatkujacego", "weapon", false, false)
	await process_frame
	var player := game.get_node_or_null("PurrianPlayer")
	var hud := game.get_node_or_null("HUD")
	var class_menu := game.get_node_or_null("ClassSelectionMenu")
	_check(is_instance_valid(player), "Shaman visual test spawns player")
	_check(is_instance_valid(hud), "Shaman visual test spawns HUD")
	_check(is_instance_valid(class_menu), "Shaman visual test spawns class modal")
	if is_instance_valid(player):
		_check(player.get_node_or_null("ShamanAbilities") != null, "Shaman controller is visible in live tree")
		_check(player.get_node_or_null("ShamanStaff") != null and player.get_node("ShamanStaff").visible, "voxel staff is visible")
	if is_instance_valid(hud):
		hud.call("_refresh_abilities")
		_check(hud.class_resource_bar.visible, "Spirit resource bar is visible")
		_check("Shaman" in hud.level_label.text, "HUD names the active class")
		var ability_lines: PackedStringArray = hud.abilities_label.text.split("\n", false)
		_check(ability_lines.size() == 5, "HUD shows specialization plus four active Shaman slots")
		_check("RMB power" in hud.controls.text and "1–4" in hud.controls.text, "HUD control hint exposes charged RMB and four slots")
	await process_frame
	var gameplay_image := root.get_texture().get_image()
	var gameplay_path := "user://mythbounds_shaman_hud_039.png"
	_check(gameplay_image.save_png(gameplay_path) == OK, "Shaman gameplay evidence saves as PNG")
	if is_instance_valid(game):
		_check(game.call("_open_class_menu"), "class menu opens over the Shaman HUD")
	await process_frame
	await process_frame
	var image := root.get_texture().get_image()
	var path := "user://mythbounds_shaman_class_menu_039.png"
	var save_error := image.save_png(path)
	_check(save_error == OK, "visual evidence saves as PNG")
	if failures.is_empty():
		print("CUBEFORGE_SHAMAN_VISUAL_OK path=%s" % ProjectSettings.globalize_path(path))
		paused = false
		game_state.import_state(previous_state)
		if is_instance_valid(player):
			player.reconfigure_class()
		game_state.save_path = previous_save_path
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
		quit(0)
	else:
		push_error("CUBEFORGE_SHAMAN_VISUAL_FAILED: %s" % failures)
		paused = false
		game_state.import_state(previous_state)
		if is_instance_valid(player):
			player.reconfigure_class()
		game_state.save_path = previous_save_path
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
