extends SceneTree

const Runs := preload("res://scripts/world/dungeon_run_state.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	var world := {"seed": 70421, "dungeon_runs": {}}
	var forest := {"region_id": "forest_01", "biome_id": "forest", "tier": 2, "seed": 70421}
	var a := Runs.ensure_run(world, "forest_01_dungeon_1", forest, 0)
	var b := Runs.ensure_run(world, "forest_01_dungeon_2", forest, 1)
	_check(int(a.layout_seed) != int(b.layout_seed), "each dungeon receives its own stable layout seed")
	_check(Runs.ensure_run(world, "forest_01_dungeon_1", forest, 0) == a, "ensuring the same run preserves its exact state")
	_check(Runs.mark_spawn_killed(world, "forest_01_dungeon_1", "room_03_enemy_02"), "a living dungeon records a defeated spawn")
	_check(not Runs.mark_spawn_killed(world, "forest_01_dungeon_1", "room_03_enemy_02"), "defeated spawn IDs are idempotent")
	_check(not Runs.can_spawn(world, "forest_01_dungeon_1", "room_03_enemy_02"), "defeated spawn stays absent during the same attempt")
	_check(Runs.leave_run(world, "forest_01_dungeon_1", 4), "leaving stores the current world day")
	var same_day := Runs.enter_run(world, "forest_01_dungeon_1", 4, forest, 0)
	_check((same_day.killed_spawns as Array).size() == 1, "same-day return preserves partial progress")
	var next_day := Runs.enter_run(world, "forest_01_dungeon_1", 5, forest, 0)
	_check((next_day.killed_spawns as Array).is_empty(), "crossing a day boundary restores an unfinished dungeon")
	_check(Runs.can_spawn(world, "forest_01_dungeon_1", "room_03_enemy_02"), "restored population can spawn again")
	Runs.mark_spawn_killed(world, "forest_01_dungeon_1", "boss")
	_check(Runs.mark_cleared(world, "forest_01_dungeon_1"), "boss victory permanently clears the run")
	Runs.leave_run(world, "forest_01_dungeon_1", 5)
	var cleared := Runs.enter_run(world, "forest_01_dungeon_1", 20, forest, 0)
	_check(bool(cleared.cleared) and not Runs.can_spawn(world, "forest_01_dungeon_1", "trash_1"), "cleared dungeon remains empty after many nights")
	_check(not Runs.mark_spawn_killed(world, "forest_01_dungeon_1", "late_spawn"), "cleared dungeon rejects new kill state")
	var serialized := JSON.stringify(world)
	var restored: Variant = JSON.parse_string(serialized)
	var restored_run := Runs.get_run(restored, "forest_01_dungeon_1") if restored is Dictionary else {}
	_check(not restored_run.is_empty() and bool(restored_run.cleared) \
		and int(restored_run.layout_seed) == int(cleared.layout_seed) \
		and (restored_run.killed_spawns as Array).is_empty(), "run state survives a JSON save round-trip")
	_finish()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_DUNGEON_RUN_STATE_OK checks=13")
		quit(0)
	else:
		print("MYTHBOUNDS_DUNGEON_RUN_STATE_FAILED: ", failures)
		quit(1)
