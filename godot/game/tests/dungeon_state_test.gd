extends SceneTree

const State = preload("res://scripts/game_state.gd")

var failures := PackedStringArray()
var boss_events := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var test_path := "user://cubeforge_dungeon_state_test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	var state := State.new()
	state.save_path = test_path
	root.add_child(state)
	state.boss_defeated.connect(func(boss_id: String) -> void: boss_events.append(boss_id))
	var starting_gold: int = int(state.gold)

	_check(not state.is_boss_defeated("pradawny_straznik"), "new save starts with the dungeon boss alive")
	_check(state.complete_unique_encounter("pradawny_straznik", 180, [{"item_id": "rdzen_straznika", "count": 1}], 40), "first boss victory is accepted")
	_check(state.is_boss_defeated("pradawny_straznik"), "boss victory becomes queryable")
	_check(boss_events == PackedStringArray(["pradawny_straznik"]), "boss victory emits exactly one stable event")
	_check(state.xp == 80 and state.level == 2 and state.gold == starting_gold + 40 and int(state.inventory.get("rdzen_straznika", 0)) == 1, "victory atomically grants XP, gold and the unique relic")
	_check(not state.complete_unique_encounter("pradawny_straznik", 180, [{"item_id": "rdzen_straznika", "count": 1}], 40), "duplicate boss victory is idempotent")
	_check(boss_events.size() == 1 and int(state.inventory.get("rdzen_straznika", 0)) == 1 and state.level == 2 and state.xp == 80 and state.gold == starting_gold + 40, "duplicate victory emits no event and duplicates no reward")

	var payload := state.export_state()
	_check(int(payload.get("version", 0)) == State.SAVE_VERSION, "dungeon progress uses the current save version")
	var restored := State.new()
	restored.save_path = test_path
	root.add_child(restored)
	_check(restored.import_state(payload), "dungeon progress imports")
	_check(restored.is_boss_defeated("pradawny_straznik"), "import preserves the one-time boss victory")

	var legacy := {"version": 4, "world_state": {"seed": 9, "discovered_locations": {"stare_sanktuarium": true}}}
	_check(restored.import_state(legacy), "version-four save migrates")
	_check(not restored.is_boss_defeated("pradawny_straznik"), "legacy save receives an empty defeated-boss collection")
	_check(restored.has_discovered_location("stare_sanktuarium"), "dungeon migration preserves older world progress")
	restored.mark_boss_defeated("pradawny_straznik")
	restored.reset_progress()
	_check(not restored.is_boss_defeated("pradawny_straznik"), "new game resets dungeon completion")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	if failures.is_empty():
		print("CUBEFORGE_DUNGEON_STATE_OK checks=14")
		quit(0)
	else:
		print("CUBEFORGE_DUNGEON_STATE_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
