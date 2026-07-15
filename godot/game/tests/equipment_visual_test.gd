extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1366, 768)
	var game_state := root.get_node("GameState")
	var previous_state: Dictionary = game_state.export_state()
	var previous_save_path: String = game_state.save_path
	var test_save_path := "user://cubeforge_equipment_visual_test.json"
	game_state.save_path = test_save_path
	game_state.reset_progress()
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	root.add_child(game)
	for _frame in range(5):
		await process_frame
	var player: CharacterBody3D = game.player
	var hud: CanvasLayer = game.hud
	game_state.add_item("amulet_straznika_gaju", 1)
	await process_frame
	_check(is_instance_valid(player.get_node_or_null("GuardianAmulet")) and player.get_node("GuardianAmulet").visible, "guardian amulet is visible on the live Purrian")
	hud.inventory_panel.visible = true
	hud.refresh()
	_check("Grove Guardian Amulet" in hud.inventory_label.text, "open inventory identifies the equipped amulet")
	_check("Armor" in hud.inventory_label.text and "Class Power" in hud.inventory_label.text, "open inventory shows live equipment statistics")
	for _frame in range(90):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "user://cubeforge_guardian_amulet_021.png"
	_check(image.save_png(path) == OK, "equipment visual evidence saves as PNG")
	game.queue_free()
	await process_frame
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("CUBEFORGE_EQUIPMENT_VISUAL_OK path=%s" % ProjectSettings.globalize_path(path))
		quit(0)
	else:
		print("CUBEFORGE_EQUIPMENT_VISUAL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
