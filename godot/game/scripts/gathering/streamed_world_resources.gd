class_name CubeForgeStreamedWorldResources
extends Node3D

## Data-driven, event-driven regional resources. Only detailed chunks own visual
## nodes; unloaded chunks retain compact harvesting state records.

const GatheringResource = preload("res://scripts/gathering/gathering_resource_node.gd")
const SettlementCatalog = preload("res://scripts/world/settlement_catalog.gd")

const STATE_VERSION := 1
const RESOURCE_MARGIN := 2.4

var _definitions: Array[Dictionary] = []
var _definitions_by_id: Dictionary = {}
var _chunk_world: Node
var _danger_regions: RefCounted
var _chunk_roots: Dictionary = {}
var _resources_by_id: Dictionary = {}
var _resource_states: Dictionary = {}
var _expected_world_seed = null


func _ready() -> void:
	set_process(false)


func configure(definitions: Array, danger_regions: RefCounted = null) -> void:
	_definitions.clear()
	_definitions_by_id.clear()
	_danger_regions = danger_regions
	for value in definitions:
		if not value is Dictionary:
			continue
		var entry: Dictionary = value
		var resource_id := str(entry.get("id", ""))
		if resource_id.is_empty() or not _enabled(entry):
			continue
		var normalized := entry.duplicate(true)
		normalized["yields"] = _parse_yields(entry.get("yields", []))
		normalized["required_items"] = _parse_item_counts(entry.get("required_items", {}))
		_definitions.append(normalized)
		_definitions_by_id[resource_id] = normalized
	_definitions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.id) < str(b.id))


func bind_chunk_world(chunk_world: Node) -> bool:
	if not _is_valid_chunk_world(chunk_world):
		return false
	var incoming_seed := int(chunk_world.world_seed)
	if _expected_world_seed != null and int(_expected_world_seed) != incoming_seed:
		return false
	unbind_chunk_world()
	_chunk_world = chunk_world
	_expected_world_seed = incoming_seed
	_chunk_world.chunk_detail_loaded.connect(_on_chunk_loaded)
	_chunk_world.chunk_detail_unloaded.connect(_on_chunk_unloaded)
	for coord in _chunk_world.get_detailed_chunk_coords():
		_on_chunk_loaded(coord)
	return true


func unbind_chunk_world() -> void:
	if is_instance_valid(_chunk_world):
		if _chunk_world.chunk_detail_loaded.is_connected(_on_chunk_loaded):
			_chunk_world.chunk_detail_loaded.disconnect(_on_chunk_loaded)
		if _chunk_world.chunk_detail_unloaded.is_connected(_on_chunk_unloaded):
			_chunk_world.chunk_detail_unloaded.disconnect(_on_chunk_unloaded)
	for coord in _chunk_roots.keys():
		_remove_chunk(coord, true)
	_chunk_world = null


func get_resource_count() -> int:
	return _resources_by_id.size()


func get_resource(stable_id: String):
	var resource = _resources_by_id.get(stable_id)
	return resource if is_instance_valid(resource) else null


func get_chunk_snapshot(coord: Vector2i) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for resource_variant in _resources_by_id.values():
		if not is_instance_valid(resource_variant) or resource_variant.get_meta("chunk_coord", Vector2i.ZERO) != coord:
			continue
		result.append({"stable_id": resource_variant.stable_id, "resource_type": resource_variant.resource_type, "position": resource_variant.global_position, "depleted": resource_variant.is_depleted})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.stable_id) < str(b.stable_id))
	return result


func export_state() -> Dictionary:
	for resource in _resources_by_id.values():
		if is_instance_valid(resource):
			_capture_resource(resource)
	var entries: Array[Dictionary] = []
	var ids: Array = _resource_states.keys()
	ids.sort()
	for stable_id in ids:
		entries.append((_resource_states[stable_id] as Dictionary).duplicate(true))
	return {"version": STATE_VERSION, "world_seed": int(_expected_world_seed) if _expected_world_seed != null else 0, "resources": entries}


func import_state(payload: Dictionary) -> bool:
	if int(payload.get("version", 0)) != STATE_VERSION:
		return false
	var incoming_seed := int(payload.get("world_seed", 0))
	if incoming_seed == 0 or (is_instance_valid(_chunk_world) and incoming_seed != int(_chunk_world.world_seed)):
		return false
	var entries: Variant = payload.get("resources", [])
	if not entries is Array:
		return false
	var imported := {}
	for value in entries:
		if not value is Dictionary:
			continue
		var stable_id := str(value.get("stable_id", ""))
		var resource_type := str(value.get("resource_type", ""))
		if stable_id.is_empty() or not _definitions_by_id.has(resource_type):
			continue
		imported[stable_id] = (value as Dictionary).duplicate(true)
	_expected_world_seed = incoming_seed
	_resource_states = imported
	for resource in _resources_by_id.values():
		if is_instance_valid(resource):
			_apply_saved_state(resource)
	return true


func _exit_tree() -> void:
	unbind_chunk_world()


func _on_chunk_loaded(coord: Vector2i) -> void:
	if not is_instance_valid(_chunk_world) or _chunk_roots.has(coord):
		return
	var root := Node3D.new()
	root.name = "RegionalResources_%s_%s" % [_encode_coord(coord.x), _encode_coord(coord.y)]
	add_child(root)
	_chunk_roots[coord] = root
	for definition in _definitions:
		if not _definition_matches_chunk(definition, coord):
			continue
		var stable_id := _stable_id(str(definition.id), coord)
		var resource = GatheringResource.create_from_definition(definition, stable_id)
		resource.add_to_group("gathering_resources")
		resource.set_meta("chunk_coord", coord)
		root.add_child(resource)
		resource.global_position = _position_for_definition(definition, coord)
		if str(definition.get("placement", "chunk")) == "chunk" and _inside_exclusion(resource.global_position):
			resource.queue_free()
			continue
		_resources_by_id[stable_id] = resource
		_apply_saved_state(resource)


