extends SceneTree

const PlacementSystem := preload("res://scripts/camping/camp_placement_system.gd")
const CampVisual := preload("res://scripts/camping/camp_object_visual.gd")

var failures := PackedStringArray()
var checks := 0
var placed_events := 0
var failed_events := 0
var preview_events := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var system := PlacementSystem.new()
	root.add_child(system)
	system.placement_succeeded.connect(func(_camp_type: String, _stable_id: String, _result: Dictionary) -> void: placed_events += 1)
	system.placement_failed.connect(func(_camp_type: String, _reason: String) -> void: failed_events += 1)
	system.preview_updated.connect(func(_camp_type: String, _check: Dictionary) -> void: preview_events += 1)
	await process_frame
	_check(system.get_camp_types() == PackedStringArray(["campfire", "bedroll", "tent"]), "camp type order is stable")
	_check(not system.is_processing(), "placement system has no idle per-frame callback")
	var database := root.get_node_or_null("KostkaDB")
	var all_cost_items_exist := database != null
	for camp_type in system.get_camp_types():
		for item_id in (system.get_definition(camp_type).costs as Dictionary):
			all_cost_items_exist = all_cost_items_exist and bool(database.has_entry("items", str(item_id)))
	_check(all_cost_items_exist, "default placement costs reference real crafted camping items")
	_check(str(system.get_cost_check("campfire", {}).reason) == "missing_items", "campfire reports missing inventory costs")
	var full_inventory := {"campfire_kit": 2, "travel_bedroll": 1, "trail_tent": 1, "unrelated": 4}
	_check(bool(system.get_cost_check("campfire", full_inventory).success), "complete inventory satisfies campfire costs")

	var actor := Vector3.ZERO
	var flat := {"valid": true, "position": Vector3(3, 0, 0), "normal": Vector3.UP, "terrain_tag": "grass", "is_clear": true}
	_check(str(system.get_placement_check("campfire", {"valid": false}, actor, full_inventory).reason) == "invalid_surface", "missing terrain hit is rejected")
	var blocked := flat.duplicate(true)
	blocked.is_clear = false
	_check(str(system.get_placement_check("campfire", blocked, actor, full_inventory).reason) == "space_blocked", "occupied space is rejected")
	var water := flat.duplicate(true)
	water.terrain_tag = "water"
	_check(str(system.get_placement_check("campfire", water, actor, full_inventory).reason) == "invalid_terrain", "water terrain is rejected")
	var too_close := flat.duplicate(true)
	too_close.position = Vector3(0.25, 0, 0)
	_check(str(system.get_placement_check("campfire", too_close, actor, full_inventory).reason) == "too_close", "placement inside the player safety radius is rejected")
	var too_far := flat.duplicate(true)
	too_far.position = Vector3(12, 0, 0)
	_check(str(system.get_placement_check("campfire", too_far, actor, full_inventory).reason) == "too_far", "placement beyond reach is rejected")
	var steep := flat.duplicate(true)
	steep.normal = Vector3(0.8, 0.3, 0).normalized()
	_check(str(system.get_placement_check("campfire", steep, actor, full_inventory).reason) == "slope_too_steep", "steep terrain is rejected")
	var ready := system.get_placement_check("campfire", flat, actor, full_inventory)
	_check(bool(ready.success) and is_zero_approx(float(ready.slope_degrees)), "flat reachable ground passes placement validation")

	var insufficient := {}
	var insufficient_before := insufficient.duplicate(true)
	var failed_place := system.place("campfire", flat, actor, insufficient)
	_check(str(failed_place.reason) == "missing_items" and insufficient == insufficient_before, "failed placement never consumes partial inventory")
	var placed := system.place("campfire", flat, actor, full_inventory, 0.4)
	_check(bool(placed.success) and system.has_active_object("campfire"), "valid placement creates one active campfire")
	_check(int(full_inventory.get("campfire_kit", 0)) == 1 and int(full_inventory.unrelated) == 4, "successful placement consumes exactly one crafted campfire kit")
	var inventory_before_duplicate := full_inventory.duplicate(true)
	var duplicate := system.place("campfire", flat, actor, full_inventory)
	_check(str(duplicate.reason) == "type_already_active" and full_inventory == inventory_before_duplicate, "a second active object of the same type is rejected atomically")
	_check(placed_events == 1 and failed_events == 2, "placement signals distinguish one success from two failed commits")

	var bed_surface := flat.duplicate(true)
	bed_surface.position = Vector3(3, 0, 1.5)
	_check(bool(system.begin_preview("bedroll").success) and system.is_preview_active(), "bedroll preview starts on demand")
	var preview_invalid := system.update_preview(steep, actor, full_inventory)
	_check(str(preview_invalid.reason) == "slope_too_steep", "preview exposes live slope validation")
	var preview_ready := system.update_preview(bed_surface, actor, full_inventory, 0.8)
	_check(bool(preview_ready.success) and preview_events == 2, "preview becomes valid after moving to flat terrain")
	var preview_result := system.confirm_preview(actor, full_inventory, 0.8)
	_check(bool(preview_result.success) and system.has_active_object("bedroll") and not system.is_preview_active(), "confirming a valid preview places the bedroll and releases preview nodes")
	_check(not full_inventory.has("travel_bedroll"), "preview confirmation consumes the bedroll item once")
	_check(bool(system.begin_preview("tent").success) and system.cancel_preview() and not system.is_preview_active(), "preview can be cancelled without placement")
	_check(int(full_inventory.get("trail_tent", 0)) == 1, "cancelled preview never consumes inventory")

	var tent_surface := flat.duplicate(true)
	tent_surface.position = Vector3(-3, 0, 0)
	_check(bool(system.place("tent", tent_surface, actor, full_inventory).success), "a different camp type can be active at the same time")
	var saved := system.export_state()
	_check(int(saved.version) == 1 and (saved.objects as Array).size() == 3, "all three active types export in one versioned payload")
	var restored := PlacementSystem.new()
	root.add_child(restored)
	var imported := restored.import_state(saved)
	_check(bool(imported.success) and int(imported.imported) == 3 and restored.get_active_types() == PackedStringArray(["campfire", "bedroll", "tent"]), "exported camp state restores all unique types")
	_check(restored.export_state() == saved, "camp placement state round-trips exactly")
	var invalid_source := {"objects": "broken"}
	var before_invalid_import := restored.export_state()
	_check(not bool(restored.import_state(invalid_source).success) and restored.export_state() == before_invalid_import, "invalid import preserves the previous active camp state")
	var future_state := saved.duplicate(true)
	future_state.version = 99
	_check(str(restored.import_state(future_state).reason) == "unsupported_version" and restored.export_state() == before_invalid_import, "unsupported future save version preserves current state")
	var legacy_keyed := {"campfire": {"type": "campfire", "position": [2.0, 0.0, -1.0]}}
	var legacy_import := restored.import_state(legacy_keyed)
	_check(bool(legacy_import.success) and int(legacy_import.imported) == 1 and restored.has_active_object("campfire"), "unversioned save-eight dictionary migrates to the canonical camp object contract")
	restored.import_state(saved)
	var duplicated_state := saved.duplicate(true)
	duplicated_state.objects = (saved.objects as Array).duplicate(true)
	duplicated_state.objects.append((saved.objects as Array)[0].duplicate(true))
	duplicated_state.objects.append({"stable_id": "unknown_1", "camp_type": "unknown", "position": [0, 0, 0]})
	var duplicate_import := restored.import_state(duplicated_state)
	_check(bool(duplicate_import.success) and int(duplicate_import.imported) == 3 and (duplicate_import.skipped as Array).size() == 2, "import ignores duplicate and unknown camp records while enforcing one per type")
	_check(restored.remove_camp_object("campfire") and not restored.has_active_object("campfire") and not restored.remove_camp_object("campfire"), "active camp object can be removed exactly once")
	system.queue_free()
	restored.queue_free()
	await process_frame
	CampVisual.clear_cache()

	if failures.is_empty():
		print("MYTHBOUNDS_CAMP_PLACEMENT_OK checks=%d" % checks)
		quit(0)
	else:
		print("MYTHBOUNDS_CAMP_PLACEMENT_FAILED checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
