extends Node

## Kanoniczny kontroler walki Warriora.
##
## Fizyczna stamina należy do ruchu gracza. Ten kontroler posiada osobny Rage:
## trafiony LMB buduje Rage, RMB wydaje 25-100, a cztery aktywne sloty
## Weapon Mastera konkurują z finisherem o ten sam zasób.

signal ability_used(ability_id: String, result: Dictionary)
signal ability_failed(ability_id: String, reason: String)
signal cooldowns_changed(cooldowns: Dictionary)
signal buff_changed(buff_id: String, remaining: float, active: bool)
signal resource_changed(current: float, maximum: float)
signal specialization_changed(specialization_id: String, description: String)
signal ui_state_changed(snapshot: Dictionary)

const CLASS_ID := "warrior"
const RESOURCE_NAME := "rage"
const WEAPON_COMBO := "warrior_weapon_combo"
const WEAPON_FINISHER := "warrior_weapon_finisher"

const CHARGE := "warrior_charge"
const WHIRLWIND := "warrior_whirlwind"
const GUARD_BREAK := "warrior_guard_break"
const WEAPON_GUARD := "warrior_weapon_guard"
const RALLYING_CRY := "warrior_rallying_cry"
const STEEL_TEMPEST := "warrior_steel_tempest"

# Compatibility names used by the pre-0.37 runtime and tests.
const POWER_STRIKE := CHARGE
const BATTLE_CRY := RALLYING_CRY
const LEGACY_POWER_STRIKE := "warrior_power_strike"
const LEGACY_BATTLE_CRY := "warrior_battle_cry"

const WEAPON_MASTER := "warrior_blademaster"
const BLADEMASTER := WEAPON_MASTER
const RAGE_PER_BASIC_HIT := 14.0
const FINISHER_MIN_COST := 25.0
const FINISHER_MAX_COST := 100.0

const ABILITY_ORDER: PackedStringArray = [CHARGE, WHIRLWIND, GUARD_BREAK, WEAPON_GUARD]

const ABILITIES := {
	CHARGE: {
		"name": "Charge",
		"description": "A short forward assault ending in one controlled hit.",
		"resource_cost": 20.0,
		"cooldown": 4.0,
		"damage_multiplier": 1.35,
		"range": 3.35,
		"half_arc_degrees": 40.0,
		"stun_duration": 0.3,
		"icon": "res://assets/ui/abilities/warrior_power_strike.png",
	},
	WHIRLWIND: {
		"name": "Whirlwind",
		"description": "One readable circular strike around the Warrior.",
		"resource_cost": 35.0,
		"cooldown": 6.0,
		"damage_multiplier": 1.0,
		"range": 3.25,
		"icon": "res://assets/ui/abilities/warrior_whirlwind.png",
	},
	GUARD_BREAK: {
		"name": "Guard Break",
		"description": "A vertical strike that damages and weakens armor when supported.",
		"resource_cost": 25.0,
		"cooldown": 5.0,
		"damage_multiplier": 1.5,
		"range": 3.0,
		"half_arc_degrees": 34.0,
		"armor_break_duration": 4.0,
		"icon": "res://assets/ui/abilities/warrior_power_strike.png",
	},
	WEAPON_GUARD: {
		"name": "Weapon Guard",
		"description": "A short active defense that reduces incoming damage and stagger.",
		"resource_cost": 20.0,
		"cooldown": 8.0,
		"duration": 2.5,
		"incoming_damage_multiplier": 0.45,
		"icon": "res://assets/ui/abilities/warrior_battle_cry.png",
	},
}

const SPECIALIZATIONS := {
	WEAPON_MASTER: {
		"name": "Weapon Master",
		"description": "Adaptive melee control whose final variants depend on equipped weapon style.",
		"whirlwind_resource_cost": 30.0,
		"whirlwind_cooldown": 5.0,
		"whirlwind_damage_multiplier": 1.15,
		"whirlwind_range": 3.55,
	}
}

@export var auto_tick := true
@export var resource_max := 100.0

var specialization_id := WEAPON_MASTER
var resource_current := 0.0
var _cooldowns: Dictionary = {}
var _guard_remaining := 0.0
var _last_emitted_cooldowns: Dictionary = {}


func _ready() -> void:
	resource_max = maxf(1.0, resource_max)
	resource_current = clampf(resource_current, 0.0, resource_max)
	set_process(auto_tick)
	_reset_cooldowns()


func _process(delta: float) -> void:
	advance_time(delta)


func record_basic_hit(hit_count := 1) -> float:
	if hit_count <= 0:
		return 0.0
	return restore_resource(RAGE_PER_BASIC_HIT * float(hit_count))


func set_resource(value: float) -> void:
	_set_resource(value)
	ui_state_changed.emit(get_ui_snapshot())


func restore_resource(amount: float) -> float:
	if amount <= 0.0:
		return 0.0
	var before := resource_current
	_set_resource(resource_current + amount)
	if not is_equal_approx(before, resource_current):
		ui_state_changed.emit(get_ui_snapshot())
	return resource_current - before


