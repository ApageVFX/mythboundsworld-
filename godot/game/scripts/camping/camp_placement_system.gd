class_name CampPlacementSystem
extends Node3D

## Authoritative camping placement state. The controller supplies a raycast
## surface snapshot; this system has no idle per-frame work.

signal preview_started(camp_type: String)
signal preview_updated(camp_type: String, check: Dictionary)
signal preview_cancelled(camp_type: String)
signal placement_succeeded(camp_type: String, stable_id: String, result: Dictionary)
signal placement_failed(camp_type: String, reason: String)
signal camp_object_removed(camp_type: String, stable_id: String)
signal state_imported(result: Dictionary)

const CampObject := preload("res://scripts/camping/camp_object.gd")

const SAVE_VERSION := 1
const CAMP_TYPES := ["campfire", "bedroll", "tent"]
const BLOCKED_TERRAIN := ["water", "deep_water", "lava", "void"]

const DEFAULT_DEFINITIONS := {
	"campfire": {
		"display_name": "Campfire",
		"description": "Warmth, cooking and a safer place to wait through the night.",
		"costs": {"campfire_kit": 1},
		"minimum_distance": 1.25,
		"maximum_distance": 6.0,
		"maximum_slope_degrees": 18.0,
	},
	"bedroll": {
		"display_name": "Bedroll",
		"description": "Light shelter with basic rest quality.",
		"costs": {"travel_bedroll": 1},
		"minimum_distance": 1.25,
		"maximum_distance": 6.0,
		"maximum_slope_degrees": 12.0,
	},
	"tent": {
		"display_name": "Tent",
		"description": "Better shelter and improved rest quality.",
		"costs": {"trail_tent": 1},
		"minimum_distance": 1.50,
		"maximum_distance": 6.0,
		"maximum_slope_degrees": 10.0,
	},
}

var _definitions: Dictionary = {}
var _active_objects: Dictionary = {}
var _next_object_number := 1

var _preview_type := ""
var _preview_object: MythboundsCampObject
var _preview_surface: Dictionary = {}
var _preview_check: Dictionary = {}


func _init(definitions: Dictionary = {}) -> void:
	configure(definitions if not definitions.is_empty() else DEFAULT_DEFINITIONS)


func _ready() -> void:
	set_process(false)


func configure(definitions: Dictionary) -> void:
	_definitions.clear()
	for type_value in CAMP_TYPES:
		var camp_type := str(type_value)
		if not definitions.has(camp_type) or not definitions[camp_type] is Dictionary:
			continue
		var source: Dictionary = definitions[camp_type]
		var definition := source.duplicate(true)
		definition["display_name"] = str(definition.get("display_name", camp_type.capitalize()))
		definition["description"] = str(definition.get("description", ""))
		definition["costs"] = _normalize_costs(definition.get("costs", {}))
		definition["minimum_distance"] = maxf(0.0, float(definition.get("minimum_distance", 1.25)))
		definition["maximum_distance"] = maxf(float(definition.minimum_distance), float(definition.get("maximum_distance", 6.0)))
		definition["maximum_slope_degrees"] = clampf(float(definition.get("maximum_slope_degrees", 15.0)), 0.0, 60.0)
		_definitions[camp_type] = definition
	if not _preview_type.is_empty() and not _definitions.has(_preview_type):
		cancel_preview()


func get_camp_types() -> PackedStringArray:
	var result := PackedStringArray()
	for camp_type in CAMP_TYPES:
		if _definitions.has(camp_type):
			result.append(camp_type)
	return result


func has_camp_type(camp_type: String) -> bool:
	return _definitions.has(camp_type)


func get_definition(camp_type: String) -> Dictionary:
	return (_definitions.get(camp_type, {}) as Dictionary).duplicate(true)


func get_type_summary(camp_type: String, inventory: Dictionary = {}) -> Dictionary:
	if not has_camp_type(camp_type):
		return {}
	var definition: Dictionary = _definitions[camp_type]
	var cost_check := get_cost_check(camp_type, inventory)
	return {
		"camp_type": camp_type,
		"display_name": str(definition.display_name),
		"description": str(definition.description),
		"costs": (definition.costs as Dictionary).duplicate(true),
		"has_cost": bool(cost_check.get("success", false)),
		"missing": (cost_check.get("missing", []) as Array).duplicate(true),
		"active": has_active_object(camp_type),
		"active_object": get_active_object(camp_type).get_summary() if has_active_object(camp_type) else {},
	}


