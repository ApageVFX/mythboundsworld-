extends SceneTree

const PlaygroundPanelScript = preload("res://scripts/debug/playground_panel.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var state := root.get_node("GameState")
	var previous_state: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_playground_test.json"
	state.reset_progress()
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for _frame in range(5):
		await process_frame
	var panel := PlaygroundPanelScript.new()
	game.add_child(panel)
	panel.bind(game, false)
	await process_frame
	_check(panel.get_action_ids().size() == 21, "playground exposes twenty-one focused test actions")
	_check(panel.get_action_ids().has("capture_screenshot"), "playground includes screenshot evidence action")

	var fog_before: bool = game.world_environment.environment.fog_enabled
	_check("Distance fog" in game.playground_action("toggle_fog"), "fog action returns readable feedback")
	_check(game.world_environment.environment.fog_enabled != fog_before, "fog action changes the live environment")
	game.playground_action("time_night")
	_check(is_equal_approx(game.world_clock.minute_of_day, 1380.0) and game.world_clock.is_night(), "night action updates clock and atmosphere phase")
	_check(game.world_environment.environment.fog_enabled != fog_before, "fog override survives atmosphere refresh")

	_check("Shaman" in game.playground_action("class_shaman"), "class action reports Shaman")
	_check(state.player_class == "shaman" and game.player.get_node_or_null("ShamanAbilities") != null, "Shaman action reconfigures runtime abilities")
	game.playground_action("class_warrior")
	_check(state.player_class == "warrior" and game.player.get_node_or_null("WarriorAbilities") != null, "Warrior action restores runtime abilities")

	var gold_before: int = state.gold
	var tents_before := int(state.inventory.get("trail_tent", 0))
	game.playground_action("starter_kit")
	_check(state.gold == gold_before + 250 and int(state.inventory.get("trail_tent", 0)) == tents_before + 2, "starter kit grants gold and camping supplies")
	game.player.health = 1.0
	game.player.stamina = 0.0
	game.playground_action("full_heal")
	_check(is_equal_approx(game.player.health, game.player.max_health) and is_equal_approx(game.player.stamina, game.player.max_stamina), "full heal restores both resources")

	game.playground_action("teleport_camp")
	_check(game.player.global_position.distance_to(Vector3(-14.0, game.player.global_position.y, -14.0)) < 0.6, "camp teleport places player at the selected test spot")
	game.playground_action("teleport_trailhead")
	_check(game.player.global_position.distance_to(Vector3(game.spawn_point.x, game.player.global_position.y, game.spawn_point.z)) < 0.6, "trailhead teleport returns to the starting area")

	game.playground_action("spawn_slime")
	game.playground_action("spawn_beetle")
	_check(_playground_enemies().size() == 2, "individual spawn actions tag two disposable enemies")
	_check("3-member" in game.playground_action("spawn_patrol"), "patrol action creates a three-member class party")
	_check(_playground_enemies().size() == 5, "all playground enemies remain isolated from normal encounters")

	game.player.invulnerable_time = 0.0
	var health_before: float = game.player.health
	_check("ON" in game.playground_action("toggle_invincibility"), "invincibility action enables cheat state")
	game.player.take_damage(100.0)
	_check(is_equal_approx(game.player.health, health_before), "invincibility prevents incoming damage")
	game.playground_action("toggle_invincibility")
	game.player.invulnerable_time = 0.0
	game.player.take_damage(10.0)
	_check(game.player.health < health_before, "disabling invincibility restores damage")

	_check("Removed 5" in game.playground_action("clear_test_enemies"), "clear action reports only playground enemies")
	for _frame in range(2):
		await process_frame
	_check(_playground_enemies().is_empty(), "clear action removes every tagged test enemy")
	_check("save written" in game.playground_action("save_playground"), "playground save action succeeds")
	_check(FileAccess.file_exists(state.save_path), "playground save exists at its isolated path")

	game.queue_free()
	await process_frame
	state.import_state(previous_state)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_playground_test.json"))
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_PLAYGROUND_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_PLAYGROUND_FAILED: ", failures)
		quit(1)


func _playground_enemies() -> Array[Node]:
	var result: Array[Node] = []
	for value in get_nodes_in_group("enemies"):
		if bool(value.get_meta("playground_spawn", false)):
			result.append(value)
	return result


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
