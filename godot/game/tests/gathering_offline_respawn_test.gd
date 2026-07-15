extends SceneTree

const GatheringNode = preload("res://scripts/gathering/gathering_resource_node.gd")

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)

	var clock := {"now": 1000}
	var ore = GatheringNode.create_from_preset("gold_ore", "offline_gold_01")
	ore.set_unix_time_provider(func() -> int: return int(clock.now))
	host.add_child(ore)
	await process_frame
	ore.harvest_immediately(ore.global_position, {"mining": 1})
	var saved: Dictionary = ore.export_data()
	_check(int(saved.version) == 3, "container-aware resource state uses version three")
	_check(int(saved.state.saved_at_unix) == 1000, "depleted export stores the injected wall-clock timestamp")

	clock.now = 1030
	var partial = GatheringNode.new()
	partial.set_unix_time_provider(func() -> int: return int(clock.now))
	host.add_child(partial)
	_check(partial.import_data(saved), "offline state imports successfully")
	_check(partial.is_depleted, "partial offline wait keeps resource depleted")
	_check(is_equal_approx(partial.respawn_remaining, 60.0), "offline seconds reduce remaining respawn time")

	clock.now = 2000
	var completed = GatheringNode.new()
	completed.set_unix_time_provider(func() -> int: return int(clock.now))
	host.add_child(completed)
	_check(completed.import_data(saved), "fully elapsed state imports successfully")
	_check(not completed.is_depleted and completed.respawn_remaining == 0.0, "offline wait can fully respawn a resource")

	clock.now = 900
	var rollback = GatheringNode.new()
	rollback.set_unix_time_provider(func() -> int: return int(clock.now))
	host.add_child(rollback)
	_check(rollback.import_data(saved), "clock rollback state imports successfully")
	_check(rollback.is_depleted and rollback.respawn_remaining == 90.0, "clock rollback never adds or removes respawn time")

	var long_state := saved.duplicate(true)
	long_state.respawn_seconds = GatheringNode.MAX_OFFLINE_ELAPSED_SECONDS * 2.0
	long_state.state.respawn_remaining = GatheringNode.MAX_OFFLINE_ELAPSED_SECONDS * 2.0
	clock.now = 1000 + int(GatheringNode.MAX_OFFLINE_ELAPSED_SECONDS * 100.0)
	var clamped = GatheringNode.new()
	clamped.set_unix_time_provider(func() -> int: return int(clock.now))
	host.add_child(clamped)
	_check(clamped.import_data(long_state), "large clock jump state imports successfully")
	_check(is_equal_approx(clamped.respawn_remaining, GatheringNode.MAX_OFFLINE_ELAPSED_SECONDS), "huge offline intervals are clamped to the safety window")

	var legacy := saved.duplicate(true)
	legacy.version = 1
	legacy.state.erase("saved_at_unix")
	legacy.state.respawn_remaining = 42.0
	clock.now = 999999
	var legacy_restored = GatheringNode.new()
	legacy_restored.set_unix_time_provider(func() -> int: return int(clock.now))
	host.add_child(legacy_restored)
	_check(legacy_restored.import_data(legacy), "version-one state remains importable")
	_check(legacy_restored.is_depleted and legacy_restored.respawn_remaining == 42.0, "legacy state preserves its recorded remaining time")

	var available = GatheringNode.create_from_preset("meadow_herb", "available_herb_01")
	available.set_unix_time_provider(func() -> int: return 1234)
	var available_saved: Dictionary = available.export_data()
	_check(not available_saved.state.has("saved_at_unix"), "available resources do not store an unnecessary timestamp")
	available.free()

	host.queue_free()
	await process_frame
	if _failures.is_empty():
		print("CUBEFORGE_GATHERING_OFFLINE_RESPAWN_OK checks=%d" % _checks)
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("CUBEFORGE_GATHERING_OFFLINE_RESPAWN_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("GATHERING_OFFLINE_RESPAWN: %s" % message)
