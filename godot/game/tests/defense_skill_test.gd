extends SceneTree

const State = preload("res://scripts/game_state.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node("KostkaDB")
	var state := State.new()
	state.save_path = "user://cubeforge_defense_skill_test.json"
	state.initialize(database)
	root.add_child(state)

	_check(int(state.get_defense_snapshot().points) == 1, "new saves start with Defense 1")
	_check(is_equal_approx(float(state.defense_reduction_percent()), 0.0), "Defense 1 does not change the existing damage formula")
	state.record_defense_use(24.0, 18.0)
	_check(float(state.get_defense_snapshot().xp) > 0.0, "meaningful incoming damage grants Defense XP")
	var progress_after_hit := float(state.get_defense_snapshot().xp)
	state.record_defense_use(1.0, 1.0)
	_check(is_equal_approx(float(state.get_defense_snapshot().xp), progress_after_hit), "trivial hits cannot farm Defense XP")
	for i in 80:
		state.record_defense_use(36.0, 30.0)
	_check(int(state.get_defense_snapshot().points) > 1, "repeated real hits can increase Defense")
	_check(float(state.get_defense_snapshot().reduction_percent) > 0.0, "higher Defense exposes damage-taken reduction")

	state.defense_skill = {"points": 300, "xp": 999.0}
	state.record_defense_use(100.0, 90.0)
	_check(int(state.get_defense_snapshot().points) == 300 and is_zero_approx(float(state.get_defense_snapshot().xp)), "Defense caps at 300 and clears overflow XP")

	state.defense_skill = {"points": 51, "xp": 3.5}
	var exported := state.export_state()
	_check(int(exported.get("defense_skill", {}).get("points", 0)) == 51, "save export includes Defense progress")
	var restored := State.new()
	restored.initialize(database)
	root.add_child(restored)
	restored.import_state(exported)
	_check(int(restored.get_defense_snapshot().points) == 51 and is_equal_approx(float(restored.get_defense_snapshot().xp), 3.5), "save import restores Defense progress")
	restored.import_state({"version": 1})
	_check(int(restored.get_defense_snapshot().points) == 1, "legacy saves migrate to Defense 1")

	if failures.is_empty():
		print("MYTHBOUNDS_DEFENSE_SKILL_OK checks=10")
		quit(0)
	else:
		print("MYTHBOUNDS_DEFENSE_SKILL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