func get_cost_check(camp_type: String, inventory: Dictionary) -> Dictionary:
	if not has_camp_type(camp_type):
		return {"success": false, "reason": "unknown_camp_type", "camp_type": camp_type}
	var costs: Dictionary = _definitions[camp_type].costs
	var missing: Array[Dictionary] = []
	for item_value in costs:
		var item_id := str(item_value)
		var required := int(costs[item_value])
		var available := maxi(0, int(inventory.get(item_id, 0)))
		if available < required:
			missing.append({"item_id": item_id, "required": required, "available": available})
	if not missing.is_empty():
		return {"success": false, "reason": "missing_items", "camp_type": camp_type, "costs": costs.duplicate(true), "missing": missing}
	return {"success": true, "reason": "ready", "camp_type": camp_type, "costs": costs.duplicate(true), "missing": []}


func get_placement_check(camp_type: String, surface: Dictionary, actor_position: Vector3, inventory: Dictionary) -> Dictionary:
	var base := {"success": false, "reason": "invalid_surface", "camp_type": camp_type}
	if not has_camp_type(camp_type):
		base["reason"] = "unknown_camp_type"
		return base
	if has_active_object(camp_type):
		base["reason"] = "type_already_active"
		base["stable_id"] = get_active_object(camp_type).stable_id
		return base
	if not bool(surface.get("valid", false)):
		return base
	var position_value: Variant = surface.get("position", null)
	var normal_value: Variant = surface.get("normal", null)
	if not position_value is Vector3 or not normal_value is Vector3:
		return base
	var placement_position: Vector3 = position_value
	var surface_normal: Vector3 = normal_value
	if not placement_position.is_finite() or not actor_position.is_finite() or not surface_normal.is_finite() or surface_normal.length_squared() < 0.5:
		return base
	if not bool(surface.get("is_clear", true)) or bool(surface.get("blocked", false)):
		base["reason"] = "space_blocked"
		return base
	var terrain_tag := str(surface.get("terrain_tag", "ground")).strip_edges().to_lower()
	if terrain_tag in BLOCKED_TERRAIN:
		base.merge({"reason": "invalid_terrain", "terrain_tag": terrain_tag}, true)
		return base
	var definition: Dictionary = _definitions[camp_type]
	var distance := actor_position.distance_to(placement_position)
	var minimum_distance := float(definition.minimum_distance)
	var maximum_distance := float(definition.maximum_distance)
	if distance < minimum_distance:
		base.merge({"reason": "too_close", "distance": distance, "minimum_distance": minimum_distance}, true)
		return base
	if distance > maximum_distance:
		base.merge({"reason": "too_far", "distance": distance, "maximum_distance": maximum_distance}, true)
		return base
	var normalized_normal := surface_normal.normalized()
	var slope_degrees := rad_to_deg(acos(clampf(normalized_normal.dot(Vector3.UP), -1.0, 1.0)))
	var maximum_slope := float(definition.maximum_slope_degrees)
	if slope_degrees > maximum_slope:
		base.merge({"reason": "slope_too_steep", "slope_degrees": slope_degrees, "maximum_slope_degrees": maximum_slope}, true)
		return base
	var cost_check := get_cost_check(camp_type, inventory)
	if not bool(cost_check.success):
		base.merge(cost_check, true)
		base["position"] = placement_position
		base["normal"] = normalized_normal
		return base
	base.merge({
		"success": true,
		"reason": "ready",
		"position": placement_position,
		"normal": normalized_normal,
		"terrain_tag": terrain_tag,
		"distance": distance,
		"slope_degrees": slope_degrees,
		"costs": (definition.costs as Dictionary).duplicate(true),
	}, true)
	return base


