extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game_state := root.get_node("GameState")
	var previous_state: Dictionary = game_state.export_state()
	var previous_save_path: String = game_state.save_path
	var test_save_path := "user://cubeforge_dungeon_visual_test.json"
	game_state.save_path = test_save_path
	game_state.reset_progress()
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	root.add_child(game)
	for _frame in range(4):
		await process_frame
	var player: CharacterBody3D = game.player
	_check(is_instance_valid(game.dungeon_root), "visual test builds Zapomniany Gaj")
	player.global_position = game.dungeon_root.to_global(Vector3(0.0, 0.45, -0.8))
	game._on_dungeon_entered(player)
	await process_frame
	var boss: CharacterBody3D = game.dungeon_boss
	_check(is_instance_valid(boss), "visual test awakens the Ancient Guardian")
	if is_instance_valid(boss):
		boss.take_damage(boss.max_health * 0.5, player.global_position)
		boss.target = player
		boss.advance_combat_for_test(0.01)
		_check(boss.get_phase() == 2, "visual evidence shows the phase-two aura")
		_check(not str(boss.get_combat_snapshot().active_telegraph).is_empty(), "visual evidence contains an active readable telegraph")
		boss.set_physics_process(false)
	for _frame in range(90):
		await process_frame
	var image := root.get_texture().get_image()
	var path := "user://cubeforge_zapomniany_gaj_020.png"
	_check(image.save_png(path) == OK, "dungeon visual evidence saves as PNG")
	game.queue_free()
	await process_frame
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("CUBEFORGE_DUNGEON_VISUAL_OK path=%s" % ProjectSettings.globalize_path(path))
		quit(0)
	else:
		print("CUBEFORGE_DUNGEON_VISUAL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
