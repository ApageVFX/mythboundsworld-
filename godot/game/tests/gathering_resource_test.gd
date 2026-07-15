extends SceneTree

const GatheringNode = preload("res://scripts/gathering/gathering_resource_node.gd")

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	_check(GatheringNode.preset_ids().size() == 6, "six reusable gathering presets exist")

	var instances: Array = []
	for preset_id in GatheringNode.preset_ids():
		var node = GatheringNode.create_from_preset(preset_id, "%s_chunk_0_0_01" % preset_id)
		host.add_child(node)
		instances.append(node)
	await process_frame

	for node in instances:
		_check(not node.stable_id.is_empty(), "%s exposes stable instance ID" % node.resource_type)
		if node.resource_type == "fallen_wood":
			_check(node.required_profession.is_empty(), "fallen_wood is available to every class")
			_check(node.required_skill == 0, "fallen_wood needs no profession rank")
		else:
			_check(not node.required_profession.is_empty(), "%s requires a profession" % node.resource_type)
			_check(node.required_skill >= 1, "%s exposes required skill" % node.resource_type)
		_check(node.interaction_radius >= 2.0, "%s has interaction radius" % node.resource_type)
		_check(node.harvest_time > 0.0, "%s has harvest time" % node.resource_type)
		_check(not node.yield_entries.is_empty(), "%s defines yields" % node.resource_type)
		var visual: Node3D = node.get_node_or_null("GatheringVisual") as Node3D
		_check(visual != null, "%s builds a friendly voxel visual" % node.resource_type)
		_check(visual != null and int(visual.get_meta("draw_group_count", 99)) <= 3, "%s uses at most three MultiMesh groups" % node.resource_type)

	var ore = instances[0]
	ore.position = Vector3(4.0, 0.0, -2.0)
	var too_far: Dictionary = ore.begin_harvest(Vector3.ZERO, {"mining": 300})
	_check(too_far.reason == "too_far", "distance validation rejects remote interaction")
	var low_skill: Dictionary = ore.begin_harvest(ore.global_position, {"mining": 0})
	_check(low_skill.reason == "profession_skill", "profession validation reports missing skill")
	var started_events: Array = []
	var depleted_events: Array = []
	ore.harvest_started.connect(func(stable_id: String, duration: float): started_events.append([stable_id, duration]))
	ore.depleted.connect(func(stable_id: String, duration: float): depleted_events.append([stable_id, duration]))
	var ready: Dictionary = ore.begin_harvest(ore.global_position, {"mining": 1})
	_check(bool(ready.ok), "valid actor starts timed harvest")
	_check(started_events.size() == 1 and float(started_events[0][1]) == ore.harvest_time, "start signal carries stable ID and duration")
	var ore_yields: Array[Dictionary] = ore.complete_harvest()
	_check(ore_yields.size() == 1 and ore_yields[0].item_id == "ruda_zlota", "gold vein yields gold ore")
	_check(ore.is_depleted and ore.respawn_remaining == ore.respawn_seconds, "harvest depletes node and starts respawn")
	_check(depleted_events.size() == 1, "depletion is observable")
	_check(not ore.get_node("GatheringVisual").visible, "depleted visual is hidden")
	_check(ore.complete_harvest().is_empty(), "depleted node cannot be harvested twice")

	var saved: Dictionary = ore.export_data()
	var restored = GatheringNode.new()
	host.add_child(restored)
	_check(restored.import_data(saved), "serialized resource imports successfully")
	await process_frame
	_check(restored.stable_id == ore.stable_id and restored.resource_type == ore.resource_type, "import preserves stable identity and type")
	_check(restored.is_depleted and is_equal_approx(restored.respawn_remaining, ore.respawn_remaining), "import preserves depleted respawn state")
	_check(restored.harvest_count == 1 and restored.position == ore.position, "import preserves harvest count and placement")
	var respawn_events: Array[String] = []
	restored.respawned.connect(func(stable_id: String): respawn_events.append(stable_id))
	restored.advance_respawn(restored.respawn_remaining + 0.1)
	_check(not restored.is_depleted and restored.respawn_remaining == 0.0, "elapsed time respawns resource")
	_check(restored.get_node("GatheringVisual").visible, "respawn restores voxel visual")
	_check(respawn_events.size() == 1 and respawn_events[0] == restored.stable_id, "respawn emits stable identity")

	var well = GatheringNode.create_from_definition({
		"id": "test_well", "display_name": "Test Well", "visual_kind": "village_well",
		"required_items": {"pusta_fiolka": 1}, "consume_required_items": true,
		"yields": [{"item_id": "fiolka_wody", "min_count": 1, "max_count": 1, "chance": 1.0}],
		"respawn_seconds": 1.0,
	}, "test_well_xp0_zp0_0")
	host.add_child(well)
	await process_frame
	var empty_inventory := {}
	_check(str(well.begin_harvest(well.global_position, {}, empty_inventory).reason) == "required_item", "data-driven source reports a missing container")
	var flask_inventory := {"pusta_fiolka": 1}
	_check(bool(well.begin_harvest(well.global_position, {}, flask_inventory).ok), "empty flask starts water gathering")
	var water_yields: Array[Dictionary] = well.complete_harvest(flask_inventory)
	_check(not flask_inventory.has("pusta_fiolka") and water_yields[0].item_id == "fiolka_wody", "completion atomically consumes the empty flask and yields water")
	var saved_well: Dictionary = well.export_data()
	var restored_well = GatheringNode.new()
	host.add_child(restored_well)
	_check(restored_well.import_data(saved_well), "custom resource definition survives save round-trip")
	_check(restored_well.required_items == {"pusta_fiolka": 1} and restored_well.consume_required_items, "container contract survives save round-trip")

	var invalid = GatheringNode.new()
	_check(not invalid.configure_from_preset("missing", "invalid id"), "invalid preset and ID are rejected")
	_check(not invalid.import_data({"stable_id": "Bad-ID", "resource_type": "gold_ore"}), "invalid imported identity is rejected")
	invalid.free()

	host.queue_free()
	await process_frame
	if _failures.is_empty():
		print("CUBEFORGE_GATHERING_RESOURCE_OK checks=%d" % _checks)
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("CUBEFORGE_GATHERING_RESOURCE_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("GATHERING_RESOURCE: %s" % message)
