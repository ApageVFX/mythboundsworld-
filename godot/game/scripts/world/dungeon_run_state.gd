class_name MythboundsDungeonRunState
extends RefCounted

## Trwaly kontrakt pojedynczego proceduralnego lochu.
## Dane mieszkaja w GameState.world_state["dungeon_runs"], wiec automatycznie
## podrozuja z istniejacym zapisem gry bez osobnego pliku save.

const RUN_VERSION := 1


static func layout_seed_for(world_seed: int, region_id: String, dungeon_index: int) -> int:
	return _stable_seed([str(world_seed), region_id, str(maxi(0, dungeon_index)), "dungeon_layout_v1"])


static func ensure_run(world_state: Dictionary, dungeon_id: String,
		region_context: Dictionary, dungeon_index: int = 0) -> Dictionary:
	if dungeon_id.strip_edges().is_empty():
		return {}
	var runs: Dictionary = world_state.get("dungeon_runs", {}).duplicate(true)
	var existing: Dictionary = runs.get(dungeon_id, {})
	var layout_seed := int(existing.get("layout_seed", layout_seed_for(
		int(region_context.get("seed", world_state.get("seed", 0))),
		str(region_context.get("region_id", "region")), dungeon_index)))
	var normalized := {
		"version": RUN_VERSION,
		"layout_seed": layout_seed,
		"cleared": bool(existing.get("cleared", false)),
		"last_exit_day": maxi(0, int(existing.get("last_exit_day", 0))),
		"killed_spawns": _normalize_spawn_ids(existing.get("killed_spawns", [])),
	}
	runs[dungeon_id] = normalized
	world_state["dungeon_runs"] = runs
	return normalized.duplicate(true)


static func enter_run(world_state: Dictionary, dungeon_id: String, current_day: int,
		region_context: Dictionary = {}, dungeon_index: int = 0) -> Dictionary:
	var run := ensure_run(world_state, dungeon_id, region_context, dungeon_index)
	if run.is_empty():
		return {}
	if not bool(run.cleared) and int(run.last_exit_day) > 0 \
			and maxi(1, current_day) > int(run.last_exit_day):
		run.killed_spawns = []
	_store(world_state, dungeon_id, run)
	return run.duplicate(true)


static func leave_run(world_state: Dictionary, dungeon_id: String, current_day: int) -> bool:
	var run := _get_run(world_state, dungeon_id)
	if run.is_empty():
		return false
	run.last_exit_day = maxi(1, current_day)
	_store(world_state, dungeon_id, run)
	return true


static func mark_spawn_killed(world_state: Dictionary, dungeon_id: String,
		spawn_id: String) -> bool:
	if spawn_id.strip_edges().is_empty():
		return false
	var run := _get_run(world_state, dungeon_id)
	if run.is_empty() or bool(run.cleared):
		return false
	var killed: Array = run.killed_spawns
	if spawn_id in killed:
		return false
	killed.append(spawn_id)
	killed.sort()
	run.killed_spawns = killed
	_store(world_state, dungeon_id, run)
	return true


static func mark_cleared(world_state: Dictionary, dungeon_id: String) -> bool:
	var run := _get_run(world_state, dungeon_id)
	if run.is_empty() or bool(run.cleared):
		return false
	run.cleared = true
	run.killed_spawns = []
	_store(world_state, dungeon_id, run)
	return true


static func can_spawn(world_state: Dictionary, dungeon_id: String,
		spawn_id: String) -> bool:
	var run := _get_run(world_state, dungeon_id)
	return not run.is_empty() and not bool(run.cleared) \
		and spawn_id not in (run.killed_spawns as Array)


static func get_run(world_state: Dictionary, dungeon_id: String) -> Dictionary:
	return _get_run(world_state, dungeon_id).duplicate(true)


static func _get_run(world_state: Dictionary, dungeon_id: String) -> Dictionary:
	var runs: Dictionary = world_state.get("dungeon_runs", {})
	var value: Variant = runs.get(dungeon_id, {})
	return value if value is Dictionary else {}


static func _store(world_state: Dictionary, dungeon_id: String, run: Dictionary) -> void:
	var runs: Dictionary = world_state.get("dungeon_runs", {}).duplicate(true)
	runs[dungeon_id] = run.duplicate(true)
	world_state["dungeon_runs"] = runs


static func _normalize_spawn_ids(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if not value is Array:
		return result
	for entry in value:
		var spawn_id := str(entry).strip_edges()
		if not spawn_id.is_empty() and spawn_id not in result:
			result.append(spawn_id)
	result.sort()
	return result


static func _stable_seed(parts: Array[String]) -> int:
	var value: int = 2166136261
	for byte in "|".join(parts).to_utf8_buffer():
		value = ((value ^ int(byte)) * 16777619) & 0x7fffffff
	return maxi(1, value)