func place(camp_type: String, surface: Dictionary, actor_position: Vector3, inventory: Dictionary, rotation_y: float = 0.0) -> Dictionary:
	var check := get_placement_check(camp_type, surface, actor_position, inventory)
	if not bool(check.get("success", false)):
		placement_failed.emit(camp_type, str(check.get("reason", "placement_failed")))
		return check
	var updated_inventory := inventory.duplicate(true)
	var costs: Dictionary = check.costs
	for item_value in costs:
		var item_id := str(item_value)
		updated_inventory[item_id] = int(updated_inventory.get(item_id, 0)) - int(costs[item_value])
		if int(updated_inventory[item_id]) <= 0:
			updated_inventory.erase(item_id)
	var stable_id := _next_stable_id(camp_type)
	var object: MythboundsCampObject = CampObject.create(camp_type, stable_id, str(_definitions[camp_type].display_name))
	if object.stable_id.is_empty():
		var failed := check.duplicate(true)
		failed.merge({"success": false, "reason": "object_creation_failed"}, true)
		placement_failed.emit(camp_type, "object_creation_failed")
		return failed
	add_child(object)
	object.global_position = check.position
	object.rotation.y = rotation_y
	_active_objects[camp_type] = object
	inventory.clear()
	inventory.merge(updated_inventory, true)
	var result := check.duplicate(true)
	result.merge({
		"success": true,
		"reason": "placed",
		"stable_id": stable_id,
		"camp_object": object.get_summary(),
		"consumed": costs.duplicate(true),
	}, true)
	placement_succeeded.emit(camp_type, stable_id, result.duplicate(true))
	return result


func has_active_object(camp_type: String) -> bool:
	return _active_objects.has(camp_type) and is_instance_valid(_active_objects[camp_type])


func get_active_object(camp_type: String) -> MythboundsCampObject:
	return _active_objects.get(camp_type) as MythboundsCampObject


func get_active_types() -> PackedStringArray:
	var result := PackedStringArray()
	for camp_type in CAMP_TYPES:
		if has_active_object(camp_type):
			result.append(camp_type)
	return result


func remove_camp_object(camp_type: String) -> bool:
	if not has_active_object(camp_type):
		return false
	var object := get_active_object(camp_type)
	var stable_id := object.stable_id
	_active_objects.erase(camp_type)
	if object.get_parent() == self:
		remove_child(object)
	object.queue_free()
	camp_object_removed.emit(camp_type, stable_id)
	return true


func begin_preview(camp_type: String) -> Dictionary:
	if not has_camp_type(camp_type):
		return {"success": false, "reason": "unknown_camp_type", "camp_type": camp_type}
	if has_active_object(camp_type):
		return {"success": false, "reason": "type_already_active", "camp_type": camp_type}
	cancel_preview()
	_preview_type = camp_type
	_preview_surface.clear()
	_preview_check = {"success": false, "reason": "preview_waiting", "camp_type": camp_type}
	_preview_object = CampObject.create(camp_type, "preview_%s" % camp_type, str(_definitions[camp_type].display_name))
	_preview_object.name = "CampPlacementPreview"
	_preview_object.set_preview_mode(true, false)
	add_child(_preview_object)
	preview_started.emit(camp_type)
	return {"success": true, "reason": "preview_started", "camp_type": camp_type}


func update_preview(surface: Dictionary, actor_position: Vector3, inventory: Dictionary, rotation_y: float = 0.0) -> Dictionary:
	if _preview_type.is_empty() or not is_instance_valid(_preview_object):
		return {"success": false, "reason": "preview_not_active"}
	_preview_surface = surface.duplicate(true)
	_preview_check = get_placement_check(_preview_type, _preview_surface, actor_position, inventory)
	var position_value: Variant = surface.get("position", null)
	if position_value is Vector3 and (position_value as Vector3).is_finite():
		_preview_object.global_position = position_value
	_preview_object.rotation.y = rotation_y
	_preview_object.set_preview_mode(true, bool(_preview_check.get("success", false)))
	preview_updated.emit(_preview_type, _preview_check.duplicate(true))
	return _preview_check.duplicate(true)


func confirm_preview(actor_position: Vector3, inventory: Dictionary, rotation_y: float = 0.0) -> Dictionary:
	if _preview_type.is_empty():
		return {"success": false, "reason": "preview_not_active"}
	var camp_type := _preview_type
	var result := place(camp_type, _preview_surface, actor_position, inventory, rotation_y)
	if bool(result.get("success", false)):
		cancel_preview()
	return result


func cancel_preview() -> bool:
	if _preview_type.is_empty() and not is_instance_valid(_preview_object):
		return false
	var previous_type := _preview_type
	_preview_type = ""
	_preview_surface.clear()
	_preview_check.clear()
	if is_instance_valid(_preview_object):
		if _preview_object.get_parent() == self:
			remove_child(_preview_object)
		_preview_object.queue_free()
	_preview_object = null
	preview_cancelled.emit(previous_type)
	return true


