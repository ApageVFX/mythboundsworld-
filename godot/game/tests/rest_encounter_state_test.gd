extends SceneTree

const EncounterSystem := preload("res://scripts/camping/rest_encounter_system.gd")

var failures := PackedStringArray()
var checks := 0
var restored_events := 0
var imported_events := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var original := EncounterSystem.new()
	root.add_child(original)
	var requested := [0, 4, 2, 9, 1]
	for index in requested:
		original.resolve_sleep_check(70421, "purrian_meadow", 1.1, "tent", index)
	var saved := original.export_state()
	_check(int(saved.version) == 1 and (saved.checks as Array).size() == requested.size(), "resolved checks export in a versioned payload")
	var sorted_keys := PackedStringArray()
	for record in saved.checks:
		sorted_keys.append(str(record.key))
	var expected_keys := sorted_keys.duplicate()
	expected_keys.sort()
	_check(sorted_keys == expected_keys, "export order is stable regardless of resolution order")

	var restored := EncounterSystem.new()
	root.add_child(restored)
	restored.check_resolved.connect(func(_result: Dictionary) -> void: restored_events += 1)
	restored.state_imported.connect(func(_result: Dictionary) -> void: imported_events += 1)
	var import_result := restored.import_state(saved)
	_check(bool(import_result.success) and int(import_result.imported) == requested.size() and int(import_result.skipped) == 0, "valid saved outcomes import without loss")
	_check(restored.export_state() == saved, "rest encounter state survives an exact save round-trip")
	_check(imported_events == 1 and restored_events == 0, "state import emits synchronization but never re-emits encounter decisions")
	var before_reload_count := restored.get_resolved_count()
	var cached_after_f9 := restored.resolve_sleep_check(70421, "purrian_meadow", 1.1, "trail_tent", 4)
	var original_cached := original.resolve_sleep_check(70421, "purrian_meadow", 1.1, "tent", 4)
	_check(cached_after_f9 == original_cached, "F9-style reload returns the saved outcome instead of rerolling")
	_check(restored.get_resolved_count() == before_reload_count and restored_events == 0, "cached post-load check is neither duplicated nor emitted again")
	var new_result := restored.resolve_sleep_check(70421, "purrian_meadow", 1.1, "tent", 10)
	_check(bool(new_result.success) and restored.get_resolved_count() == before_reload_count + 1 and restored_events == 1, "a genuinely new sleep-check resolves and emits exactly once")

	var duplicate_payload := saved.duplicate(true)
	duplicate_payload.checks = (saved.checks as Array).duplicate(true)
	duplicate_payload.checks.append((saved.checks as Array)[0].duplicate(true))
	var duplicate_target := EncounterSystem.new()
	root.add_child(duplicate_target)
	var duplicate_import := duplicate_target.import_state(duplicate_payload)
	_check(bool(duplicate_import.success) and int(duplicate_import.imported) == requested.size() and int(duplicate_import.skipped) == 1, "duplicate saved key is ignored rather than resolving twice")

	var before_invalid := restored.export_state()
	var invalid_import := restored.import_state({"version": 1, "checks": "broken"})
	_check(not bool(invalid_import.success) and restored.export_state() == before_invalid, "invalid payload preserves previously loaded state")
	var future_import := restored.import_state({"version": 99, "checks": []})
	_check(str(future_import.reason) == "unsupported_version" and restored.export_state() == before_invalid, "unsupported future version preserves current state")
	var tampered := saved.duplicate(true)
	tampered.checks = (saved.checks as Array).duplicate(true)
	tampered.checks[0] = (tampered.checks[0] as Dictionary).duplicate(true)
	tampered.checks[0].outcome = "patrol" if str(tampered.checks[0].outcome) != "patrol" else "none"
	var tamper_target := EncounterSystem.new()
	root.add_child(tamper_target)
	var tamper_import := tamper_target.import_state(tampered)
	_check(int(tamper_import.skipped) == 1 and int(tamper_import.imported) == requested.size() - 1, "outcome inconsistent with deterministic inputs is rejected during import")

	original.queue_free()
	restored.queue_free()
	duplicate_target.queue_free()
	tamper_target.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_REST_ENCOUNTER_STATE_OK checks=%d" % checks)
		quit(0)
	else:
		print("MYTHBOUNDS_REST_ENCOUNTER_STATE_FAILED checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
