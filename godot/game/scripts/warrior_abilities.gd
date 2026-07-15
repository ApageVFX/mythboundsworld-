extends Node

## Samodzielny kontroler aktywnych umiejętności Warriora.
##
## Dołącz ten węzeł jako dziecko gracza i wywołuj try_use(). Kontroler nie
## zapisuje staminy gracza: zwraca stamina_after, dzięki czemu pozostaje zgodny z
## dowolnym kontrolerem postaci i systemem statystyk.

signal ability_used(ability_id: String, result: Dictionary)
signal ability_failed(ability_id: String, reason: String)
signal cooldowns_changed(cooldowns: Dictionary)
signal buff_changed(buff_id: String, remaining: float, active: bool)
signal specialization_changed(specialization_id: String, description: String)
signal ui_state_changed(snapshot: Dictionary)

const POWER_STRIKE := "warrior_power_strike"
const WHIRLWIND := "warrior_whirlwind"
const BATTLE_CRY := "warrior_battle_cry"
const BLADEMASTER := "warrior_blademaster"

const ABILITY_ORDER: PackedStringArray = [POWER_STRIKE, WHIRLWIND, BATTLE_CRY]

const ABILITIES := {
	POWER_STRIKE: {
		"name": "Mighty Slash",
		"description": "A powerful strike in a wide cone in front of the warrior.",
		"stamina_cost": 18.0,
		"cooldown": 3.5,
		"damage_multiplier": 1.75,
		"range": 3.1,
		"half_arc_degrees": 48.0,
		"stun_duration": 0.35,
		"icon": "res://assets/ui/abilities/warrior_power_strike.png",
	},
	WHIRLWIND: {
		"name": "Steel Whirlwind",
		"description": "Hits every enemy around the warrior.",
		"stamina_cost": 32.0,
		"cooldown": 7.0,
		"damage_multiplier": 0.9,
		"range": 3.25,
		"icon": "res://assets/ui/abilities/warrior_whirlwind.png",
	},
	BATTLE_CRY: {
		"name": "Battle Cry",
		"description": "Increases all damage dealt for 6 seconds.",
		"stamina_cost": 20.0,
		"cooldown": 14.0,
		"duration": 6.0,
		"damage_bonus": 0.3,
		"icon": "res://assets/ui/abilities/warrior_battle_cry.png",
	},
}

const SPECIALIZATIONS := {
	BLADEMASTER: {
		"name": "Blademaster",
		"description": "Steel Whirlwind becomes Blade Dance: cheaper, faster, stronger and wider.",
		"whirlwind_stamina_cost": 24.0,
		"whirlwind_cooldown": 5.0,
		"whirlwind_damage_multiplier": 1.25,
		"whirlwind_range": 3.8,
	}
}

@export var auto_tick := true

var specialization_id := ""
var _cooldowns: Dictionary = {}
var _battle_cry_remaining := 0.0
var _last_emitted_cooldowns: Dictionary = {}


func _ready() -> void:
	set_process(auto_tick)
	_reset_cooldowns()


func _process(delta: float) -> void:
	advance_time(delta)


## context:
##   source: Node3D (wymagany dla umiejętności ofensywnych)
##   stamina: float
##   damage: bazowe obrażenia gracza
##   targets: Array[Node3D] (opcjonalne; domyślnie grupa "enemies")
##   facing: Vector3 (opcjonalne; domyślnie kierunek obrotu source)
func try_use(ability_id: String, context: Dictionary) -> Dictionary:
	if not ABILITIES.has(ability_id):
		return _failure(ability_id, "unknown_ability")
	var definition := get_ability_definition(ability_id)
	var remaining := float(_cooldowns.get(ability_id, 0.0))
	if remaining > 0.0:
		return _failure(ability_id, "cooldown", {"cooldown_remaining": remaining})
	var stamina := float(context.get("stamina", 0.0))
	var cost := float(definition.get("stamina_cost", 0.0))
	if stamina < cost:
		return _failure(ability_id, "not_enough_stamina", {"required_stamina": cost})
	var source: Node3D = context.get("source") as Node3D
	if ability_id != BATTLE_CRY and not is_instance_valid(source):
		return _failure(ability_id, "missing_source")

	var result := {
		"success": true,
		"ability_id": ability_id,
		"stamina_cost": cost,
		"stamina_after": stamina - cost,
		"cooldown": float(definition.get("cooldown", 0.0)),
		"targets_hit": 0,
		"damage_done": 0.0,
	}
	match ability_id:
		POWER_STRIKE:
			_execute_power_strike(source, context, definition, result)
		WHIRLWIND:
			_execute_whirlwind(source, context, definition, result)
		BATTLE_CRY:
			_execute_battle_cry(definition, result)

	_cooldowns[ability_id] = result.cooldown
	_emit_cooldowns_if_changed(true)
	ability_used.emit(ability_id, result.duplicate(true))
	ui_state_changed.emit(get_ui_snapshot(float(result.stamina_after)))
	return result


