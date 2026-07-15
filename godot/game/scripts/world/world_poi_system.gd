class_name MythboundsWorldPoiSystem
extends Node3D

## Streams one deterministic, data-driven point of interest together with every
## chunk touched by its footprint. The system deliberately owns no save state:
## callers resolve/persist the definition and provide build/unload callbacks.

signal poi_loaded(poi_id: String, instance: Node3D)
signal poi_unloaded(poi_id: String)
signal stats_changed(stats: Dictionary)

const DEFAULT_CHUNK_SIZE := 16
const MIN_FOOTPRINT_SIZE := 0.25
const EDGE_EPSILON := 0.0001

var poi_definition: Dictionary = {}
var chunk_size := DEFAULT_CHUNK_SIZE

var _chunk_world: Node
var _build_callback := Callable()
var _unload_callback := Callable()
var _covered_chunks: Array[Vector2i] = []
var _active_covered_chunks: Dictionary = {}
var _poi_instance: Node3D
var _build_count := 0
var _unload_count := 0
var _last_stats_fingerprint := ""
var _uses_detail_signals := false


func configure(
	chunk_world: Node,
	definition: Dictionary,
	build_callback: Callable,
	unload_callback: Callable = Callable()
) -> bool:
	if not _validate_definition(definition) or not build_callback.is_valid():
		return false
	_disconnect_chunk_world()
	_unload_poi()
	poi_definition = definition.duplicate(true)
	_chunk_world = chunk_world
	_build_callback = build_callback
	_unload_callback = unload_callback
	chunk_size = _resolve_chunk_size(chunk_world, definition)
	_covered_chunks = _calculate_covered_chunks(_footprint_rect(definition), chunk_size)
	_active_covered_chunks.clear()
	_connect_chunk_world()
	_reconcile_existing_chunks()
	_reconcile_poi()
	_emit_stats_if_changed()
	return true


func clear() -> void:
	_disconnect_chunk_world()
	_active_covered_chunks.clear()
	_unload_poi()
	poi_definition.clear()
	_covered_chunks.clear()
	_build_callback = Callable()
	_unload_callback = Callable()
	_emit_stats_if_changed()


func is_loaded() -> bool:
	return is_instance_valid(_poi_instance)


func get_loaded_instance() -> Node3D:
	return _poi_instance if is_instance_valid(_poi_instance) else null


func get_covered_chunk_coords() -> Array[Vector2i]:
	return _covered_chunks.duplicate()


func get_stats() -> Dictionary:
	return {
		"poi_id": str(poi_definition.get("id", "")),
		"covered_chunks": _covered_chunks.size(),
		"active_covered_chunks": _active_covered_chunks.size(),
		"loaded": is_loaded(),
		"build_count": _build_count,
		"unload_count": _unload_count,
	}


func _connect_chunk_world() -> void:
	if not is_instance_valid(_chunk_world):
		return
	_uses_detail_signals = _chunk_world.has_signal("chunk_detail_loaded") \
		and _chunk_world.has_signal("chunk_detail_unloaded") \
		and _chunk_world.has_method("get_detailed_chunk_coords")
	var loaded_callable := Callable(self, "_on_chunk_loaded")
	var unloaded_callable := Callable(self, "_on_chunk_unloaded")
	var loaded_signal := "chunk_detail_loaded" if _uses_detail_signals else "chunk_loaded"
	var unloaded_signal := "chunk_detail_unloaded" if _uses_detail_signals else "chunk_unloaded"
	if _chunk_world.has_signal(loaded_signal) and not _chunk_world.is_connected(loaded_signal, loaded_callable):
		_chunk_world.connect(loaded_signal, loaded_callable)
	if _chunk_world.has_signal(unloaded_signal) and not _chunk_world.is_connected(unloaded_signal, unloaded_callable):
		_chunk_world.connect(unloaded_signal, unloaded_callable)


func _disconnect_chunk_world() -> void:
	if not is_instance_valid(_chunk_world):
		_chunk_world = null
		return
	var loaded_callable := Callable(self, "_on_chunk_loaded")
	var unloaded_callable := Callable(self, "_on_chunk_unloaded")
	var loaded_signal := "chunk_detail_loaded" if _uses_detail_signals else "chunk_loaded"
	var unloaded_signal := "chunk_detail_unloaded" if _uses_detail_signals else "chunk_unloaded"
	if _chunk_world.has_signal(loaded_signal) and _chunk_world.is_connected(loaded_signal, loaded_callable):
		_chunk_world.disconnect(loaded_signal, loaded_callable)
	if _chunk_world.has_signal(unloaded_signal) and _chunk_world.is_connected(unloaded_signal, unloaded_callable):
		_chunk_world.disconnect(unloaded_signal, unloaded_callable)
	_chunk_world = null
	_uses_detail_signals = false


func _reconcile_existing_chunks() -> void:
	_active_covered_chunks.clear()
	if not is_instance_valid(_chunk_world) or not _chunk_world.has_method("get_active_chunk_coords"):
		return
	var active_variant: Variant = _chunk_world.call(
		"get_detailed_chunk_coords" if _uses_detail_signals else "get_active_chunk_coords"
	)
	if not active_variant is Array:
		return
	for coord_variant in active_variant:
		if coord_variant is Vector2i and _covered_chunks.has(coord_variant):
			_active_covered_chunks[coord_variant] = true


