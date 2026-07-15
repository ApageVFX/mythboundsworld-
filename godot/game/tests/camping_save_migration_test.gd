extends SceneTree

const State = preload("res://scripts/game_state.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := State.new()
	state.save_path = "user://mythbounds_camping_save_test.json"
	root.add_child(state)
	state.import_state({"version": 7, "inventory": {"galaz": 4, "kamien_polny": 3}, "world_state": {"seed": 99}})
	_check(state.world_state.has("world_time") and state.world_state.has("placed_camps") and state.world_state.has("rest_encounters"), "version-seven save gains clock, camp and rest-encounter containers")
	_check(int(state.world_state.world_time.day) == 1 and is_equal_approx(float(state.world_state.world_time.minute_of_day), 480.0), "legacy save starts at the safe morning time")
	var before := state.inventory.duplicate(true)
	_check(not state.consume_items({"galaz": 2, "kamien_polny": 4}, false), "multi-item cost rejects a missing ingredient")
	_check(state.inventory == before, "failed multi-item cost is atomic")
	_check(state.consume_items({"galaz": 2, "kamien_polny": 3}, false), "valid multi-item cost is consumed")
	_check(int(state.inventory.get("galaz", 0)) == 2 and not state.inventory.has("kamien_polny"), "successful cost keeps exact remainders")
	state.world_state.placed_camps = {"campfire": {"type": "campfire", "position": [3.0, 1.0, -2.0]}}
	state.world_state.world_time = {"version": 1, "day": 3, "minute_of_day": 1280.0}
	var exported := state.export_state()
	_check(int(exported.version) == 10 and exported.world_state.has("regional_resources"), "Living Regions milestone writes save version ten with regional resources")
	var restored := State.new()
	root.add_child(restored)
	restored.import_state(exported)
	_check(str(restored.world_state.placed_camps.campfire.type) == "campfire", "camp placement survives state round-trip")
	_check(int(restored.world_state.world_time.day) == 3, "world clock survives state round-trip")
	state.queue_free()
	restored.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path))
	if failures.is_empty():
		print("MYTHBOUNDS_CAMPING_SAVE_MIGRATION_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_CAMPING_SAVE_MIGRATION_FAILED: ", failures)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures.append(message)
		push_error("FAIL: %s" % message)
