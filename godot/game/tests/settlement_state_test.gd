extends SceneTree

const State = preload("res://scripts/game_state.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	var state := State.new()
	state.save_path = "user://settlement_state_test.json"
	root.add_child(state)
	var legacy := {
		"version": 6,
		"gold": 21,
		"world_state": {
			"seed": 42,
			"discovered_locations": {"stare_sanktuarium": true},
			"defeated_bosses": {},
		},
	}
	_check(state.import_state(legacy), "version-six save imports")
	_check(state.world_state.get("poi_instances", null) is Dictionary, "migration adds persistent POI instances")
	_check(state.world_state.get("chunk_diffs", null) is Dictionary, "migration adds chunk-diff storage")
	_check(int(state.world_state.get("seed", 0)) == 42 and state.has_discovered_location("stare_sanktuarium"), "migration preserves existing world progress")
	var instance := {
		"settlement_id": "purrian_first_hearth",
		"position": [-24.0, 0.0, 40.0],
		"rotation_quarters": 2,
		"variant_seed": 777,
		"generation_version": 1,
	}
	state.world_state.poi_instances["purrian_first_hearth"] = instance
	var exported := state.export_state()
	_check(int(exported.version) == 10, "settlement persistence survives save version ten")
	var restored := State.new()
	root.add_child(restored)
	_check(restored.import_state(exported), "version-nine save imports")
	_check(restored.world_state.poi_instances.get("purrian_first_hearth", {}) == instance, "settlement variant survives save round trip")
	state.queue_free()
	restored.queue_free()
	_finish()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("SETTLEMENT_STATE_OK")
		quit(0)
	else:
		print("SETTLEMENT_STATE_FAILED: ", failures)
		quit(1)