func set_specialization(new_specialization_id: String) -> bool:
	if not new_specialization_id.is_empty() and not SPECIALIZATIONS.has(new_specialization_id):
		return false
	specialization_id = new_specialization_id
	var description := "No active specialization."
	if SPECIALIZATIONS.has(specialization_id):
		description = str(SPECIALIZATIONS[specialization_id].description)
	specialization_changed.emit(specialization_id, description)
	ui_state_changed.emit(get_ui_snapshot())
	return true


func advance_time(delta: float) -> void:
	if delta <= 0.0:
		return
	var cooldown_changed := false
	for ability_id in ABILITY_ORDER:
		var before := float(_cooldowns.get(ability_id, 0.0))
		var after := maxf(0.0, before - delta)
		_cooldowns[ability_id] = after
		cooldown_changed = cooldown_changed or not is_equal_approx(before, after)
	if _battle_cry_remaining > 0.0:
		var was_active := _battle_cry_remaining > 0.0
		_battle_cry_remaining = maxf(0.0, _battle_cry_remaining - delta)
		buff_changed.emit(BATTLE_CRY, _battle_cry_remaining, _battle_cry_remaining > 0.0)
		if was_active and _battle_cry_remaining <= 0.0:
			ui_state_changed.emit(get_ui_snapshot())
	if cooldown_changed:
		_emit_cooldowns_if_changed()


func get_ability_definition(ability_id: String) -> Dictionary:
	if not ABILITIES.has(ability_id):
		return {}
	var definition: Dictionary = ABILITIES[ability_id].duplicate(true)
	if specialization_id == BLADEMASTER and ability_id == WHIRLWIND:
		var blademaster: Dictionary = SPECIALIZATIONS[BLADEMASTER]
		definition.name = "Blade Dance"
		definition.description = "Blademaster version: faster, cheaper and stronger."
		definition.stamina_cost = blademaster.whirlwind_stamina_cost
		definition.cooldown = blademaster.whirlwind_cooldown
		definition.damage_multiplier = blademaster.whirlwind_damage_multiplier
		definition.range = blademaster.whirlwind_range
	return definition


func get_ui_snapshot(stamina := -1.0, maximum_stamina := 100.0) -> Dictionary:
	var abilities: Array[Dictionary] = []
	for ability_id in ABILITY_ORDER:
		var definition := get_ability_definition(ability_id)
		var cooldown := float(_cooldowns.get(ability_id, 0.0))
		var cost := float(definition.get("stamina_cost", 0.0))
		abilities.append({
			"id": ability_id,
			"name": str(definition.get("name", ability_id)),
			"description": str(definition.get("description", "")),
			"icon": str(definition.get("icon", "")),
			"stamina_cost": cost,
			"cooldown": float(definition.get("cooldown", 0.0)),
			"cooldown_remaining": cooldown,
			"cooldown_ratio": 0.0 if cooldown <= 0.0 else cooldown / maxf(0.001, float(definition.get("cooldown", 1.0))),
			"available": cooldown <= 0.0 and (stamina < 0.0 or stamina >= cost),
		})
	return {
		"class_id": "warrior",
		"resource_name": "stamina",
		"resource_current": stamina,
		"resource_max": maximum_stamina,
		"abilities": abilities,
		"specialization_id": specialization_id,
		"specialization_name": str(SPECIALIZATIONS.get(specialization_id, {}).get("name", "")),
		"battle_cry_active": _battle_cry_remaining > 0.0,
		"battle_cry_remaining": _battle_cry_remaining,
		"outgoing_damage_multiplier": get_outgoing_damage_multiplier(),
	}


