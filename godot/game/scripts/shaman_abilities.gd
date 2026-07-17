extends Node

## Samodzielny, deterministyczny kontroler aktywnych umiejetnosci Shamana.
##
## Kontroler posiada wlasny zasob spirit, lecz nie zalezy od Player ani HUD.
## Integracja przekazuje jedynie source/target(s)/allies i bazowe damage/healing.

signal ability_used(ability_id: String, result: Dictionary)
signal ability_failed(ability_id: String, reason: String)
signal cooldowns_changed(cooldowns: Dictionary)
signal resource_changed(current: float, maximum: float)
signal specialization_changed(specialization_id: String, description: String)
signal ui_state_changed(snapshot: Dictionary)

const CLASS_ID := "shaman"
const RESOURCE_NAME := "spirit"

const SPIRIT_BOLT := "pocisk_ducha"
const RENEWAL_TOTEM := "totem_odnowy"
const ECHO_ANCESTORS := "echo_przodkow"
const STORM_CHAIN := "lancuch_blyskawic"

const SPIRIT_CALLER := "shaman_spirit_caller"
const STORM_WEAVER := "shaman_storm_weaver"

const ALL_ABILITY_ORDER: PackedStringArray = [SPIRIT_BOLT, RENEWAL_TOTEM, ECHO_ANCESTORS, STORM_CHAIN]

const ABILITIES := {
	SPIRIT_BOLT: {
		"name": "Spirit Bolt",
		"description": "A spirit projectile that strikes one target at range.",
		"kind": "ranged_single",
		"resource_cost": 12.0,
		"cooldown": 1.25,
		"damage_multiplier": 1.0,
		"range": 12.0,
		"icon": "res://assets/ui/abilities/shaman_spirit_bolt.png",
	},
	RENEWAL_TOTEM: {
		"name": "Renewal Totem",
		"description": "Sends a healing pulse to the Shaman and nearby allies.",
		"kind": "healing_pulse",
		"resource_cost": 30.0,
		"cooldown": 12.0,
		"healing_multiplier": 1.0,
		"range": 5.0,
		"icon": "res://assets/ui/abilities/shaman_renewal_totem.png",
	},
	ECHO_ANCESTORS: {
		"name": "Ancestral Echo",
		"description": "Ancestral spirits heal the Shaman and nearby allies.",
		"kind": "chain_heal",
		"resource_cost": 28.0,
		"cooldown": 7.0,
		"healing_multiplier": 1.6,
		"range": 10.0,
		"max_targets": 3,
		"icon": "res://assets/ui/abilities/shaman_echo_ancestors.png",
	},
	STORM_CHAIN: {
		"name": "Chain Lightning",
		"description": "A storm jumps between up to three nearby targets.",
		"kind": "chain_ranged",
		"resource_cost": 28.0,
		"cooldown": 7.0,
		"damage_multiplier": 1.25,
		"range": 10.0,
		"jump_range": 4.5,
		"max_targets": 3,
		"jump_multiplier": 0.72,
		"icon": "res://assets/ui/abilities/shaman_storm_chain.png",
	},
}

const SPECIALIZATIONS := {
	SPIRIT_CALLER: {
		"name": "Spirit Caller",
		"description": "A stronger, cheaper Renewal Totem and faster Spirit regeneration.",
		"resource_regen": 6.0,
		"totem_resource_cost": 24.0,
		"totem_healing_multiplier": 1.4,
		"totem_range": 6.0,
		"echo_resource_cost": 24.0,
		"echo_healing_multiplier": 1.9,
		"echo_max_targets": 4,
	},
	STORM_WEAVER: {
		"name": "Storm Weaver",
		"description": "Chain Lightning reaches four targets, costs less and retains more power.",
		"resource_regen": 4.0,
		"chain_resource_cost": 24.0,
		"chain_damage_multiplier": 1.4,
		"chain_max_targets": 4,
		"chain_jump_multiplier": 0.84,
		"chain_jump_range": 5.25,
	},
}

@export var auto_tick := true
@export var resource_max := 100.0
@export var base_resource_regen := 4.0

var specialization_id := SPIRIT_CALLER
var resource_current := 100.0
var resource_regen_bonus := 0.0
var _cooldowns: Dictionary = {}
var _last_emitted_cooldowns: Dictionary = {}


func _ready() -> void:
	resource_max = maxf(1.0, resource_max)
	resource_current = clampf(resource_current, 0.0, resource_max)
	_reset_cooldowns()
	set_process(auto_tick)


func _process(delta: float) -> void:
	advance_time(delta)


