extends SceneTree

const State = preload("res://scripts/game_state.gd")

var failures := PackedStringArray()
var class_events: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var test_path := "user://cubeforge_class_state_test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	var state := State.new()
	state.save_path = test_path
	root.add_child(state)
	state.player_class_changed.connect(func(class_id: String, specialization_id: String) -> void:
		class_events.append({"class": class_id, "specialization": specialization_id})
	)

	_check(state.player_class == "warrior", "new state defaults to warrior")
	_check(state.specialization == "warrior_blademaster", "warrior receives its canonical default specialization")
	_check(state.set_player_class("shaman"), "supported shaman class can be selected")
	_check(state.player_class == "shaman" and state.specialization == "shaman_spirit_caller", "shaman selection assigns a shaman specialization")
	_check(class_events.size() == 1 and str(class_events[0].class) == "shaman", "class transition emits one descriptive signal")
	_check(state.set_player_class("shaman", "shaman_storm_weaver") and state.specialization == "shaman_storm_weaver", "supported specialization can be selected with its class")
	var before_invalid := state.export_state()
	var events_before_invalid := class_events.size()
	_check(not state.set_player_class("mage") and not state.set_player_class("shaman", "warrior_guardian"), "unsupported class and foreign specialization are rejected")
	_check(state.export_state() == before_invalid and class_events.size() == events_before_invalid, "rejected selection leaves state and signals unchanged")

	state.level = 7
	state.player_position = Vector3(3.0, 2.0, -4.0)
	_check(state.save_game(state.player_position), "class-aware state saves to disk")
	var saved_json: Variant = JSON.parse_string(FileAccess.get_file_as_string(test_path))
	_check(saved_json is Dictionary and int(saved_json.get("version", 0)) == State.SAVE_VERSION, "save uses current version")
	_check(str(saved_json.get("player_class", "")) == "shaman", "save explicitly stores selected class")

	var restored := State.new()
	restored.save_path = test_path
	root.add_child(restored)
	_check(restored.load_game(), "saved class state loads from disk")
	_check(restored.player_class == "shaman" and restored.specialization == "shaman_storm_weaver", "load restores a valid class and specialization pair")
	_check(restored.level == 7 and restored.player_position == Vector3(3.0, 2.0, -4.0), "class migration does not lose unrelated progress")

	var legacy_warrior := {
		"version": 3,
		"level": 11,
		"gold": 47,
		"inventory": {"stary_miecz": 1},
		"specialization": "warrior_guardian",
		"player_position": [8.0, 1.0, 5.0],
	}
	_write_json(test_path, legacy_warrior)
	_check(restored.load_game(), "version-three save remains loadable")
	_check(restored.player_class == "warrior" and restored.specialization == "warrior_guardian", "legacy warrior specialization infers and preserves its class")
	_check(restored.level == 11 and restored.gold == 47 and int(restored.inventory.get("stary_miecz", 0)) == 1, "legacy migration preserves existing progress")

	var legacy_shaman := legacy_warrior.duplicate(true)
	legacy_shaman["specialization"] = "shaman_storm_weaver"
	restored.import_state(legacy_shaman)
	_check(restored.player_class == "shaman" and restored.specialization == "shaman_storm_weaver", "legacy shaman specialization infers its class")
	restored.reset_progress()
	_check(restored.player_class == "warrior" and restored.specialization == "warrior_blademaster", "reset restores canonical warrior class state")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	if failures.is_empty():
		print("CUBEFORGE_CLASS_STATE_OK")
		quit(0)
	else:
		print("CUBEFORGE_CLASS_STATE_FAILED: ", failures)
		quit(1)


func _write_json(path: String, payload: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(payload))


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