func get_outgoing_damage_multiplier() -> float:
	if _battle_cry_remaining <= 0.0:
		return 1.0
	return 1.0 + float(ABILITIES[BATTLE_CRY].damage_bonus)


func get_cooldown_remaining(ability_id: String) -> float:
	return float(_cooldowns.get(ability_id, 0.0))


func reset_runtime_state() -> void:
	_battle_cry_remaining = 0.0
	_reset_cooldowns()
	buff_changed.emit(BATTLE_CRY, 0.0, false)
	_emit_cooldowns_if_changed(true)
	ui_state_changed.emit(get_ui_snapshot())


func _execute_power_strike(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var origin := source.global_position
	var facing := _get_facing(source, context)
	var minimum_dot := cos(deg_to_rad(float(definition.half_arc_degrees)))
	var amount := float(context.get("damage", 1.0)) * float(definition.damage_multiplier) * get_outgoing_damage_multiplier()
	for target in _get_targets(context):
		if not _is_damage_target(target, source):
			continue
		var offset: Vector3 = target.global_position - origin
		var flat := Vector3(offset.x, 0.0, offset.z)
		if flat.length() > float(definition.range) or flat.is_zero_approx():
			continue
		if facing.dot(flat.normalized()) < minimum_dot:
			continue
		_deal_damage(target, amount, origin)
		if target.has_method("apply_stun"):
			target.call("apply_stun", float(definition.stun_duration))
		result.targets_hit += 1
		result.damage_done += amount


func _execute_whirlwind(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var origin := source.global_position
	var amount := float(context.get("damage", 1.0)) * float(definition.damage_multiplier) * get_outgoing_damage_multiplier()
	for target in _get_targets(context):
		if not _is_damage_target(target, source):
			continue
		var offset: Vector3 = target.global_position - origin
		if Vector2(offset.x, offset.z).length() > float(definition.range):
			continue
		_deal_damage(target, amount, origin)
		result.targets_hit += 1
		result.damage_done += amount


func _execute_battle_cry(definition: Dictionary, result: Dictionary) -> void:
	_battle_cry_remaining = float(definition.duration)
	result.buff_id = BATTLE_CRY
	result.buff_duration = _battle_cry_remaining
	result.damage_multiplier = get_outgoing_damage_multiplier()
	buff_changed.emit(BATTLE_CRY, _battle_cry_remaining, true)


func _get_targets(context: Dictionary) -> Array:
	var supplied: Variant = context.get("targets")
	if supplied is Array:
		return supplied
	if is_inside_tree():
		return get_tree().get_nodes_in_group("enemies")
	return []


func _get_facing(source: Node3D, context: Dictionary) -> Vector3:
	var supplied: Variant = context.get("facing")
	if supplied is Vector3:
		var flat := Vector3(supplied.x, 0.0, supplied.z)
		if not flat.is_zero_approx():
			return flat.normalized()
	return Vector3(sin(source.rotation.y), 0.0, cos(source.rotation.y)).normalized()


func _is_damage_target(target: Variant, source: Node3D) -> bool:
	return target is Node3D and is_instance_valid(target) and target != source and target.has_method("take_damage")


func _deal_damage(target: Node3D, amount: float, origin: Vector3) -> void:
	target.call("take_damage", maxf(0.0, amount), origin)


func _failure(ability_id: String, reason: String, extra := {}) -> Dictionary:
	var result := {
		"success": false,
		"ability_id": ability_id,
		"reason": reason,
	}
	result.merge(extra)
	ability_failed.emit(ability_id, reason)
	return result


func _reset_cooldowns() -> void:
	for ability_id in ABILITY_ORDER:
		_cooldowns[ability_id] = 0.0
	_last_emitted_cooldowns.clear()


func _emit_cooldowns_if_changed(force := false) -> void:
	var rounded: Dictionary = {}
	for ability_id in ABILITY_ORDER:
		rounded[ability_id] = snappedf(float(_cooldowns.get(ability_id, 0.0)), 0.05)
	if not force and rounded == _last_emitted_cooldowns:
		return
	_last_emitted_cooldowns = rounded.duplicate()
	cooldowns_changed.emit(get_cooldowns_snapshot())


func get_cooldowns_snapshot() -> Dictionary:
	var snapshot: Dictionary = {}
	for ability_id in ABILITY_ORDER:
		snapshot[ability_id] = float(_cooldowns.get(ability_id, 0.0))
	return snapshot