## context:
##   source: Node3D
##   target: Node3D (opcjonalny priorytet Pocisku ducha)
##   targets: Array[Node3D] (opcjonalne; domyslnie grupa "enemies")
##   allies: Array[Node3D] (opcjonalne cele Totemu; source jest dodawany zawsze)
##   damage: bazowe obrazenia
##   healing: bazowe leczenie
func try_use(ability_id: String, context: Dictionary) -> Dictionary:
	if not ABILITIES.has(ability_id):
		return _failure(ability_id, "unknown_ability")
	if not get_ability_order().has(ability_id):
		return _failure(ability_id, "inactive_specialization_ability")
	var definition := get_ability_definition(ability_id)
	var remaining := float(_cooldowns.get(ability_id, 0.0))
	if remaining > 0.0:
		return _failure(ability_id, "cooldown", {"cooldown_remaining": remaining})
	var cost := float(definition.get("resource_cost", 0.0))
	if resource_current < cost:
		return _failure(ability_id, "not_enough_spirit", {"required_resource": cost})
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
		"targets_healed": 0,
		"damage_done": 0.0,
		"healing_done": 0.0,
		"target_order": PackedStringArray(),
		"target_positions": [],
	}
	match ability_id:
		SPIRIT_BOLT:
			_execute_spirit_bolt(source, context, definition, result)
		RENEWAL_TOTEM:
			_execute_renewal_totem(source, context, definition, result)
		ECHO_ANCESTORS:
			_execute_echo_ancestors(source, context, definition, result)
		STORM_CHAIN:
			_execute_storm_chain(source, context, definition, result)

	var kind := str(definition.get("kind", ""))
	if kind in ["ranged_single", "chain_ranged"] and int(result.targets_hit) <= 0:
		return _failure(ability_id, "no_target")
	if kind in ["healing_pulse", "chain_heal"] and int(result.targets_healed) <= 0:
		return _failure(ability_id, "no_target")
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
	var description := "No active specialization."
	if SPECIALIZATIONS.has(specialization_id):
		description = str(SPECIALIZATIONS[specialization_id].description)
	specialization_changed.emit(specialization_id, description)
	ui_state_changed.emit(get_ui_snapshot())
	return true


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


func set_resource_regen_bonus(value: float) -> void:
	resource_regen_bonus = maxf(0.0, value)


func advance_time(delta: float) -> void:
	if delta <= 0.0:
		return
	var cooldown_changed := false
	for ability_id in ALL_ABILITY_ORDER:
		var before := float(_cooldowns.get(ability_id, 0.0))
		var after := maxf(0.0, before - delta)
		_cooldowns[ability_id] = after
		cooldown_changed = cooldown_changed or not is_equal_approx(before, after)
	if cooldown_changed:
		_emit_cooldowns_if_changed()
	var regen := base_resource_regen
	if SPECIALIZATIONS.has(specialization_id):
		regen = float(SPECIALIZATIONS[specialization_id].get("resource_regen", regen))
	regen += resource_regen_bonus
	if resource_current < resource_max and regen > 0.0:
		var before_resource := resource_current
		_set_resource(resource_current + regen * delta)
		if not is_equal_approx(before_resource, resource_current):
			ui_state_changed.emit(get_ui_snapshot())


func get_ability_definition(ability_id: String) -> Dictionary:
	if not ABILITIES.has(ability_id):
		return {}
	var definition: Dictionary = ABILITIES[ability_id].duplicate(true)
	if specialization_id == SPIRIT_CALLER and ability_id == RENEWAL_TOTEM:
		var spirit_caller: Dictionary = SPECIALIZATIONS[SPIRIT_CALLER]
		definition.resource_cost = spirit_caller.totem_resource_cost
		definition.healing_multiplier = spirit_caller.totem_healing_multiplier
		definition.range = spirit_caller.totem_range
		definition.description = "An empowered healing pulse from the Spirit Caller."
	elif specialization_id == SPIRIT_CALLER and ability_id == ECHO_ANCESTORS:
		var spirit_caller: Dictionary = SPECIALIZATIONS[SPIRIT_CALLER]
		definition.resource_cost = spirit_caller.echo_resource_cost
		definition.healing_multiplier = spirit_caller.echo_healing_multiplier
		definition.max_targets = spirit_caller.echo_max_targets
		definition.description = "The Spirit Caller's echo heals the four nearest targets."
	elif specialization_id == STORM_WEAVER and ability_id == STORM_CHAIN:
		var storm_weaver: Dictionary = SPECIALIZATIONS[STORM_WEAVER]
		definition.resource_cost = storm_weaver.chain_resource_cost
		definition.damage_multiplier = storm_weaver.chain_damage_multiplier
		definition.max_targets = storm_weaver.chain_max_targets
		definition.jump_multiplier = storm_weaver.chain_jump_multiplier
		definition.jump_range = storm_weaver.chain_jump_range
		definition.description = "An empowered Storm Weaver chain that strikes four targets."
	return definition


