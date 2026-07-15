extends SceneTree

const CraftingStation = preload("res://scripts/crafting/crafting_station.gd")

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	_check(CraftingStation.preset_ids().size() == 4, "four reusable crafting station presets exist")

	var instances: Array = []
	for preset_id in CraftingStation.preset_ids():
		var station = CraftingStation.create_from_preset(preset_id, "%s_chunk_0_0_01" % preset_id)
		host.add_child(station)
		instances.append(station)
	await process_frame

	for station in instances:
		_check(not station.stable_id.is_empty(), "%s exposes stable instance ID" % station.station_type)
		_check(station.interaction_radius >= 2.0, "%s exposes practical interaction radius" % station.station_type)
		_check(not station.supported_professions.is_empty(), "%s exposes supported professions" % station.station_type)
		_check(not station.recipe_station_ids.is_empty(), "%s exposes recipe station IDs" % station.station_type)
		var visual: Node3D = station.get_node_or_null("CraftingStationVisual") as Node3D
		_check(visual != null, "%s builds a voxel visual" % station.station_type)
		_check(visual != null and int(visual.get_meta("voxel_count", 0)) >= 20, "%s visual has a readable voxel silhouette" % station.station_type)
		_check(visual != null and int(visual.get_meta("draw_group_count", 99)) <= 3, "%s uses at most three MultiMesh groups" % station.station_type)

	var alchemy = _find_station(instances, "alchemy_table")
	var forge = _find_station(instances, "anvil_forge")
	var aid = _find_station(instances, "first_aid_kit")
	var camp = _find_station(instances, "campfire_workbench")
	_check(alchemy != null and alchemy.supports_profession("alchemy") and alchemy.supports_recipe_station("alchemy_table"), "alchemy table maps profession and recipe station")
	_check(forge != null and forge.supports_profession("blacksmithing") and forge.supports_recipe_station("anvil") and forge.supports_recipe_station("forge"), "forge maps both blacksmith recipe station IDs")
	_check(aid != null and aid.supports_profession("first_aid") and aid.supports_recipe_station("first_aid"), "first-aid kit maps its profession and recipe station")
	_check(camp != null and camp.supports_recipe_station("campfire") and camp.supports_recipe_station("workbench"), "campfire workbench maps both recipe station IDs")

	alchemy.position = Vector3(3.0, 0.0, -2.0)
	var too_far: Dictionary = alchemy.request_interaction(Vector3.ZERO, "alchemy", "alchemy_table")
	_check(too_far.reason == "too_far", "remote interaction is rejected")
	var unsupported_profession: Dictionary = alchemy.request_interaction(alchemy.global_position, "blacksmithing", "alchemy_table")
	_check(unsupported_profession.reason == "unsupported_profession", "unsupported profession reports a precise reason")
	var unsupported_station: Dictionary = alchemy.request_interaction(alchemy.global_position, "alchemy", "anvil")
	_check(unsupported_station.reason == "unsupported_recipe_station", "unsupported recipe station reports a precise reason")
	var interaction_events: Array = []
	alchemy.interaction_requested.connect(func(stable_id: String, station_type: String): interaction_events.append([stable_id, station_type]))
	var ready: Dictionary = alchemy.request_interaction(alchemy.global_position, "alchemy", "alchemy_table")
	_check(bool(ready.ok), "matching profession and station can interact")
	_check(interaction_events.size() == 1 and interaction_events[0][0] == alchemy.stable_id, "successful request emits stable station identity")

	alchemy.set_station_enabled(false)
	_check(not alchemy.can_interact(alchemy.global_position), "disabled station rejects interaction")
	_check(not alchemy.get_node("CraftingStationVisual").visible, "disabled state updates the visual")
	alchemy.set_station_enabled(true)
	_check(alchemy.get_node("CraftingStationVisual").visible, "re-enabled station restores the visual")

	forge.position = Vector3(-5.0, 1.0, 7.0)
	forge.set_station_enabled(false)
	var saved: Dictionary = forge.export_data()
	var restored = CraftingStation.new()
	host.add_child(restored)
	_check(restored.import_data(saved), "serialized station imports successfully")
	await process_frame
	_check(restored.stable_id == forge.stable_id and restored.station_type == forge.station_type, "import preserves stable identity and type")
	_check(restored.position == forge.position and not restored.is_enabled, "import preserves placement and enabled state")
	_check(restored.supports_recipe_station("anvil") and restored.supports_recipe_station("forge"), "import preserves recipe station mappings")
	var summary: Dictionary = restored.get_summary()
	_check(summary.stable_id == forge.stable_id and summary.supported_professions.has("blacksmithing"), "summary exposes integration metadata")
	_check(not restored.get_node("CraftingStationVisual").visible, "imported disabled state is reflected visually")

	var invalid = CraftingStation.new()
	_check(not invalid.configure_from_preset("missing", "invalid id"), "invalid preset and stable ID are rejected")
	_check(not invalid.import_data({"stable_id": "Bad-ID", "station_type": "alchemy_table"}), "invalid imported identity is rejected")
	invalid.free()

	host.queue_free()
	await process_frame
	if _failures.is_empty():
		print("CUBEFORGE_CRAFTING_STATION_OK checks=%d" % _checks)
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("CUBEFORGE_CRAFTING_STATION_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)


func _find_station(instances: Array, station_type: String):
	for station in instances:
		if station.station_type == station_type:
			return station
	return null


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("CRAFTING_STATION: %s" % message)
