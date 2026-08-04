extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var state := root.get_node("GameState")
	var previous_state: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_hud_action_bar_visual_test.json"
	state.reset_progress()
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for _frame in range(18):
		await process_frame
	var output_dir := ProjectSettings.globalize_path("res://../../../../07_Screenshots/hud_action_bar")
	DirAccess.make_dir_recursive_absolute(output_dir)
	var warrior_path := output_dir.path_join("mythbounds_hud_action_bar_warrior.png")
	_check(root.get_texture().get_image().save_png(warrior_path) == OK, "Warrior HUD screenshot saves")
	_check(game.get_node_or_null("HUD") != null and game.get_node("HUD").get_action_bar_slot_count() == 8, "Warrior HUD keeps eight action bar slots")
	state.set_player_class("shaman", "shaman_spirit_caller")
	if is_instance_valid(game.player) and game.player.has_method("reconfigure_class"):
		game.player.reconfigure_class()
	for _frame in range(12):
		await process_frame
	var shaman_path := output_dir.path_join("mythbounds_hud_action_bar_shaman.png")
	_check(root.get_texture().get_image().save_png(shaman_path) == OK, "Shaman HUD screenshot saves")
	game.queue_free()
	await process_frame
	state.import_state(previous_state)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_hud_action_bar_visual_test.json"))
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_HUD_ACTION_BAR_VISUAL_OK warrior=%s shaman=%s" % [warrior_path, shaman_path])
		quit(0)
	else:
		print("MYTHBOUNDS_HUD_ACTION_BAR_VISUAL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
