class_name SettlementCatalog
extends RefCounted

## Data bridge and deterministic resolver for CubeForge settlement records.
## Persistent seeds use an explicit FNV-1a mixer, never Godot's hash().

const DEFAULT_CHUNK_SIZE := 16

const FALLBACK_SETTLEMENT := {
	"id": "first_hearth",
	"name": "First Hearth",
	"settlement_type": "racial",
	"placement_mode": "fixed",
	"host_race": "purrianie",
	"resident_race_weights": "purrianie, 100",
	"population_min": 5,
	"population_max": 5,
	"fixed_chunk_x": -7,
	"fixed_chunk_z": 5,
	"bounds_radius": 56,
	"footprint_size": [112.0, 100.0],
	"seed_salt": 251,
	"generation_version": 2,
	"visual_set": "purrian_amberwood_v1",
	"enabled": "yes",
}

const FALLBACK_NPCS := [
	{"id": "first_hearth_trainer", "settlement": "first_hearth", "display_name": "Trainer Ruun", "service_type": "trainer", "poi_id": "trainer_yard", "respec_cost": 10, "seed_salt": 11, "enabled": "yes"},
	{"id": "first_hearth_recipe_merchant", "settlement": "first_hearth", "display_name": "Recipe Merchant Lumi", "service_type": "recipe_merchant", "poi_id": "recipe_stall", "offer_recipes": "trailkeeper_tonic", "seed_salt": 23, "enabled": "yes"},
	{"id": "first_hearth_blacksmith", "settlement": "first_hearth", "display_name": "Blacksmith Orr", "service_type": "blacksmith", "poi_id": "forge", "station_type": "anvil", "seed_salt": 37, "enabled": "yes"},
	{"id": "first_hearth_merchant", "settlement": "first_hearth", "display_name": "Provisioner Nemi", "service_type": "general_merchant", "poi_id": "general_stall", "offer_items": "fiolka_wody, material_lniany, mikstura_leczenia", "price_multiplier": 1.0, "seed_salt": 41, "enabled": "yes"},
]


static func get_first_enabled(database: Node = null) -> Dictionary:
	if database != null and database.has_method("get_all"):
		for value in database.get_all("settlements"):
			if value is Dictionary and _enabled(value):
				return (value as Dictionary).duplicate(true)
	return FALLBACK_SETTLEMENT.duplicate(true)


static func get_npcs(database: Node, settlement_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var source: Array = database.get_all("settlement_npcs") if database != null and database.has_method("get_all") else FALLBACK_NPCS
	for value in source:
		if not value is Dictionary:
			continue
		var entry: Dictionary = value
		if str(entry.get("settlement", "")) == settlement_id and _enabled(entry):
			result.append(entry.duplicate(true))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
	return result


static func resolve(definition: Dictionary, world_seed: int, saved_instance: Dictionary = {}, chunk_size: int = DEFAULT_CHUNK_SIZE) -> Dictionary:
	var settlement_id := str(definition.get("id", ""))
	if settlement_id.is_empty():
		return {}
	if not saved_instance.is_empty() and str(saved_instance.get("settlement_id", settlement_id)) == settlement_id:
		return _normalize_saved(definition, saved_instance, chunk_size)
	var chunk_x := int(definition.get("fixed_chunk_x", -3))
	var chunk_z := int(definition.get("fixed_chunk_z", 2))
	var generation_version := maxi(1, int(definition.get("generation_version", 1)))
	var seed := stable_seed([
		str(world_seed), settlement_id, str(chunk_x), str(chunk_z),
		str(definition.get("seed_salt", 0)), str(generation_version),
	])
	var rotation_quarters := posmod(seed, 4)
	var position := Vector3((chunk_x + 0.5) * chunk_size, 0.0, (chunk_z + 0.5) * chunk_size)
	return _make_instance(definition, position, chunk_x, chunk_z, rotation_quarters, seed, generation_version)


static func stable_seed(parts: Array[String]) -> int:
	var value: int = 2166136261
	for byte in "|".join(parts).to_utf8_buffer():
		value = ((value ^ int(byte)) * 16777619) & 0x7fffffff
	return value


static func footprint(instance: Dictionary) -> Rect2:
	var position := _decode_position(instance.get("position", [0.0, 0.0, 0.0]))
	var size := _decode_size(instance.get("footprint_size", []),
		Vector2.ONE * maxf(8.0, float(instance.get("bounds_radius", 10.0))) * 2.0)
	return Rect2(Vector2(position.x, position.z) - size * 0.5, size)


static func _make_instance(definition: Dictionary, position: Vector3, chunk_x: int, chunk_z: int, rotation_quarters: int, seed: int, generation_version: int) -> Dictionary:
	var fallback_size := Vector2.ONE * maxf(8.0, float(definition.get("bounds_radius", 10.0))) * 2.0
	var footprint_size := _decode_size(definition.get("footprint_size", []), fallback_size)
	return {
		"id": str(definition.get("id", "")),
		"settlement_id": str(definition.get("id", "")),
		"template_name": str(definition.get("name", "Settlement")),
		"anchor_chunk": [chunk_x, chunk_z],
		"position": [position.x, position.y, position.z],
		"world_position": [position.x, position.y, position.z],
		"rotation_quarters": posmod(rotation_quarters, 4),
		"variant_seed": seed,
		"generation_version": generation_version,
		"bounds_radius": maxf(4.0, float(definition.get("bounds_radius", 10.0))),
		"footprint_size": [footprint_size.x, footprint_size.y],
		"discovered": false,
	}


static func _normalize_saved(definition: Dictionary, saved: Dictionary, chunk_size: int) -> Dictionary:
	var anchor: Array = saved.get("anchor_chunk", [int(definition.get("fixed_chunk_x", -3)), int(definition.get("fixed_chunk_z", 2))])
	var chunk_x := int(anchor[0]) if anchor.size() >= 2 else int(definition.get("fixed_chunk_x", -3))
	var chunk_z := int(anchor[1]) if anchor.size() >= 2 else int(definition.get("fixed_chunk_z", 2))
	var fallback_position := Vector3((chunk_x + 0.5) * chunk_size, 0.0, (chunk_z + 0.5) * chunk_size)
	var definition_version := maxi(1, int(definition.get("generation_version", 1)))
	var saved_version := maxi(1, int(saved.get("generation_version", 1)))
	# Zmiana rozmiaru i polozenia osady jest migracja generacji. Stary zapis
	# zachowuje odkrycie, ale nie moze kotwiczyc ogromnej wioski na spawnie.
	var position := fallback_position if saved_version < definition_version else _decode_position(
		saved.get("position", [fallback_position.x, fallback_position.y, fallback_position.z]))
	var normalized := _make_instance(
		definition,
		position,
		chunk_x,
		chunk_z,
		int(saved.get("rotation_quarters", 0)),
		int(saved.get("variant_seed", 1)),
		int(saved.get("generation_version", definition.get("generation_version", 1)))
	)
	normalized["discovered"] = bool(saved.get("discovered", false))
	return normalized


static func _decode_size(value: Variant, fallback: Vector2) -> Vector2:
	if value is Vector2:
		return Vector2(maxf(0.25, value.x), maxf(0.25, value.y))
	if value is Array and value.size() >= 2:
		return Vector2(maxf(0.25, float(value[0])), maxf(0.25, float(value[1])))
	return fallback


static func _decode_position(value: Variant) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return Vector3.ZERO


static func _enabled(entry: Dictionary) -> bool:
	var value := str(entry.get("enabled", "yes")).to_lower()
	return value not in ["no", "false", "0", "disabled"]
