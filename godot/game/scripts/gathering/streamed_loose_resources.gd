class_name CubeForgeStreamedLooseResources
extends Node3D

## Event-driven loose-resource streaming companion for CubeForgeChunkWorld.
## It owns two deterministic gathering nodes per loaded chunk and retains only
## their small state records after the chunk is unloaded.

const GatheringResource = preload("res://scripts/gathering/gathering_resource_node.gd")

const STATE_VERSION := 1
const RESOURCE_TYPES := ["loose_stone", "fallen_wood"]
const RESOURCE_MARGIN := 2.25
const MIN_RESOURCE_SPACING := 3.25

var _chunk_world: Node
var _chunk_roots: Dictionary = {}
var _resources_by_id: Dictionary = {}
var _resource_states: Dictionary = {}
var _expected_world_seed = null
var _uses_detail_signals := false


func _ready() -> void:
	set_process(false)


func bind_chunk_world(chunk_world: Node) -> bool:
	if not _is_valid_chunk_world(chunk_world):
		return false
	var incoming_seed := int(chunk_world.world_seed)
	if _expected_world_seed != null and int(_expected_world_seed) != incoming_seed:
		return false
	unbind_chunk_world()
	_chunk_world = chunk_world
	_expected_world_seed = incoming_seed
	_uses_detail_signals = _chunk_world.has_signal("chunk_detail_loaded") \
		and _chunk_world.has_signal("chunk_detail_unloaded") \
		and _chunk_world.has_method("get_detailed_chunk_coords")
	if _uses_detail_signals:
		_chunk_world.chunk_detail_loaded.connect(_on_chunk_loaded)
		_chunk_world.chunk_detail_unloaded.connect(_on_chunk_unloaded)
	else:
		_chunk_world.chunk_loaded.connect(_on_chunk_loaded)
		_chunk_world.chunk_unloaded.connect(_on_chunk_unloaded)
	var loaded_coords: Array = _chunk_world.get_detailed_chunk_coords() \
		if _uses_detail_signals else _chunk_world.get_active_chunk_coords()
	for coord in loaded_coords:
		_on_chunk_loaded(coord)
	return true


func unbind_chunk_world() -> void:
	if is_instance_valid(_chunk_world):
		if _uses_detail_signals:
			if _chunk_world.chunk_detail_loaded.is_connected(_on_chunk_loaded):
				_chunk_world.chunk_detail_loaded.disconnect(_on_chunk_loaded)
			if _chunk_world.chunk_detail_unloaded.is_connected(_on_chunk_unloaded):
				_chunk_world.chunk_detail_unloaded.disconnect(_on_chunk_unloaded)
		else:
			if _chunk_world.chunk_loaded.is_connected(_on_chunk_loaded):
				_chunk_world.chunk_loaded.disconnect(_on_chunk_loaded)
			if _chunk_world.chunk_unloaded.is_connected(_on_chunk_unloaded):
				_chunk_world.chunk_unloaded.disconnect(_on_chunk_unloaded)
	for coord_variant in _chunk_roots.keys():
		_remove_chunk(coord_variant, true)
	_chunk_world = null
	_uses_detail_signals = false


func get_resource_count() -> int:
	return _resources_by_id.size()


func get_loaded_chunk_coords() -> Array[Vector2i]:
	var coords: Array[Vector2i] = []
	for coord_variant in _chunk_roots.keys():
		coords.append(coord_variant)
	coords.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x < b.x or (a.x == b.x and a.y < b.y)
	)
	return coords


func get_resource(stable_id: String):
	var resource = _resources_by_id.get(stable_id)
	return resource if is_instance_valid(resource) else null


func get_resource_ids_for_chunk(coord: Vector2i) -> PackedStringArray:
	var ids := PackedStringArray()
	for resource_type in RESOURCE_TYPES:
		var stable_id := _stable_id(resource_type, coord)
		if _resources_by_id.has(stable_id):
			ids.append(stable_id)
	return ids