func _on_chunk_unloaded(coord: Vector2i) -> void:
	_remove_chunk(coord, true)


func _remove_chunk(coord: Vector2i, preserve_state: bool) -> void:
	var root: Node3D = _chunk_roots.get(coord)
	if root == null:
		return
	for child in root.get_children():
		if not child is Node or not child.has_method("export_data"):
			continue
		if preserve_state:
			_capture_resource(child)
		_resources_by_id.erase(str(child.stable_id))
	_chunk_roots.erase(coord)
	if is_instance_valid(root):
		root.queue_free()


func _definition_matches_chunk(definition: Dictionary, coord: Vector2i) -> bool:
	var placement := str(definition.get("placement", "chunk"))
	if placement == "settlement_well":
		return coord == Vector2i(int(definition.get("fixed_chunk_x", -3)), int(definition.get("fixed_chunk_z", 2)))
	var center := Vector3((coord.x + 0.5) * float(_chunk_world.chunk_size), 0.0, (coord.y + 0.5) * float(_chunk_world.chunk_size))
	var allowed_regions := _csv(definition.get("danger_regions", ""))
	if not allowed_regions.is_empty() and is_instance_valid(_danger_regions):
		var region_id := str(_danger_regions.call("get_region", center).get("id", ""))
		if region_id not in allowed_regions:
			return false
	var chance := clampf(float(definition.get("spawn_chance", 1.0)), 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = SettlementCatalog.stable_seed([str(_chunk_world.world_seed), str(definition.id), str(coord.x), str(coord.y), "spawn"])
	return rng.randf() <= chance


func _position_for_definition(definition: Dictionary, coord: Vector2i) -> Vector3:
	var placement := str(definition.get("placement", "chunk"))
	var position: Vector3
	if placement == "settlement_well":
		position = Vector3((coord.x + 0.5) * float(_chunk_world.chunk_size), 0.0, (coord.y + 0.5) * float(_chunk_world.chunk_size))
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = SettlementCatalog.stable_seed([str(_chunk_world.world_seed), str(definition.id), str(coord.x), str(coord.y), "position"])
		position = Vector3(
			coord.x * float(_chunk_world.chunk_size) + rng.randf_range(RESOURCE_MARGIN, float(_chunk_world.chunk_size) - RESOURCE_MARGIN),
			0.0,
			coord.y * float(_chunk_world.chunk_size) + rng.randf_range(RESOURCE_MARGIN, float(_chunk_world.chunk_size) - RESOURCE_MARGIN)
		)
	position.y = float(_chunk_world.get_terrain_height_at_world(position)) + 0.02
	return position


func _inside_exclusion(position: Vector3) -> bool:
	for rect in _chunk_world.decoration_exclusion_rects:
		if rect.has_point(Vector2(position.x, position.z)):
			return true
	return false


func _capture_resource(resource: Node) -> void:
	_resource_states[str(resource.stable_id)] = resource.export_data()


func _apply_saved_state(resource: Node) -> void:
	var saved: Dictionary = _resource_states.get(str(resource.stable_id), {})
	if saved.is_empty() or str(saved.get("resource_type", "")) != str(resource.resource_type):
		return
	var deterministic_position: Vector3 = resource.global_position
	resource.import_data(saved)
	resource.global_position = deterministic_position


func _stable_id(resource_id: String, coord: Vector2i) -> String:
	return "%s_x%s_z%s_0" % [resource_id, _encode_coord(coord.x), _encode_coord(coord.y)]


func _encode_coord(value: int) -> String:
	return "n%d" % absi(value) if value < 0 else "p%d" % value


func _csv(value: Variant) -> PackedStringArray:
	var result := PackedStringArray()
	for part in str(value).split(",", false):
		var clean := part.strip_edges()
		if not clean.is_empty():
			result.append(clean)
	return result


func _parse_item_counts(value: Variant) -> Dictionary:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	var result := {}
	for line in str(value).split("\n", false):
		var parts := line.split(",", false)
		if parts.size() >= 2:
			result[parts[0].strip_edges()] = maxi(1, int(parts[1].strip_edges()))
	return result


func _parse_yields(value: Variant) -> Array[Dictionary]:
	if value is Array:
		return (value as Array).duplicate(true)
	var result: Array[Dictionary] = []
	for line in str(value).split("\n", false):
		var parts := line.split(",", false)
		if parts.size() >= 2:
			result.append({"item_id": parts[0].strip_edges(), "min_count": maxi(1, int(parts[1].strip_edges())), "max_count": maxi(1, int(parts[2].strip_edges())) if parts.size() >= 3 else maxi(1, int(parts[1].strip_edges())), "chance": clampf(float(parts[3].strip_edges()), 0.0, 1.0) if parts.size() >= 4 else 1.0})
	return result


func _is_valid_chunk_world(candidate: Node) -> bool:
	return is_instance_valid(candidate) and candidate.has_signal("chunk_detail_loaded") and candidate.has_signal("chunk_detail_unloaded") and candidate.has_method("get_detailed_chunk_coords") and candidate.has_method("get_terrain_height_at_world")


static func _enabled(entry: Dictionary) -> bool:
	return str(entry.get("enabled", "yes")).to_lower() not in ["no", "false", "0", "disabled"]
