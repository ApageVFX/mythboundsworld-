extends SceneTree

const Placer := preload("res://scripts/world/dungeon_region_placer.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	var bounds := Rect2(100.0, 200.0, 320.0, 300.0)
	var blocked: Array[Rect2] = [Rect2(235.0, 325.0, 50.0, 50.0)]
	var saw_single := false
	var saw_double := false
	for seed in range(120, 180):
		var context := {"region_id": "meadow_%d" % seed, "biome_id": "purrian_meadow", "tier": 3, "seed": seed}
		var first := Placer.resolve(context, bounds, blocked)
		var second := Placer.resolve(context, bounds, blocked)
		_check(first == second, "region placement is deterministic for seed %d" % seed)
		if first.is_empty():
			continue
		var entrances: Array = first.entrances
		saw_single = saw_single or entrances.size() == 1
		saw_double = saw_double or entrances.size() == 2
		_check(entrances.size() in [1, 2], "region owns one large or two small dungeons")
		var ids := {}
		var seeds := {}
		for entry in entrances:
			ids[entry.dungeon_id] = true
			seeds[entry.layout_seed] = true
			var raw: Array = entry.position
			var point := Vector2(float(raw[0]), float(raw[2]))
			_check(bounds.grow(-Placer.EDGE_MARGIN + 0.01).has_point(point), "entrance stays inside the safe region bounds")
			_check(not blocked[0].grow(16.0).has_point(point), "entrance avoids reserved settlement space")
			_check(int(entry.budget_override) <= 28, "placement never exceeds the hard segment budget")
		if entrances.size() == 2:
			_check(ids.size() == 2 and seeds.size() == 2, "two entrances have unique IDs and layout seeds")
			_check(float(entrances[0].budget_scale) >= 0.55 and float(entrances[0].budget_scale) <= 0.60, "double layout uses the documented smaller budget")
	if not saw_single:
		failures.append("seed sample never produced single_large")
	if not saw_double:
		failures.append("seed sample never produced double_small")
	var invalid := Placer.resolve({"seed": 1}, bounds)
	_check(invalid.is_empty(), "missing region ID is rejected safely")
	_finish()


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_DUNGEON_REGION_PLACER_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_DUNGEON_REGION_PLACER_FAILED count=", failures.size())
		quit(1)