func get_ability_order() -> PackedStringArray:
	var third_slot := ECHO_ANCESTORS if specialization_id == SPIRIT_CALLER else STORM_CHAIN
	return PackedStringArray([SPIRIT_BOLT, RENEWAL_TOTEM, third_slot])


func get_ability_for_slot(slot: int) -> String:
	var order := get_ability_order()
	if slot < 1 or slot > order.size():
		return ""
	return order[slot - 1]


func get_ui_snapshot() -> Dictionary:
	var abilities: Array[Dictionary] = []
	var ability_order := get_ability_order()
	for index in ability_order.size():
		var ability_id := ability_order[index]
		var definition := get_ability_definition(ability_id)
		var cooldown := float(_cooldowns.get(ability_id, 0.0))
		var cost := float(definition.get("resource_cost", 0.0))
		abilities.append({
			"slot": index + 1,
			"id": ability_id,
			"name": str(definition.get("name", ability_id)),
			"description": str(definition.get("description", "")),
			"kind": str(definition.get("kind", "")),
			"icon": str(definition.get("icon", "")),
			"resource_name": RESOURCE_NAME,
			"resource_cost": cost,
			"cooldown": float(definition.get("cooldown", 0.0)),
			"cooldown_remaining": cooldown,
			"cooldown_ratio": 0.0 if cooldown <= 0.0 else cooldown / maxf(0.001, float(definition.get("cooldown", 1.0))),
			"available": cooldown <= 0.0 and resource_current >= cost,
		})
	var specialization: Dictionary = SPECIALIZATIONS.get(specialization_id, {}).duplicate(true)
	return {
		"class_id": CLASS_ID,
		"resource_name": RESOURCE_NAME,
		"resource_current": resource_current,
		"resource_max": resource_max,
		"current": resource_current,
		"max": resource_max,
		"abilities": abilities,
		"specialization_id": specialization_id,
		"specialization_name": str(specialization.get("name", "")),
		"spec": {
			"id": specialization_id,
			"name": str(specialization.get("name", "")),
			"description": str(specialization.get("description", "")),
		},
	}


func get_cooldown_remaining(ability_id: String) -> float:
	return float(_cooldowns.get(ability_id, 0.0))


func get_cooldowns_snapshot() -> Dictionary:
	var snapshot: Dictionary = {}
	for ability_id in get_ability_order():
		snapshot[ability_id] = float(_cooldowns.get(ability_id, 0.0))
	return snapshot


func reset_runtime_state(fill_resource := true) -> void:
	_reset_cooldowns()
	_set_resource(resource_max if fill_resource else 0.0)
	_emit_cooldowns_if_changed(true)
	ui_state_changed.emit(get_ui_snapshot())


