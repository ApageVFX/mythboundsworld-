class_name CubeForgeDangerRegionSystem
extends RefCounted

## Deterministyczne pierścienie zagrożenia. Poziom świata rośnie z odległością,
## lecz respektuje autorskie widełki stworzenia i tylko lekko koryguje się do gracza.

const FALLBACK_REGIONS := [
	{"id": "trailhead_green", "display_name": "Trailhead Green", "distance_min": 0.0, "distance_max": 31.99, "level_min": 1, "level_max": 2, "player_correction": 1, "enabled": "yes"},
	{"id": "amber_wilds", "display_name": "Amber Wilds", "distance_min": 32.0, "distance_max": 63.99, "level_min": 2, "level_max": 4, "player_correction": 1, "enabled": "yes"},
	{"id": "whispering_verge", "display_name": "Whispering Verge", "distance_min": 64.0, "distance_max": 95.99, "level_min": 4, "level_max": 6, "player_correction": 1, "enabled": "yes"},
	{"id": "deepwild", "display_name": "Deepwild", "distance_min": 96.0, "distance_max": 100000.0, "level_min": 6, "level_max": 8, "player_correction": 1, "enabled": "yes"},
]

var _regions: Array[Dictionary] = []


func _init(definitions: Array = []) -> void:
	configure(definitions)


func configure(definitions: Array) -> void:
	_regions.clear()
	var source: Array = definitions if not definitions.is_empty() else FALLBACK_REGIONS
	for value in source:
		if not value is Dictionary or not _enabled(value):
			continue
		var entry: Dictionary = value
		var region_id := str(entry.get("id", ""))
		if region_id.is_empty():
			continue
		var minimum := maxf(0.0, float(entry.get("distance_min", 0.0)))
		var maximum := maxf(minimum, float(entry.get("distance_max", minimum)))
		_regions.append({
			"id": region_id,
			"display_name": str(entry.get("display_name", entry.get("name", region_id))),
			"distance_min": minimum,
			"distance_max": maximum,
			"level_min": maxi(1, int(entry.get("level_min", 1))),
			"level_max": maxi(1, int(entry.get("level_max", entry.get("level_min", 1)))),
			"player_correction": maxi(0, int(entry.get("player_correction", 1))),
		})
	_regions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.distance_min) < float(b.distance_min))


func get_regions() -> Array[Dictionary]:
	return _regions.duplicate(true)


func get_region(world_position: Vector3) -> Dictionary:
	if _regions.is_empty():
		configure([])
	var distance := Vector2(world_position.x, world_position.z).length()
	for region in _regions:
		if distance >= float(region.distance_min) and distance <= float(region.distance_max):
			var result := region.duplicate(true)
			result["distance"] = distance
			return result
	var nearest: Dictionary = _regions.back() if distance > float(_regions.back().distance_max) else _regions.front()
	var fallback := nearest.duplicate(true)
	fallback["distance"] = distance
	return fallback


func resolve_enemy_level(world_position: Vector3, creature: Dictionary = {}, player_level: int = 1) -> int:
	var region := get_region(world_position)
	var region_min := int(region.get("level_min", 1))
	var region_max := maxi(region_min, int(region.get("level_max", region_min)))
	var span := maxf(0.001, float(region.get("distance_max", 1.0)) - float(region.get("distance_min", 0.0)))
	var progress := clampf((float(region.get("distance", 0.0)) - float(region.get("distance_min", 0.0))) / span, 0.0, 1.0)
	var world_level := clampi(int(round(lerpf(float(region_min), float(region_max), progress))), region_min, region_max)
	var correction := int(region.get("player_correction", 1))
	world_level = clampi(clampi(player_level, world_level - correction, world_level + correction), region_min, region_max)
	var authored_min := maxi(1, int(creature.get("level_min", region_min)))
	var authored_max := maxi(authored_min, int(creature.get("level_max", region_max)))
	return clampi(world_level, authored_min, authored_max)


func get_snapshot(world_position: Vector3, player_level: int = 1) -> Dictionary:
	var region := get_region(world_position)
	return {
		"id": str(region.get("id", "")),
		"display_name": str(region.get("display_name", "Unknown region")),
		"distance": float(region.get("distance", 0.0)),
		"level_min": int(region.get("level_min", 1)),
		"level_max": int(region.get("level_max", 1)),
		"suggested_level": resolve_enemy_level(world_position, {}, player_level),
	}


static func _enabled(entry: Dictionary) -> bool:
	return str(entry.get("enabled", "yes")).to_lower() not in ["no", "false", "0", "disabled"]
