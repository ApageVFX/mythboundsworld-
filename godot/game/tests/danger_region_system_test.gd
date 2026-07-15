extends SceneTree

const DangerRegions = preload("res://scripts/world/danger_region_system.gd")
var failures := PackedStringArray()
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var system = DangerRegions.new([])
	_check(str(system.get_region(Vector3.ZERO).id) == "trailhead_green", "origin uses the starter ring")
	_check(str(system.get_region(Vector3(32.0, 0.0, 0.0)).id) == "amber_wilds", "32 metres crosses into Amber Wilds")
	_check(str(system.get_region(Vector3(80.0, 0.0, 0.0)).id) == "whispering_verge", "middle distance resolves Whispering Verge")
	_check(str(system.get_region(Vector3(200.0, 0.0, 0.0)).id) == "deepwild", "far travel resolves Deepwild")
	var authored := {"level_min": 2, "level_max": 4}
	_check(system.resolve_enemy_level(Vector3.ZERO, authored, 1) == 2, "authored creature minimum is respected")
	_check(system.resolve_enemy_level(Vector3(200.0, 0.0, 0.0), authored, 50) == 4, "authored creature maximum is respected")
	var regional := system.resolve_enemy_level(Vector3(80.0, 0.0, 0.0), {}, 50)
	_check(regional >= 4 and regional <= 6, "player correction never escapes regional limits")
	_check(system.get_regions().size() == 4, "fallback catalog exposes four continuous rings")
	if failures.is_empty():
		print("MYTHBOUNDS_DANGER_REGIONS_OK checks=%d" % checks)
		quit(0)
	else:
		for failure in failures: push_error(failure)
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
