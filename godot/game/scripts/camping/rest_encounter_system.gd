class_name RestEncounterSystem
extends Node

## Deterministic decision layer for sleep interruptions. It never spawns world
## actors and owns no frame callback; callers decide how to present an outcome.

signal check_resolved(result: Dictionary)
signal state_imported(result: Dictionary)

const SAVE_VERSION := 1
const OUTCOMES := ["none", "animal", "patrol"]
const BASE_INTERRUPTION_CHANCE := 0.28
const MAX_INTERRUPTION_CHANCE := 0.85
const PATROL_SHARE := 0.32
const RISK_PRECISION := 10000

const CAMP_RISK_MULTIPLIERS := {
	"campfire": 1.10,
	"bedroll": 1.00,
	"tent": 0.65,
}

const CAMP_TYPE_ALIASES := {
	"campfire": "campfire",
	"campfire_kit": "campfire",
	"bedroll": "bedroll",
	"travel_bedroll": "bedroll",
	"tent": "tent",
	"trail_tent": "tent",
}

var _resolved: Dictionary = {}


func _ready() -> void:
	set_process(false)


func resolve_sleep_check(world_seed: int, biome_id: String, biome_risk_multiplier: float, camp_type: String, sleep_check_index: int) -> Dictionary:
	var input_check := _validate_input(biome_id, biome_risk_multiplier, camp_type, sleep_check_index)
	if not bool(input_check.success):
		return input_check
	var canonical_type := str(input_check.camp_type)
	var canonical_biome := str(input_check.biome_id)
	var risk_units := int(input_check.risk_units)
	var key := make_check_key(world_seed, canonical_biome, float(risk_units) / RISK_PRECISION, canonical_type, sleep_check_index)
	if _resolved.has(key):
		return (_resolved[key] as Dictionary).duplicate(true)
	var result := _calculate_result(world_seed, canonical_biome, risk_units, canonical_type, sleep_check_index, key)
	_resolved[key] = result.duplicate(true)
	check_resolved.emit(result.duplicate(true))
	return result


func has_resolved_check(world_seed: int, biome_id: String, biome_risk_multiplier: float, camp_type: String, sleep_check_index: int) -> bool:
	var input_check := _validate_input(biome_id, biome_risk_multiplier, camp_type, sleep_check_index)
	if not bool(input_check.success):
		return false
	var key := make_check_key(world_seed, str(input_check.biome_id), float(input_check.risk_units) / RISK_PRECISION, str(input_check.camp_type), sleep_check_index)
	return _resolved.has(key)


func get_result_by_key(key: String) -> Dictionary:
	return (_resolved.get(key, {}) as Dictionary).duplicate(true)


func get_resolved_count() -> int:
	return _resolved.size()


func clear_state() -> void:
	_resolved.clear()


func export_state() -> Dictionary:
	var keys: Array = _resolved.keys()
	keys.sort()
	var checks: Array[Dictionary] = []
	for key_value in keys:
		checks.append((_resolved[key_value] as Dictionary).duplicate(true))
	return {"version": SAVE_VERSION, "checks": checks}


func import_state(data: Dictionary) -> Dictionary:
	var version := int(data.get("version", SAVE_VERSION))
	if version < 1 or version > SAVE_VERSION:
		var unsupported := {"success": false, "reason": "unsupported_version", "imported": 0, "skipped": 0}
		state_imported.emit(unsupported.duplicate(true))
		return unsupported
	var source: Variant = data.get("checks", [])
	if not source is Array:
		var invalid := {"success": false, "reason": "invalid_checks", "imported": 0, "skipped": 0}
		state_imported.emit(invalid.duplicate(true))
		return invalid
	var imported: Dictionary = {}
	var skipped := 0
	for value in source:
		if not value is Dictionary:
			skipped += 1
			continue
		var record: Dictionary = value
		var world_seed := int(record.get("world_seed", 0))
		var biome_id := str(record.get("biome_id", ""))
		var risk_multiplier := float(record.get("biome_risk_multiplier", -1.0))
		var camp_type := str(record.get("camp_type", ""))
		var sleep_check_index := int(record.get("sleep_check_index", -1))
		var input_check := _validate_input(biome_id, risk_multiplier, camp_type, sleep_check_index)
		if not bool(input_check.success):
			skipped += 1
			continue
		var canonical_type := str(input_check.camp_type)
		var canonical_biome := str(input_check.biome_id)
		var risk_units := int(input_check.risk_units)
		var key := make_check_key(world_seed, canonical_biome, float(risk_units) / RISK_PRECISION, canonical_type, sleep_check_index)
		if imported.has(key):
			skipped += 1
			continue
		var canonical := _calculate_result(world_seed, canonical_biome, risk_units, canonical_type, sleep_check_index, key)
		if str(record.get("outcome", "")) != str(canonical.outcome):
			skipped += 1
			continue
		imported[key] = canonical
	_resolved = imported
	var result := {"success": true, "reason": "imported", "imported": imported.size(), "skipped": skipped}
	state_imported.emit(result.duplicate(true))
	return result