func get_chunk_snapshot(coord: Vector2i) -> Array[Dictionary]:
	var snapshot: Array[Dictionary] = []
	for stable_id in get_resource_ids_for_chunk(coord):
		var resource = get_resource(stable_id)
		if resource == null:
			continue
		snapshot.append({
			"stable_id": resource.stable_id,
			"resource_type": resource.resource_type,
			"position": resource.global_position,
			"depleted": resource.is_depleted,
			"harvest_count": resource.harvest_count,
		})
	return snapshot


func export_state() -> Dictionary:
	for resource_variant in _resources_by_id.values():
		if is_instance_valid(resource_variant):
			_capture_resource(resource_variant)
	var entries: Array[Dictionary] = []
	var stable_ids: Array = _resource_states.keys()
	stable_ids.sort()
	for stable_id_variant in stable_ids:
		entries.append((_resource_states[stable_id_variant] as Dictionary).duplicate(true))
	return {
		"version": STATE_VERSION,
		"world_seed": int(_expected_world_seed) if _expected_world_seed != null else 0,
		"resources": entries,
	}


func import_state(payload: Dictionary) -> bool:
	if int(payload.get("version", 0)) != STATE_VERSION:
		return false
	var imported_seed := int(payload.get("world_seed", 0))
	if imported_seed == 0:
		return false
	if is_instance_valid(_chunk_world) and imported_seed != int(_chunk_world.world_seed):
		return false
	var entries_variant: Variant = payload.get("resources", [])
	if not entries_variant is Array:
		return false
	var imported_states := {}
	for entry_variant in entries_variant:
		if not entry_variant is Dictionary:
			continue
		var sanitized := _sanitize_state_entry(entry_variant)
		if sanitized.is_empty():
			continue
		imported_states[sanitized.stable_id] = sanitized
	_expected_world_seed = imported_seed
	_resource_states = imported_states
	for resource_variant in _resources_by_id.values():
		if is_instance_valid(resource_variant):
			_apply_saved_state(resource_variant)
	return true


func _exit_tree() -> void:
	unbind_chunk_world()


func _on_chunk_loaded(coord: Vector2i) -> void:
	if not is_instance_valid(_chunk_world) or _chunk_roots.has(coord):
		return
	var root := Node3D.new()
	root.name = "LooseResources_%s_%s" % [_encode_coord(coord.x), _encode_coord(coord.y)]
	add_child(root)
	_chunk_roots[coord] = root

	var positions := _positions_for_chunk(coord)
	for resource_type in RESOURCE_TYPES:
		var stable_id := _stable_id(resource_type, coord)
		var resource = GatheringResource.create_from_preset(resource_type, stable_id)
		resource.add_to_group("gathering_resources")
		root.add_child(resource)
		resource.global_position = positions[resource_type]
		_resources_by_id[stable_id] = resource
		_apply_saved_state(resource)


func _on_chunk_unloaded(coord: Vector2i) -> void:
	_remove_chunk(coord, true)


func _remove_chunk(coord: Vector2i, preserve_state: bool) -> void:
	var root: Node3D = _chunk_roots.get(coord)
	if root == null:
		return
	for stable_id in get_resource_ids_for_chunk(coord):
		var resource = get_resource(stable_id)
		if resource != null and preserve_state:
			_capture_resource(resource)
		_resources_by_id.erase(stable_id)
	_chunk_roots.erase(coord)
	if is_instance_valid(root):
		if root.get_parent() != null:
			root.get_parent().remove_child(root)
		root.queue_free()


func _capture_resource(resource: Node) -> void:
	var exported: Dictionary = resource.export_data()
	var sanitized := _sanitize_state_entry(exported)
	if not sanitized.is_empty():
		_resource_states[resource.stable_id] = sanitized


func _apply_saved_state(resource: Node) -> void:
	var saved: Dictionary = _resource_states.get(resource.stable_id, {})
	if saved.is_empty() or str(saved.get("resource_type", "")) != resource.resource_type:
		return
	var deterministic_position: Vector3 = resource.global_position
	var normalized: Dictionary = resource.export_data()
	normalized["version"] = GatheringResource.DATA_VERSION
	normalized["state"] = (saved.get("state", {}) as Dictionary).duplicate(true)
	resource.import_data(normalized)
	resource.global_position = deterministic_position