func _execute_spirit_bolt(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var candidates := _get_damage_targets(context, source)
	var requested: Node3D = context.get("target") as Node3D
	var target: Node3D = null
	if is_instance_valid(requested) and candidates.has(requested) and source.global_position.distance_to(requested.global_position) <= float(definition.range):
		target = requested
	else:
		target = _nearest_target(source.global_position, candidates, float(definition.range))
	if not is_instance_valid(target):
		return
	var amount := float(context.get("damage", 1.0)) * float(definition.damage_multiplier)
	_deal_damage(target, amount, source.global_position)
	result.targets_hit = 1
	result.damage_done = amount
	result.target_order.append(_target_label(target))
	result.target_positions.append(target.global_position)


func _execute_renewal_totem(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var seen: Dictionary = {}
	var candidates: Array = [source]
	var supplied: Variant = context.get("allies")
	if supplied is Array:
		candidates.append_array(supplied)
	var amount := float(context.get("healing", 1.0)) * float(definition.healing_multiplier)
	for candidate in candidates:
		if not (candidate is Node3D) or not is_instance_valid(candidate):
			continue
		var target := candidate as Node3D
		var key := target.get_instance_id()
		if seen.has(key) or source.global_position.distance_to(target.global_position) > float(definition.range):
			continue
		seen[key] = true
		if _heal_target(target, amount):
			result.targets_healed += 1
			result.healing_done += amount
			result.target_order.append(_target_label(target))
			result.target_positions.append(target.global_position)


func _execute_echo_ancestors(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var candidates := _get_healing_targets(source, context)
	var amount := float(context.get("healing", 1.0)) * float(definition.healing_multiplier)
	var maximum := int(definition.max_targets)
	while not candidates.is_empty() and int(result.targets_healed) < maximum:
		var target := _nearest_target(source.global_position, candidates, float(definition.range))
		if not is_instance_valid(target):
			break
		candidates.erase(target)
		if _heal_target(target, amount):
			result.targets_healed += 1
			result.healing_done += amount
			result.target_order.append(_target_label(target))
			result.target_positions.append(target.global_position)


func _execute_storm_chain(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var remaining := _get_damage_targets(context, source)
	var current := _nearest_target(source.global_position, remaining, float(definition.range))
	var multiplier := float(definition.damage_multiplier)
	var base_damage := float(context.get("damage", 1.0))
	var max_targets := int(definition.max_targets)
	while is_instance_valid(current) and int(result.targets_hit) < max_targets:
		var amount := base_damage * multiplier
		_deal_damage(current, amount, source.global_position)
		result.targets_hit += 1
		result.damage_done += amount
		result.target_order.append(_target_label(current))
		result.target_positions.append(current.global_position)
		remaining.erase(current)
		multiplier *= float(definition.jump_multiplier)
		current = _nearest_target(current.global_position, remaining, float(definition.jump_range))


func _get_damage_targets(context: Dictionary, source: Node3D) -> Array:
	var candidates: Array = []
	var supplied: Variant = context.get("targets")
	if supplied is Array:
		candidates = supplied.duplicate()
	elif is_inside_tree():
		candidates = get_tree().get_nodes_in_group("enemies")
	var valid: Array = []
	for target in candidates:
		if target is Node3D and is_instance_valid(target) and target != source and target.has_method("take_damage"):
			valid.append(target)
	return valid


func _get_healing_targets(source: Node3D, context: Dictionary) -> Array:
	var candidates: Array = [source]
	var supplied: Variant = context.get("allies")
	if supplied is Array:
		candidates.append_array(supplied)
	var valid: Array = []
	var seen: Dictionary = {}
	for target in candidates:
		if not (target is Node3D) or not is_instance_valid(target):
			continue
		var node := target as Node3D
		var key := node.get_instance_id()
		if seen.has(key) or (not node.has_method("receive_healing") and not node.has_method("heal")):
			continue
		seen[key] = true
		valid.append(node)
	return valid


## Stabilny wybor: najmniejszy dystans, a przy remisie kolejnosc tablicy wejsciowej.
func _nearest_target(origin: Vector3, candidates: Array, maximum_range: float) -> Node3D:
	var nearest: Node3D = null
	var nearest_distance := INF
	for candidate in candidates:
		if not (candidate is Node3D) or not is_instance_valid(candidate):
			continue
		var distance := origin.distance_to((candidate as Node3D).global_position)
		if distance <= maximum_range and distance < nearest_distance:
			nearest = candidate as Node3D
			nearest_distance = distance
	return nearest


func _deal_damage(target: Node3D, amount: float, origin: Vector3) -> void:
	var owner_player := get_parent()
	if owner_player != null and owner_player.has_method("deal_damage_to"):
		owner_player.call("deal_damage_to", target, maxf(0.0, amount), origin)
	else:
		target.call("take_damage", maxf(0.0, amount), origin)


func _heal_target(target: Node3D, amount: float) -> bool:
	if target.has_method("receive_healing"):
		target.call("receive_healing", maxf(0.0, amount))
		return true
	if target.has_method("heal"):
		target.call("heal", maxf(0.0, amount))
		return true
	return false


func _target_label(target: Node3D) -> String:
	return str(target.name) if not str(target.name).is_empty() else str(target.get_instance_id())


func _set_resource(value: float) -> void:
	var clamped := clampf(value, 0.0, resource_max)
	if is_equal_approx(resource_current, clamped):
		return
	resource_current = clamped
	resource_changed.emit(resource_current, resource_max)


func _failure(ability_id: String, reason: String, extra := {}) -> Dictionary:
	var result := {
		"success": false,
		"ability_id": ability_id,
		"reason": reason,
		"resource_name": RESOURCE_NAME,
		"resource_after": resource_current,
		"target_order": PackedStringArray(),
		"target_positions": [],
	}
	result.merge(extra)
	ability_failed.emit(ability_id, reason)
	return result


func _reset_cooldowns() -> void:
	for ability_id in ALL_ABILITY_ORDER:
		_cooldowns[ability_id] = 0.0
	_last_emitted_cooldowns.clear()


func _emit_cooldowns_if_changed(force := false) -> void:
	var rounded: Dictionary = {}
	for ability_id in ALL_ABILITY_ORDER:
		rounded[ability_id] = snappedf(float(_cooldowns.get(ability_id, 0.0)), 0.05)
	if not force and rounded == _last_emitted_cooldowns:
		return
	_last_emitted_cooldowns = rounded.duplicate()
	cooldowns_changed.emit(get_cooldowns_snapshot())