static func make_check_key(world_seed: int, biome_id: String, biome_risk_multiplier: float, camp_type: String, sleep_check_index: int) -> String:
	var canonical_type := str(CAMP_TYPE_ALIASES.get(camp_type.strip_edges().to_lower(), camp_type.strip_edges().to_lower()))
	var canonical_biome := biome_id.strip_edges().to_lower()
	var risk_units := roundi(clampf(biome_risk_multiplier, 0.0, 4.0) * RISK_PRECISION)
	return "%d|%s|%d|%s|%d" % [world_seed, canonical_biome, risk_units, canonical_type, sleep_check_index]


func _calculate_result(world_seed: int, biome_id: String, risk_units: int, camp_type: String, sleep_check_index: int, key: String) -> Dictionary:
	# Camp and risk do not influence the random roll itself. They only move the
	# threshold, so a safer tent can never interrupt a check that a bedroll avoids.
	var entropy_key := "%d|%s|%d" % [world_seed, biome_id, sleep_check_index]
	var interruption_roll := _stable_roll("%s|interrupt" % entropy_key)
	var kind_roll := _stable_roll("%s|kind" % entropy_key)
	var biome_risk := float(risk_units) / RISK_PRECISION
	var camp_risk := float(CAMP_RISK_MULTIPLIERS[camp_type])
	var interruption_chance := clampf(BASE_INTERRUPTION_CHANCE * biome_risk * camp_risk, 0.0, MAX_INTERRUPTION_CHANCE)
	var outcome := "none"
	if interruption_roll < interruption_chance:
		outcome = "patrol" if kind_roll < PATROL_SHARE else "animal"
	return {
		"version": SAVE_VERSION,
		"success": true,
		"reason": "resolved",
		"key": key,
		"world_seed": world_seed,
		"biome_id": biome_id,
		"biome_risk_multiplier": biome_risk,
		"camp_type": camp_type,
		"camp_risk_multiplier": camp_risk,
		"sleep_check_index": sleep_check_index,
		"outcome": outcome,
		"interrupted": outcome != "none",
		"interruption_chance": interruption_chance,
		"interruption_roll": interruption_roll,
		"kind_roll": kind_roll,
		"encounter_seed": int(_stable_hash("%s|encounter" % entropy_key)),
	}


func _validate_input(biome_id: String, biome_risk_multiplier: float, camp_type: String, sleep_check_index: int) -> Dictionary:
	var canonical_biome := biome_id.strip_edges().to_lower()
	if canonical_biome.is_empty():
		return {"success": false, "reason": "invalid_biome"}
	if not is_finite(biome_risk_multiplier) or biome_risk_multiplier < 0.0:
		return {"success": false, "reason": "invalid_risk_multiplier"}
	var canonical_type := str(CAMP_TYPE_ALIASES.get(camp_type.strip_edges().to_lower(), ""))
	if not CAMP_RISK_MULTIPLIERS.has(canonical_type):
		return {"success": false, "reason": "unknown_camp_type"}
	if sleep_check_index < 0:
		return {"success": false, "reason": "invalid_sleep_check_index"}
	return {
		"success": true,
		"reason": "ready",
		"biome_id": canonical_biome,
		"risk_units": roundi(clampf(biome_risk_multiplier, 0.0, 4.0) * RISK_PRECISION),
		"camp_type": canonical_type,
	}


static func _stable_roll(value: String) -> float:
	return float(_stable_hash(value) & 0x00ffffff) / float(0x01000000)


static func _stable_hash(value: String) -> int:
	var hash_value := 2166136261
	for byte in value.to_utf8_buffer():
		hash_value = hash_value ^ int(byte)
		hash_value = (hash_value * 16777619) & 0xffffffff
	return hash_value