func try_use_finisher(context: Dictionary, requested_spend: float) -> Dictionary:
	if resource_current < FINISHER_MIN_COST:
		return _failure(WEAPON_FINISHER, "not_enough_rage", {"required_resource": FINISHER_MIN_COST})
	var source: Node3D = context.get("source") as Node3D
	if not is_instance_valid(source):
		return _failure(WEAPON_FINISHER, "missing_source")
	var spend := clampf(requested_spend, FINISHER_MIN_COST, FINISHER_MAX_COST)
	spend = minf(spend, resource_current)
	var power_ratio := (spend - FINISHER_MIN_COST) / (FINISHER_MAX_COST - FINISHER_MIN_COST)
	var result := {
		"success": true,
		"ability_id": WEAPON_FINISHER,
		"resource_name": RESOURCE_NAME,
		"resource_cost": spend,
		"resource_after": resource_current - spend,
		"charge_ratio": power_ratio,
		"targets_hit": 0,
		"damage_done": 0.0,
	}
	var definition := {
		"range": lerpf(2.8, 3.8, power_ratio),
		"half_arc_degrees": lerpf(32.0, 58.0, power_ratio),
		"damage_multiplier": lerpf(1.4, 4.0, power_ratio),
	}
	_execute_cone(source, context, definition, result)
	_set_resource(float(result.resource_after))
	ability_used.emit(WEAPON_FINISHER, result.duplicate(true))
	ui_state_changed.emit(get_ui_snapshot())
	return result


func try_use(raw_ability_id: String, context: Dictionary) -> Dictionary:
	var ability_id := _canonical_ability_id(raw_ability_id)
	if not ABILITIES.has(ability_id):
		return _failure(raw_ability_id, "unknown_ability")
	if not ABILITY_ORDER.has(ability_id):
		return _failure(ability_id, "inactive_specialization_ability")
	var definition := get_ability_definition(ability_id)
	var remaining := float(_cooldowns.get(ability_id, 0.0))
	if remaining > 0.0:
		return _failure(ability_id, "cooldown", {"cooldown_remaining": remaining})
	var cost := float(definition.get("resource_cost", 0.0))
	if resource_current < cost:
		return _failure(ability_id, "not_enough_rage", {"required_resource": cost})
	var source: Node3D = context.get("source") as Node3D
	if not is_instance_valid(source):
		return _failure(ability_id, "missing_source")

	var result := {
		"success": true,
		"ability_id": ability_id,
		"resource_name": RESOURCE_NAME,
		"resource_cost": cost,
		"resource_after": resource_current - cost,
		"cooldown": float(definition.get("cooldown", 0.0)),
		"targets_hit": 0,
		"damage_done": 0.0,
	}
	match ability_id:
		CHARGE:
			_execute_cone(source, context, definition, result)
		WHIRLWIND:
			_execute_whirlwind(source, context, definition, result)
		GUARD_BREAK:
			_execute_guard_break(source, context, definition, result)
		WEAPON_GUARD:
			_execute_weapon_guard(definition, result)

	_set_resource(float(result.resource_after))
	_cooldowns[ability_id] = float(result.cooldown)
	_emit_cooldowns_if_changed(true)
	ability_used.emit(ability_id, result.duplicate(true))
	ui_state_changed.emit(get_ui_snapshot())
	return result


func set_specialization(new_specialization_id: String) -> bool:
	if not SPECIALIZATIONS.has(new_specialization_id):
		return false
	specialization_id = new_specialization_id
	specialization_changed.emit(specialization_id, str(SPECIALIZATIONS[specialization_id].description))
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
	if _guard_remaining > 0.0:
		_guard_remaining = maxf(0.0, _guard_remaining - delta)
		buff_changed.emit(WEAPON_GUARD, _guard_remaining, _guard_remaining > 0.0)
		if _guard_remaining <= 0.0:
			ui_state_changed.emit(get_ui_snapshot())
	if cooldown_changed:
		_emit_cooldowns_if_changed()


func get_ability_for_slot(slot: int) -> String:
	if slot < 1 or slot > ABILITY_ORDER.size():
		return ""
	return ABILITY_ORDER[slot - 1]


func get_ability_definition(raw_ability_id: String) -> Dictionary:
	var ability_id := _canonical_ability_id(raw_ability_id)
	if not ABILITIES.has(ability_id):
		return {}
	var definition: Dictionary = ABILITIES[ability_id].duplicate(true)
	if specialization_id == WEAPON_MASTER and ability_id == WHIRLWIND:
		var weapon_master: Dictionary = SPECIALIZATIONS[WEAPON_MASTER]
		definition.resource_cost = weapon_master.whirlwind_resource_cost
		definition.cooldown = weapon_master.whirlwind_cooldown
		definition.damage_multiplier = weapon_master.whirlwind_damage_multiplier
		definition.range = weapon_master.whirlwind_range
	return definition