func _on_chunk_loaded(coord: Vector2i) -> void:
	if not _covered_chunks.has(coord):
		return
	_active_covered_chunks[coord] = true
	_reconcile_poi()


func _on_chunk_unloaded(coord: Vector2i) -> void:
	if not _active_covered_chunks.has(coord):
		return
	_active_covered_chunks.erase(coord)
	_reconcile_poi()


func _reconcile_poi() -> void:
	if _active_covered_chunks.is_empty():
		_unload_poi()
	else:
		_build_poi()
	_emit_stats_if_changed()


func _build_poi() -> void:
	if is_instance_valid(_poi_instance) or not _build_callback.is_valid():
		return
	var built_variant: Variant = _build_callback.call(poi_definition.duplicate(true))
	if not built_variant is Node3D:
		push_error("WorldPoiSystem: build callback did not return Node3D")
		return
	_poi_instance = built_variant as Node3D
	if _poi_instance.get_parent() == null:
		add_child(_poi_instance)
	_poi_instance.position = _world_position(poi_definition)
	_poi_instance.rotation.y = float(int(poi_definition.get("rotation_quarters", 0))) * PI * 0.5
	_poi_instance.set_meta("poi_id", str(poi_definition.get("id", "")))
	_poi_instance.set_meta("covered_chunks", _encode_coords(_covered_chunks))
	_build_count += 1
	poi_loaded.emit(str(poi_definition.get("id", "")), _poi_instance)


func _unload_poi() -> void:
	if not is_instance_valid(_poi_instance):
		_poi_instance = null
		return
	var instance := _poi_instance
	_poi_instance = null
	if _unload_callback.is_valid():
		_unload_callback.call(instance, poi_definition.duplicate(true))
	if is_instance_valid(instance):
		if instance.get_parent() != null:
			instance.get_parent().remove_child(instance)
		instance.queue_free()
	_unload_count += 1
	poi_unloaded.emit(str(poi_definition.get("id", "")))


func _validate_definition(definition: Dictionary) -> bool:
	if str(definition.get("id", "")).is_empty():
		return false
	var size := _footprint_size(definition)
	return size.x >= MIN_FOOTPRINT_SIZE and size.y >= MIN_FOOTPRINT_SIZE


func _resolve_chunk_size(chunk_world: Node, definition: Dictionary) -> int:
	var value := int(definition.get("chunk_size", DEFAULT_CHUNK_SIZE))
	if is_instance_valid(chunk_world):
		var candidate: Variant = chunk_world.get("chunk_size")
		if candidate != null:
			value = int(candidate)
	return maxi(1, value)


func _footprint_rect(definition: Dictionary) -> Rect2:
	var explicit_rect: Variant = definition.get("footprint_rect", null)
	if explicit_rect is Rect2:
		return explicit_rect
	var center := _world_position(definition)
	var size := _footprint_size(definition)
	return Rect2(Vector2(center.x, center.z) - size * 0.5, size)


func _footprint_size(definition: Dictionary) -> Vector2:
	var encoded: Variant = definition.get("footprint_size", null)
	if encoded is Vector2:
		return Vector2(maxf(MIN_FOOTPRINT_SIZE, encoded.x), maxf(MIN_FOOTPRINT_SIZE, encoded.y))
	if encoded is Array and encoded.size() >= 2:
		return Vector2(maxf(MIN_FOOTPRINT_SIZE, float(encoded[0])), maxf(MIN_FOOTPRINT_SIZE, float(encoded[1])))
	return Vector2(
		maxf(MIN_FOOTPRINT_SIZE, float(definition.get("footprint_x", 1.0))),
		maxf(MIN_FOOTPRINT_SIZE, float(definition.get("footprint_z", 1.0)))
	)


func _world_position(definition: Dictionary) -> Vector3:
	var encoded: Variant = definition.get("world_position", Vector3.ZERO)
	if encoded is Vector3:
		return encoded
	if encoded is Array and encoded.size() >= 3:
		return Vector3(float(encoded[0]), float(encoded[1]), float(encoded[2]))
	return Vector3.ZERO


func _calculate_covered_chunks(rect: Rect2, size: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var safe_end := rect.end - Vector2(EDGE_EPSILON, EDGE_EPSILON)
	var minimum := Vector2i(floori(rect.position.x / size), floori(rect.position.y / size))
	var maximum := Vector2i(floori(safe_end.x / size), floori(safe_end.y / size))
	for z in range(minimum.y, maximum.y + 1):
		for x in range(minimum.x, maximum.x + 1):
			result.append(Vector2i(x, z))
	return result


func _encode_coords(coords: Array[Vector2i]) -> Array[Array]:
	var encoded: Array[Array] = []
	for coord in coords:
		encoded.append([coord.x, coord.y])
	return encoded


func _emit_stats_if_changed() -> void:
	var stats := get_stats()
	var fingerprint := "%s:%d:%d:%s:%d:%d" % [
		stats.poi_id,
		stats.covered_chunks,
		stats.active_covered_chunks,
		str(stats.loaded),
		stats.build_count,
		stats.unload_count,
	]
	if fingerprint == _last_stats_fingerprint:
		return
	_last_stats_fingerprint = fingerprint
	stats_changed.emit(stats)