func _sanitize_state_entry(entry: Dictionary) -> Dictionary:
	var stable_id := str(entry.get("stable_id", ""))
	var resource_type := str(entry.get("resource_type", ""))
	if not _is_valid_id(stable_id) or not RESOURCE_TYPES.has(resource_type):
		return {}
	if not stable_id.begins_with("%s_" % resource_type):
		return {}
	var state_variant: Variant = entry.get("state", {})
	if not state_variant is Dictionary:
		return {}
	var state: Dictionary = state_variant
	var normalized_state := {
		"depleted": bool(state.get("depleted", false)),
		"respawn_remaining": maxf(0.0, float(state.get("respawn_remaining", 0.0))),
		"harvest_count": maxi(0, int(state.get("harvest_count", 0))),
	}
	if state.has("saved_at_unix"):
		normalized_state["saved_at_unix"] = clampi(
			int(state.get("saved_at_unix", 0)),
			0,
			GatheringResource.MAX_SUPPORTED_UNIX_TIME
		)
	return {
		"stable_id": stable_id,
		"resource_type": resource_type,
		"state": normalized_state,
	}


func _positions_for_chunk(coord: Vector2i) -> Dictionary:
	var positions := {}
	for index in range(RESOURCE_TYPES.size()):
		var resource_type: String = RESOURCE_TYPES[index]
		var rng := RandomNumberGenerator.new()
		rng.seed = _resource_seed(coord, index + 1)
		var local_x := rng.randf_range(RESOURCE_MARGIN, float(_chunk_world.chunk_size) - RESOURCE_MARGIN)
		var local_z := rng.randf_range(RESOURCE_MARGIN, float(_chunk_world.chunk_size) - RESOURCE_MARGIN)
		var world_position := Vector3(
			float(coord.x * int(_chunk_world.chunk_size)) + local_x,
			0.0,
			float(coord.y * int(_chunk_world.chunk_size)) + local_z
		)
		if index > 0:
			var previous: Vector3 = positions[RESOURCE_TYPES[index - 1]]
			if Vector2(previous.x, previous.z).distance_to(Vector2(world_position.x, world_position.z)) < MIN_RESOURCE_SPACING:
				local_x = float(_chunk_world.chunk_size) - local_x
				local_z = float(_chunk_world.chunk_size) - local_z
				world_position.x = float(coord.x * int(_chunk_world.chunk_size)) + local_x
				world_position.z = float(coord.y * int(_chunk_world.chunk_size)) + local_z
		world_position.y = float(_chunk_world.get_terrain_height_at_world(world_position))
		positions[resource_type] = world_position
	return positions


func _resource_seed(coord: Vector2i, salt: int) -> int:
	var value := int(_chunk_world.world_seed) & 0x7fffffff
	value = (value * 1103515245 + coord.x * 374761393 + 12345) & 0x7fffffff
	value = (value * 1103515245 + coord.y * 668265263 + salt * 982451653) & 0x7fffffff
	return maxi(1, value)


func _stable_id(resource_type: String, coord: Vector2i) -> String:
	return "%s_x%s_z%s_0" % [resource_type, _encode_coord(coord.x), _encode_coord(coord.y)]


func _encode_coord(value: int) -> String:
	return "n%d" % absi(value) if value < 0 else "p%d" % value


func _is_valid_chunk_world(candidate: Node) -> bool:
	return is_instance_valid(candidate) \
		and candidate.has_signal("chunk_loaded") \
		and candidate.has_signal("chunk_unloaded") \
		and candidate.has_method("get_active_chunk_coords") \
		and candidate.has_method("get_terrain_height_at_world")


func _is_valid_id(value: String) -> bool:
	if value.is_empty():
		return false
	var regex := RegEx.new()
	regex.compile(GatheringResource.ID_PATTERN)
	return regex.search(value) != null