func get_ui_snapshot(_unused_stamina := -1.0, _unused_maximum_stamina := 100.0) -> Dictionary:
	var abilities: Array[Dictionary] = []
	for ability_id in ABILITY_ORDER:
		var definition := get_ability_definition(ability_id)
		var cooldown := float(_cooldowns.get(ability_id, 0.0))
		var cost := float(definition.get("resource_cost", 0.0))
		abilities.append({
			"id": ability_id,
			"name": str(definition.get("name", ability_id)),
			"description": str(definition.get("description", "")),
			"icon": str(definition.get("icon", "")),
			"resource_cost": cost,
			"cooldown": float(definition.get("cooldown", 0.0)),
			"cooldown_remaining": cooldown,
			"cooldown_ratio": 0.0 if cooldown <= 0.0 else cooldown / maxf(0.001, float(definition.get("cooldown", 1.0))),
			"available": cooldown <= 0.0 and resource_current >= cost,
		})
	return {
		"class_id": CLASS_ID,
		"resource_name": RESOURCE_NAME,
		"resource_display_name": "Rage",
		"resource_current": resource_current,
		"resource_max": resource_max,
		"basic_attack": WEAPON_COMBO,
		"basic_resource_gain": RAGE_PER_BASIC_HIT,
		"right_mouse_ability": WEAPON_FINISHER,
		"right_mouse_min_cost": FINISHER_MIN_COST,
		"right_mouse_max_cost": FINISHER_MAX_COST,
		"active_slot_count": 4,
		"abilities": abilities,
		"specialization_id": specialization_id,
		"specialization_name": str(SPECIALIZATIONS.get(specialization_id, {}).get("name", "")),
		"weapon_guard_active": _guard_remaining > 0.0,
		"weapon_guard_remaining": _guard_remaining,
	}


func get_incoming_damage_multiplier() -> float:
	if _guard_remaining <= 0.0:
		return 1.0
	return float(ABILITIES[WEAPON_GUARD].incoming_damage_multiplier)


func get_outgoing_damage_multiplier() -> float:
	return 1.0


func get_cooldown_remaining(raw_ability_id: String) -> float:
	return float(_cooldowns.get(_canonical_ability_id(raw_ability_id), 0.0))


func reset_runtime_state() -> void:
	_guard_remaining = 0.0
	_set_resource(0.0)
	_reset_cooldowns()
	buff_changed.emit(WEAPON_GUARD, 0.0, false)
	_emit_cooldowns_if_changed(true)
	ui_state_changed.emit(get_ui_snapshot())


func _execute_cone(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var origin := source.global_position
	var facing := _get_facing(source, context)
	var minimum_dot := cos(deg_to_rad(float(definition.half_arc_degrees)))
	var amount := float(context.get("damage", 1.0)) * float(definition.damage_multiplier)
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
		if definition.has("stun_duration") and target.has_method("apply_stun"):
			target.call("apply_stun", float(definition.stun_duration))
		result.targets_hit += 1
		result.damage_done += amount


func _execute_whirlwind(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var origin := source.global_position
	var amount := float(context.get("damage", 1.0)) * float(definition.damage_multiplier)
	for target in _get_targets(context):
		if not _is_damage_target(target, source):
			continue
		var offset: Vector3 = target.global_position - origin
		if Vector2(offset.x, offset.z).length() > float(definition.range):
			continue
		_deal_damage(target, amount, origin)
		result.targets_hit += 1
		result.damage_done += amount


func _execute_guard_break(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	_execute_cone(source, context, definition, result)
	if int(result.targets_hit) <= 0:
		return
	for target in _get_targets(context):
		if target is Node3D and target.has_method("apply_armor_break"):
			var offset: Vector3 = target.global_position - source.global_position
			if offset.length() <= float(definition.range):
				target.call("apply_armor_break", float(definition.armor_break_duration))


func _execute_weapon_guard(definition: Dictionary, result: Dictionary) -> void:
	_guard_remaining = float(definition.duration)
	result.buff_id = WEAPON_GUARD
	result.buff_duration = _guard_remaining
	result.incoming_damage_multiplier = get_incoming_damage_multiplier()
	buff_changed.emit(WEAPON_GUARD, _guard_remaining, true)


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
	var owner_player := get_parent()
	if owner_player != null and owner_player.has_method("deal_damage_to"):
		owner_player.call("deal_damage_to", target, maxf(0.0, amount), origin)
	else:
		target.call("take_damage", maxf(0.0, amount), origin)


func _canonical_ability_id(ability_id: String) -> String:
	if ability_id == LEGACY_POWER_STRIKE:
		return CHARGE
	if ability_id == LEGACY_BATTLE_CRY:
		return WEAPON_GUARD
	return ability_id


func _set_resource(value: float) -> void:
	var next_value := clampf(value, 0.0, resource_max)
	if is_equal_approx(resource_current, next_value):
		return
	resource_current = next_value
	resource_changed.emit(resource_current, resource_max)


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