func is_preview_active() -> bool:
	return not _preview_type.is_empty() and is_instance_valid(_preview_object)


func get_preview_type() -> String:
	return _preview_type


func get_preview_check() -> Dictionary:
	return _preview_check.duplicate(true)


func export_state() -> Dictionary:
	var objects: Array[Dictionary] = []
	for camp_type in CAMP_TYPES:
		if has_active_object(camp_type):
			objects.append(get_active_object(camp_type).export_data())
	return {"version": SAVE_VERSION, "objects": objects}


func import_state(data: Dictionary) -> Dictionary:
	var version := int(data.get("version", SAVE_VERSION))
	if version < 1 or version > SAVE_VERSION:
		var unsupported := {"success": false, "reason": "unsupported_version", "imported": 0, "skipped": []}
		state_imported.emit(unsupported.duplicate(true))
		return unsupported
	var candidates: Dictionary = {}
	var candidate_ids := PackedStringArray()
	var skipped: Array[Dictionary] = []
	var source: Variant = data.get("objects", null)
	if source == null:
		# Save v8 introduced an initially unversioned dictionary keyed by type.
		# Accept it once, then export the canonical versioned object array.
		var legacy_objects: Array[Dictionary] = []
		for legacy_type in CAMP_TYPES:
			if not data.has(legacy_type) or not data[legacy_type] is Dictionary:
				continue
			var legacy_entry: Dictionary = (data[legacy_type] as Dictionary).duplicate(true)
			legacy_entry["camp_type"] = str(legacy_entry.get("camp_type", legacy_entry.get("type", legacy_type)))
			legacy_entry["stable_id"] = str(legacy_entry.get("stable_id", "camp_%s_legacy" % legacy_type))
			legacy_objects.append(legacy_entry)
		source = legacy_objects
	if not source is Array:
		var invalid := {"success": false, "reason": "invalid_objects", "imported": 0, "skipped": []}
		state_imported.emit(invalid.duplicate(true))
		return invalid
	for value in source:
		if not value is Dictionary:
			skipped.append({"reason": "invalid_entry"})
			continue
		var entry: Dictionary = value
		var camp_type := str(entry.get("camp_type", ""))
		if not has_camp_type(camp_type):
			skipped.append({"reason": "unknown_camp_type", "camp_type": camp_type})
			continue
		if candidates.has(camp_type):
			skipped.append({"reason": "duplicate_type", "camp_type": camp_type})
			continue
		var stable_id := str(entry.get("stable_id", ""))
		if candidate_ids.has(stable_id):
			skipped.append({"reason": "duplicate_stable_id", "camp_type": camp_type, "stable_id": stable_id})
			continue
		var object := CampObject.new() as MythboundsCampObject
		if not object.import_data(entry):
			object.free()
			skipped.append({"reason": "invalid_object", "camp_type": camp_type})
			continue
		candidates[camp_type] = object
		candidate_ids.append(object.stable_id)
	cancel_preview()
	_clear_objects()
	for camp_type in CAMP_TYPES:
		if not candidates.has(camp_type):
			continue
		var object: MythboundsCampObject = candidates[camp_type]
		add_child(object)
		_active_objects[camp_type] = object
		_next_object_number = maxi(_next_object_number, _number_from_id(object.stable_id) + 1)
	var result := {"success": true, "reason": "imported", "imported": _active_objects.size(), "skipped": skipped}
	state_imported.emit(result.duplicate(true))
	return result


func _clear_objects() -> void:
	for camp_type in _active_objects.keys():
		var object: MythboundsCampObject = _active_objects[camp_type]
		if is_instance_valid(object):
			if object.get_parent() == self:
				remove_child(object)
			object.queue_free()
	_active_objects.clear()


func _next_stable_id(camp_type: String) -> String:
	var candidate := "camp_%s_%04d" % [camp_type, _next_object_number]
	_next_object_number += 1
	return candidate


func _number_from_id(stable_id: String) -> int:
	var parts := stable_id.split("_", false)
	return int(parts[parts.size() - 1]) if not parts.is_empty() else 0


func _normalize_costs(source: Variant) -> Dictionary:
	var result: Dictionary = {}
	if not source is Dictionary:
		return result
	for key_value in source:
		var item_id := str(key_value).strip_edges().to_lower()
		var count := maxi(0, int(source[key_value]))
		if not item_id.is_empty() and count > 0:
			result[item_id] = count
	return result
