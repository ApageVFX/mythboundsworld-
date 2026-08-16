extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := root.get_node("GameState")
	var previous_state: Dictionary = game_state.export_state()
	var previous_save_path: String = game_state.save_path
	var test_save_path := "user://cubeforge_dungeon_runtime_test.json"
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

	_check(is_instance_valid(game.dungeon_root), "main scene builds the first dungeon")
	_check(game.dungeon_root.get_meta("dungeon_id", "") == "zapomniany_gaj", "dungeon exposes its stable location ID")
	_check(_count_nodes(game.dungeon_root) <= 125, "integrated enclosed dungeon stays within the merged-collision node budget")
	_check(not is_instance_valid(game.dungeon_boss), "boss remains lazy before discovery")

	game._on_dungeon_entered(game.player)
	_check(game_state.has_discovered_location("zapomniany_gaj"), "entering the gate records discovery")
	_check(is_instance_valid(game.dungeon_boss), "first entry awakens the dungeon boss")
	var first_boss: CharacterBody3D = game.dungeon_boss
	var boss_marker := game.dungeon_root.get_node("BossSpawn") as Marker3D
	_check(first_boss.spawn_position.is_equal_approx(boss_marker.global_position), "boss leash origin matches the arena marker")
	game._on_dungeon_entered(game.player)
	_check(game.dungeon_boss == first_boss and get_nodes_in_group("dungeon_bosses").size() == 1, "re-entering never duplicates the boss")
	_check(game.hud.boss == first_boss, "HUD binds to the active boss")
	var before_victory: Dictionary = game_state.export_state()

	first_boss.take_damage(first_boss.max_health * 0.5, game.player.global_position)
	_check(first_boss.get_phase() == 2 and "phase 2" in game.hud.boss_label.text, "phase transition updates the boss HUD label")
	game_state.import_state(before_victory)
	game._reconcile_dungeon_from_state(true)
	_check(game.dungeon_boss != first_boss and is_equal_approx(float(game.dungeon_boss.health), float(game.dungeon_boss.max_health)) and game.dungeon_boss.get_phase() == 1 and "phase 1" in game.hud.boss_label.text, "quick-load refreshes the living boss and HUD to the complete saved encounter state")
	first_boss = game.dungeon_boss
	game.player.global_position = first_boss.global_position + Vector3(0.0, 0.0, 3.0)
	first_boss.target = game.player
	first_boss.advance_combat_for_test(0.01)
	_check(game.hud.boss_panel.visible, "first telegraphed boss attack reveals the HUD without requiring player damage")
	var gold_before_victory: int = int(game_state.gold)
	first_boss.take_damage(25.0, game.player.global_position)
	_check(game.hud.boss_health_bar.value < game.hud.boss_health_bar.max_value, "boss damage updates the HUD health bar")
	first_boss.take_damage(99999.0, game.player.global_position)
	_check(game_state.is_boss_defeated("pradawny_straznik"), "lethal damage records the unique victory")
	_check(int(game_state.inventory.get("rdzen_straznika", 0)) == 1 and game_state.gold == gold_before_victory + 40, "victory grants exactly one relic and boss gold")
	_check(not game.hud.boss_panel.visible, "boss HUD hides after victory")
	var victory_state: Dictionary = game_state.export_state()
	await process_frame
	_check(get_nodes_in_group("dungeon_bosses").is_empty(), "boss does not leave a live runtime node after defeat")
	_check(not game._spawn_dungeon_boss_if_needed(), "completed encounter cannot respawn")

	game_state.import_state(before_victory)
	game._reconcile_dungeon_from_state()
	_check(is_instance_valid(game.dungeon_boss) and get_nodes_in_group("dungeon_bosses").size() == 1, "loading a pre-victory save restores one full boss")
	game_state.import_state(victory_state)
	game._reconcile_dungeon_from_state()
	_check(not is_instance_valid(game.dungeon_boss), "loading a victory save removes the restored boss")

	game.queue_free()
	await process_frame
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("CUBEFORGE_DUNGEON_RUNTIME_OK checks=20")
		quit(0)
	else:
		print("CUBEFORGE_DUNGEON_RUNTIME_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total
