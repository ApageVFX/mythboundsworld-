extends SceneTree

const EncounterSystem := preload("res://scripts/camping/rest_encounter_system.gd")

var failures := PackedStringArray()
var checks := 0
var resolved_events := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var first := EncounterSystem.new()
	var second := EncounterSystem.new()
	root.add_child(first)
	root.add_child(second)
	first.check_resolved.connect(func(_result: Dictionary) -> void: resolved_events += 1)
	await process_frame
	_check(not first.is_processing() and first.get_child_count() == 0, "encounter resolver has no frame work or spawned scene actors")
	_check(str(first.resolve_sleep_check(1, "", 1.0, "bedroll", 0).reason) == "invalid_biome", "empty biome is rejected")
	_check(str(first.resolve_sleep_check(1, "forest", -1.0, "bedroll", 0).reason) == "invalid_risk_multiplier", "negative risk multiplier is rejected")
	_check(str(first.resolve_sleep_check(1, "forest", 1.0, "castle", 0).reason) == "unknown_camp_type", "unknown camp type is rejected")
	_check(str(first.resolve_sleep_check(1, "forest", 1.0, "bedroll", -1).reason) == "invalid_sleep_check_index", "negative sleep-check index is rejected")

	var result_a := first.resolve_sleep_check(70421, "purrian_meadow", 1.15, "bedroll", 7)
	var result_b := second.resolve_sleep_check(70421, "purrian_meadow", 1.15, "bedroll", 7)
	_check(result_a == result_b, "separate systems resolve identical input to an identical result")
	_check(str(result_a.outcome) in EncounterSystem.OUTCOMES and int(result_a.encounter_seed) >= 0, "result contains a supported outcome and deterministic encounter seed")
	var repeated := first.resolve_sleep_check(70421, "purrian_meadow", 1.15, "travel_bedroll", 7)
	_check(repeated == result_a, "camp item alias resolves to the same canonical cached check")
	_check(first.get_resolved_count() == 1 and resolved_events == 1, "repeating one check neither duplicates state nor emits twice")
	_check(first.has_resolved_check(70421, "PURRIAN_MEADOW", 1.15, "bedroll", 7), "resolved lookup canonicalizes biome casing")
	_check(first.get_result_by_key(str(result_a.key)) == result_a, "stable key retrieves the exact cached result")

	var outcome_set: Dictionary = {}
	var sweep := EncounterSystem.new()
	root.add_child(sweep)
	for index in range(512):
		var outcome := str(sweep.resolve_sleep_check(99173, "deep_forest", 1.45, "bedroll", index).outcome)
		outcome_set[outcome] = true
	_check(outcome_set.has("none") and outcome_set.has("animal") and outcome_set.has("patrol"), "deterministic sequence can produce none, animal and patrol outcomes")

	var risk_system := EncounterSystem.new()
	root.add_child(risk_system)
	var found_bedroll_only := false
	var tent_never_less_safe := true
	for index in range(512):
		var bedroll := risk_system.resolve_sleep_check(448811, "wild_forest", 1.0, "bedroll", index)
		var tent := risk_system.resolve_sleep_check(448811, "wild_forest", 1.0, "trail_tent", index)
		tent_never_less_safe = tent_never_less_safe and is_equal_approx(float(bedroll.interruption_roll), float(tent.interruption_roll))
		tent_never_less_safe = tent_never_less_safe and float(tent.interruption_chance) < float(bedroll.interruption_chance)
		tent_never_less_safe = tent_never_less_safe and not (bool(tent.interrupted) and not bool(bedroll.interrupted))
		if bool(bedroll.interrupted) and not bool(tent.interrupted):
			found_bedroll_only = true
	_check(tent_never_less_safe, "tent lowers only the threshold and can never be riskier than a bedroll for the same check")
	_check(found_bedroll_only, "deterministic sample contains a check prevented by the tent risk reduction")
	var low_risk := risk_system.resolve_sleep_check(137, "meadow", 0.5, "campfire", 800)
	var high_risk := risk_system.resolve_sleep_check(137, "meadow", 2.0, "campfire", 800)
	_check(is_equal_approx(float(low_risk.interruption_roll), float(high_risk.interruption_roll)) and float(high_risk.interruption_chance) > float(low_risk.interruption_chance), "biome risk moves a stable roll threshold instead of rerolling")
	_check(risk_system.get_child_count() == 0 and sweep.get_child_count() == 0, "large deterministic sweeps still create no spawn nodes")

	first.queue_free()
	second.queue_free()
	sweep.queue_free()
	risk_system.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_REST_ENCOUNTER_OK checks=%d" % checks)
		quit(0)
	else:
		print("MYTHBOUNDS_REST_ENCOUNTER_FAILED checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
