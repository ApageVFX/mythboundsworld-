extends SceneTree

var failures := PackedStringArray()
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := root.get_node("GameState")
	var previous_state: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_rest_encounter_integration_test.json"
	state.reset_progress()
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	_check(is_instance_valid(game.rest_encounter_system), "game creates the deterministic rest encounter resolver")
	_check(not game.rest_encounter_system.is_processing(), "encounter resolver adds no idle frame work")
	var animal_definition: Dictionary = game._rest_encounter_definition("animal", "purrian_meadow")
	var patrol_definition: Dictionary = game._rest_encounter_definition("patrol", "purrian_meadow")
	_check(str(animal_definition.get("id", "")) == "meadow_animal_wakeup", "animal wake-up is selected from CubeForge biome data")
	_check(str(patrol_definition.get("id", "")) == "wandering_class_patrol", "class patrol is selected from CubeForge biome data")

	var existing_encounter_count := get_nodes_in_group("rest_encounter_enemy").size()
	game._spawn_rest_encounter({"outcome": "animal", "encounter_seed": 1701}, animal_definition)
	await process_frame
	var encounter_nodes := get_nodes_in_group("rest_encounter_enemy")
	_check(encounter_nodes.size() == existing_encounter_count + 1, "animal outcome spawns exactly the authored party size")
	var animal: Node = encounter_nodes.back()
	_check(animal.has_method("get_enemy_id") and str(animal.call("get_enemy_id")) == "kamienny_zuk", "animal outcome resolves its creature pool")
	animal.queue_free()
	await process_frame

	game._spawn_rest_encounter({"outcome": "patrol", "encounter_seed": 2702}, patrol_definition)
	await process_frame
	var patrol_nodes := get_nodes_in_group("class_patrol_enemy")
	_check(patrol_nodes.size() == 3, "patrol outcome spawns exactly three class enemies")
	var patrol_classes := PackedStringArray()
	var patrol_roles := PackedStringArray()
	var draw_budget_ok := true
	for value in patrol_nodes:
		patrol_classes.append(str(value.get("class_id")))
		patrol_roles.append(str(value.get("tactical_role")))
		draw_budget_ok = draw_budget_ok and int(value.get_runtime_snapshot().draw_groups) <= 6
	_check(patrol_classes == PackedStringArray(["warrior", "hunter", "mage"]), "runtime patrol follows the three-class data pool")
	_check(patrol_roles == PackedStringArray(["vanguard", "skirmisher", "artillery"]), "runtime patrol applies the authored tactical roles")
	_check(draw_budget_ok, "each patrol member stays within six MultiMesh groups")
	var tactic_nodes := get_nodes_in_group("patrol_tactics_controller")
	_check(tactic_nodes.size() == 1, "one lightweight coordinator controls the whole patrol")
	var tactic_snapshot: Dictionary = tactic_nodes[0].get_runtime_snapshot()
	_check(str(tactic_snapshot.mode) == "engage" and int(tactic_snapshot.member_count) == 3, "coordinator engages with the complete formation")
	_check(patrol_nodes.all(func(value: Node) -> bool: return value.target == game.player), "all three members receive the same player focus target")

	game.world_clock.day = 1
	game.world_clock.minute_of_day = 22.0 * 60.0
	_check(game._begin_rest("bedroll"), "bedroll starts a real night rest")
	game._rest_elapsed_seconds = 20.0
	var interrupted: bool = game._handle_rest_encounter_result({"outcome": "patrol", "interrupted": true, "encounter_seed": 3703}, patrol_definition)
	_check(interrupted and not game._resting, "authored patrol result interrupts sleep")
	_check(game.player.is_physics_processing() and not game.world_clock.is_resting(), "wake-up restores player control and normal time")

	var resolved: Dictionary = game.rest_encounter_system.resolve_sleep_check(70421, "purrian_meadow", 1.0, "bedroll", 77)
	game._sync_runtime_state(false)
	var saved_checks: Array = state.world_state.get("rest_encounters", {}).get("checks", [])
	_check(bool(resolved.get("success", false)) and saved_checks.size() == 1, "resolved sleep check is prepared for save v9")
	var exported_rest: Dictionary = state.world_state.rest_encounters.duplicate(true)
	game.rest_encounter_system.clear_state()
	game.rest_encounter_system.import_state(exported_rest)
	var repeated: Dictionary = game.rest_encounter_system.resolve_sleep_check(70421, "purrian_meadow", 1.0, "bedroll", 77)
	_check(repeated == resolved and game.rest_encounter_system.get_resolved_count() == 1, "F9-style import returns the cached encounter without reroll")

	for value in get_nodes_in_group("rest_encounter_enemy"):
		if is_instance_valid(value):
			value.queue_free()
	game.queue_free()
	await process_frame
	state.import_state(previous_state)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_rest_encounter_integration_test.json"))
	if failures.is_empty():
		print("MYTHBOUNDS_REST_ENCOUNTER_GAME_OK checks=%d" % checks)
		quit(0)
	else:
		push_error("MYTHBOUNDS_REST_ENCOUNTER_GAME_FAILED: %s" % failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
