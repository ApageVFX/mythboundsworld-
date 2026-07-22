extends Node

## Kanoniczny, deterministyczny kontroler walki Shamana.
##
## Fizyczna stamina pozostaje zasobem ruchu. Trafiony LMB buduje Spirit,
## ladowane RMB wydaje 25-100, a cztery aktywne sloty sa wybierane z szesciu
## zdolnosci specjalizacji. Totemy maja twardy budzet i tykaja bez _process
## osobnych aktorow.

signal ability_used(ability_id: String, result: Dictionary)
signal ability_failed(ability_id: String, reason: String)
signal cooldowns_changed(cooldowns: Dictionary)
signal resource_changed(current: float, maximum: float)
signal specialization_changed(specialization_id: String, description: String)
signal ui_state_changed(snapshot: Dictionary)
signal totem_pulsed(totem_id: String, result: Dictionary)

const CLASS_ID := "shaman"
const RESOURCE_NAME := "spirit"

const SPIRIT_STRIKE := "shaman_spirit_strike"
const TOTEMIC_BURST := "shaman_totemic_burst"

const SPIRIT_BOLT := "shaman_spirit_bolt"
const RENEWAL_TOTEM := "shaman_renewal_totem"
const ANCESTRAL_WAVE := "shaman_ancestral_wave"
const WOLF_CLAWS := "shaman_wolf_claws"
const SPIRIT_LINK := "shaman_spirit_link"
const ANCESTOR_STAMPEDE := "shaman_ancestor_stampede"

const FIRE_TOTEM := "shaman_fire_totem"
const CHAIN_LIGHTNING := "shaman_chain_lightning"
const TIDAL_WAVE := "shaman_tidal_wave"
const STONE_SPIKES := "shaman_stone_spikes"
const STORM_STEP := "shaman_storm_step"
const ELEMENTAL_CONVERGENCE := "shaman_elemental_convergence"

# Compatibility aliases used by saves/tests from the 0.19 prototype.
const LEGACY_SPIRIT_BOLT := "pocisk_ducha"
const LEGACY_RENEWAL_TOTEM := "totem_odnowy"
const LEGACY_ECHO_ANCESTORS := "echo_przodkow"
const LEGACY_STORM_CHAIN := "lancuch_blyskawic"
const ECHO_ANCESTORS := SPIRIT_LINK
const STORM_CHAIN := CHAIN_LIGHTNING

const SPIRIT_CALLER := "shaman_spirit_caller"
const STORM_WEAVER := "shaman_storm_weaver"
const SPIRIT_SHAMAN := SPIRIT_CALLER
const ELEMENTALIST := STORM_WEAVER

const SPIRIT_PER_BASIC_HIT := 10.0
const BURST_MIN_COST := 25.0
const BURST_MAX_COST := 100.0
const ACTIVE_SLOT_COUNT := 4
const BASE_TOTEM_CAP := 1

const SPIRIT_ABILITY_ORDER: PackedStringArray = [SPIRIT_BOLT, RENEWAL_TOTEM, ANCESTRAL_WAVE, WOLF_CLAWS, SPIRIT_LINK, ANCESTOR_STAMPEDE]
const ELEMENTAL_ABILITY_ORDER: PackedStringArray = [FIRE_TOTEM, CHAIN_LIGHTNING, TIDAL_WAVE, STONE_SPIKES, STORM_STEP, ELEMENTAL_CONVERGENCE]
const ALL_ABILITY_ORDER: PackedStringArray = [SPIRIT_BOLT, RENEWAL_TOTEM, ANCESTRAL_WAVE, WOLF_CLAWS, SPIRIT_LINK, ANCESTOR_STAMPEDE, FIRE_TOTEM, CHAIN_LIGHTNING, TIDAL_WAVE, STONE_SPIKES, STORM_STEP, ELEMENTAL_CONVERGENCE]

const ABILITIES := {
	SPIRIT_BOLT: {
		"name": "Spirit Bolt",
		"description": "A spirit projectile that refunds Spirit on a confirmed hit.",
		"kind": "ranged_single",
		"resource_cost": 20.0,
		"resource_gain_on_hit": 10.0,
		"cooldown": 1.0,
		"damage_multiplier": 1.15,
		"range": 12.0,
		"icon": "res://assets/ui/abilities/shaman_spirit_bolt.png",
	},
	RENEWAL_TOTEM: {
		"name": "Renewal Totem",
		"description": "After three seconds, releases a large first heal followed by smaller pulses.",
		"kind": "renewal_totem",
		"resource_cost": 35.0,
		"cooldown": 12.0,
		"duration": 15.0,
		"initial_delay": 3.0,
		"pulse_interval": 3.0,
		"first_healing_multiplier": 1.8,
		"pulse_healing_multiplier": 0.55,
		"range": 6.0,
		"icon": "res://assets/ui/abilities/shaman_renewal_totem.png",
	},
	ANCESTRAL_WAVE: {
		"name": "Ancestral Wave", "description": "A spirit cone that wounds enemies and lightly heals allies.",
		"kind": "mixed_cone", "resource_cost": 30.0, "cooldown": 5.0,
		"damage_multiplier": 0.95, "healing_multiplier": 0.7, "range": 7.0, "half_arc_degrees": 48.0,
		"icon": "res://assets/ui/abilities/shaman_echo_ancestors.png",
	},
	WOLF_CLAWS: {
		"name": "Wolf Claws", "description": "Empowers Spirit Strike with faster, stronger spectral claws.",
		"kind": "self_buff", "resource_cost": 30.0, "cooldown": 10.0, "duration": 6.0,
		"damage_multiplier": 1.25, "attack_interval": 0.48,
		"icon": "res://assets/ui/abilities/shaman_spirit_bolt.png",
	},
	SPIRIT_LINK: {
		"name": "Spirit Link", "description": "Links one ally so part of subsequent healing reaches the other endpoint.",
		"kind": "ally_link", "resource_cost": 40.0, "cooldown": 12.0, "duration": 8.0, "transfer_ratio": 0.35, "range": 12.0,
		"icon": "res://assets/ui/abilities/shaman_echo_ancestors.png",
	},
	ANCESTOR_STAMPEDE: {
		"name": "Ancestor Stampede", "description": "Three spectral waves damage a corridor and leave restorative energy.",
		"kind": "ultimate_line", "resource_cost": 100.0, "cooldown": 30.0, "range": 12.0, "half_width": 2.2,
		"wave_count": 3, "damage_multiplier": 0.72, "healing_multiplier": 0.8,
		"icon": "res://assets/ui/abilities/shaman_echo_ancestors.png",
	},
	FIRE_TOTEM: {
		"name": "Fire Totem", "description": "A bounded totem that fires at the nearest enemy.",
		"kind": "fire_totem", "resource_cost": 30.0, "cooldown": 10.0, "duration": 12.0,
		"initial_delay": 1.5, "pulse_interval": 2.0, "damage_multiplier": 0.55, "range": 9.0,
		"icon": "res://assets/ui/abilities/shaman_renewal_totem.png",
	},
	CHAIN_LIGHTNING: {
		"name": "Chain Lightning",
		"description": "Lightning jumps between four targets and reacts with Wet.",
		"kind": "chain_ranged",
		"resource_cost": 35.0,
		"cooldown": 6.0,
		"damage_multiplier": 1.25,
		"range": 10.0,
		"jump_range": 5.0,
		"max_targets": 4,
		"jump_multiplier": 0.78,
		"icon": "res://assets/ui/abilities/shaman_storm_chain.png",
	},
	TIDAL_WAVE: {
		"name": "Tidal Wave", "description": "A broad line that damages, marks Wet and pushes light targets.",
		"kind": "element_line", "resource_cost": 30.0, "cooldown": 5.0, "range": 10.0, "half_width": 2.4,
		"damage_multiplier": 0.9, "wet_duration": 5.0, "icon": "res://assets/ui/abilities/shaman_storm_chain.png",
	},
	STONE_SPIKES: {
		"name": "Stone Spikes", "description": "A telegraphed line of stone that damages and staggers.",
		"kind": "element_line", "resource_cost": 35.0, "cooldown": 7.0, "range": 9.0, "half_width": 1.35,
		"damage_multiplier": 1.35, "stagger_duration": 0.7, "icon": "res://assets/ui/abilities/shaman_storm_chain.png",
	},
	STORM_STEP: {
		"name": "Storm Step", "description": "A short dash that leaves one lightning discharge.",
		"kind": "movement_burst", "resource_cost": 25.0, "cooldown": 5.0, "travel_distance": 4.0,
		"damage_multiplier": 0.8, "range": 5.0, "icon": "res://assets/ui/abilities/shaman_storm_chain.png",
	},
	ELEMENTAL_CONVERGENCE: {
		"name": "Elemental Convergence", "description": "Fire, water and lightning pulse in sequence and trigger reactions.",
		"kind": "ultimate_area", "resource_cost": 100.0, "cooldown": 30.0, "range": 7.0,
		"damage_multiplier": 1.8, "wet_duration": 5.0, "icon": "res://assets/ui/abilities/shaman_storm_chain.png",
	},
}

const SPECIALIZATIONS := {
	SPIRIT_CALLER: {
		"name": "Spirit Shaman",
		"description": "An offensive spirit guide whose confirmed hits accelerate the oldest totem.",
		"passive": "Ancestral Current",
	},
	STORM_WEAVER: {
		"name": "Elementalist",
		"description": "Combines simple fire, water, earth and lightning reactions.",
		"passive": "Elemental Residue",
	},
}

@export var auto_tick := true
@export var resource_max := 100.0
@export var base_resource_regen := 0.0

var specialization_id := SPIRIT_CALLER
var resource_current := 0.0
var resource_regen_bonus := 0.0
var _active_loadout := PackedStringArray()
var _active_totems: Array[Dictionary] = []
var _elapsed := 0.0
var _wolf_claws_remaining := 0.0
var _linked_ally: Node3D
var _spirit_link_remaining := 0.0
var _cooldowns: Dictionary = {}
var _last_emitted_cooldowns: Dictionary = {}


func _ready() -> void:
	resource_max = maxf(1.0, resource_max)
	resource_current = clampf(resource_current, 0.0, resource_max)
	_reset_cooldowns()
	_apply_default_loadout()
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
func record_basic_hit(hit_count := 1) -> float:
	if hit_count <= 0:
		return 0.0
	if specialization_id == SPIRIT_CALLER and not _active_totems.is_empty():
		var oldest: Dictionary = _active_totems[0]
		oldest.next_pulse = maxf(0.05, float(oldest.next_pulse) - 0.35 * float(hit_count))
	return restore_resource(SPIRIT_PER_BASIC_HIT * float(hit_count))


func try_use_burst(context: Dictionary, requested_spend: float) -> Dictionary:
	if resource_current < BURST_MIN_COST:
		return _failure(TOTEMIC_BURST, "not_enough_spirit", {"required_resource": BURST_MIN_COST})
	var source: Node3D = context.get("source") as Node3D
	if not is_instance_valid(source):
		return _failure(TOTEMIC_BURST, "missing_source")
	var spend := minf(resource_current, clampf(requested_spend, BURST_MIN_COST, BURST_MAX_COST))
	var ratio := (spend - BURST_MIN_COST) / (BURST_MAX_COST - BURST_MIN_COST)
	var result := _base_result(TOTEMIC_BURST, spend, 0.0)
	result.charge_ratio = ratio
	var definition := {
		"range": lerpf(5.0, 9.0, ratio),
		"half_arc_degrees": lerpf(36.0, 62.0, ratio),
		"damage_multiplier": lerpf(1.25, 3.5, ratio),
	}
	_execute_damage_cone(source, context, definition, result)
	_set_resource(resource_current - spend)
	result.resource_after = resource_current
	ability_used.emit(TOTEMIC_BURST, result.duplicate(true))
	ui_state_changed.emit(get_ui_snapshot())
	return result


func try_use(raw_ability_id: String, context: Dictionary) -> Dictionary:
	var ability_id := _canonical_ability_id(raw_ability_id)
	if not ABILITIES.has(ability_id):
		return _failure(raw_ability_id, "unknown_ability")
	if not get_known_ability_order().has(ability_id):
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

	var result := _base_result(ability_id, cost, float(definition.get("cooldown", 0.0)))
	match ability_id:
		SPIRIT_BOLT:
			_execute_spirit_bolt(source, context, definition, result)
		RENEWAL_TOTEM:
			_place_renewal_totem(source, context, definition, result)
		ANCESTRAL_WAVE:
			_execute_ancestral_wave(source, context, definition, result)
		WOLF_CLAWS:
			_wolf_claws_remaining = float(definition.duration)
			result.buff_duration = _wolf_claws_remaining
		SPIRIT_LINK:
			_execute_spirit_link(source, context, definition, result)
		ANCESTOR_STAMPEDE:
			_execute_ancestor_stampede(source, context, definition, result)
		FIRE_TOTEM:
			_place_fire_totem(source, context, definition, result)
		CHAIN_LIGHTNING:
			_execute_storm_chain(source, context, definition, result)
		TIDAL_WAVE:
			_execute_tidal_wave(source, context, definition, result)
		STONE_SPIKES:
			_execute_stone_spikes(source, context, definition, result)
		STORM_STEP:
			_execute_storm_step(source, context, definition, result)
		ELEMENTAL_CONVERGENCE:
			_execute_elemental_convergence(source, context, definition, result)

	var kind := str(definition.get("kind", ""))
	if kind in ["ranged_single", "chain_ranged", "element_line"] and int(result.targets_hit) <= 0:
		return _failure(ability_id, "no_target")
	if kind == "ally_link" and not bool(result.get("linked", false)):
		return _failure(ability_id, "no_target")
	var after := resource_current - cost
	if ability_id == SPIRIT_BOLT and int(result.targets_hit) > 0:
		after += float(definition.get("resource_gain_on_hit", 0.0))
	_set_resource(after)
	result.resource_after = resource_current
	_cooldowns[ability_id] = float(result.cooldown)
	_emit_cooldowns_if_changed(true)
	ability_used.emit(ability_id, result.duplicate(true))
	ui_state_changed.emit(get_ui_snapshot())
	return result


func set_specialization(new_specialization_id: String) -> bool:
	if not SPECIALIZATIONS.has(new_specialization_id):
		return false
	specialization_id = new_specialization_id
	_apply_default_loadout()
	_active_totems.clear()
	_wolf_claws_remaining = 0.0
	_linked_ally = null
	_spirit_link_remaining = 0.0
	var description := str(SPECIALIZATIONS[specialization_id].description)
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
	_elapsed += delta
	var cooldown_changed := false
	for ability_id in ALL_ABILITY_ORDER:
		var before := float(_cooldowns.get(ability_id, 0.0))
		var after := maxf(0.0, before - delta)
		_cooldowns[ability_id] = after
		cooldown_changed = cooldown_changed or not is_equal_approx(before, after)
	if cooldown_changed:
		_emit_cooldowns_if_changed()
	_wolf_claws_remaining = maxf(0.0, _wolf_claws_remaining - delta)
	_spirit_link_remaining = maxf(0.0, _spirit_link_remaining - delta)
	if _spirit_link_remaining <= 0.0:
		_linked_ally = null
	_tick_totems(delta)
	var regen := base_resource_regen + resource_regen_bonus
	if resource_current < resource_max and regen > 0.0:
		var before_resource := resource_current
		_set_resource(resource_current + regen * delta)
		if not is_equal_approx(before_resource, resource_current):
			ui_state_changed.emit(get_ui_snapshot())


func get_ability_definition(ability_id: String) -> Dictionary:
	var canonical := _canonical_ability_id(ability_id)
	if not ABILITIES.has(canonical):
		return {}
	return (ABILITIES[canonical] as Dictionary).duplicate(true)


func get_ability_order() -> PackedStringArray:
	return _active_loadout.duplicate()


func get_known_ability_order() -> PackedStringArray:
	return SPIRIT_ABILITY_ORDER.duplicate() if specialization_id == SPIRIT_CALLER else ELEMENTAL_ABILITY_ORDER.duplicate()


func set_active_loadout(raw_ids: Variant) -> bool:
	if not (raw_ids is Array or raw_ids is PackedStringArray):
		return false
	var candidate := PackedStringArray()
	for raw_id in raw_ids:
		var ability_id := _canonical_ability_id(str(raw_id))
		if candidate.has(ability_id) or not get_known_ability_order().has(ability_id):
			return false
		candidate.append(ability_id)
	if candidate.size() != ACTIVE_SLOT_COUNT:
		return false
	_active_loadout = candidate
	ui_state_changed.emit(get_ui_snapshot())
	return true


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
		"active_slot_count": ACTIVE_SLOT_COUNT,
		"known_ability_ids": get_known_ability_order(),
		"basic_attack": {"id": SPIRIT_STRIKE, "name": "Spirit Strike", "resource_gain_on_hit": SPIRIT_PER_BASIC_HIT},
		"class_power": {"id": TOTEMIC_BURST, "name": "Totemic Burst", "minimum_cost": BURST_MIN_COST, "maximum_cost": BURST_MAX_COST},
		"active_totems": get_active_totem_snapshot(),
		"wolf_claws_remaining": _wolf_claws_remaining,
		"spirit_link_remaining": _spirit_link_remaining,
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


func reset_runtime_state(fill_resource := false) -> void:
	_reset_cooldowns()
	_active_totems.clear()
	_wolf_claws_remaining = 0.0
	_linked_ally = null
	_spirit_link_remaining = 0.0
	_set_resource(resource_max if fill_resource else 0.0)
	_emit_cooldowns_if_changed(true)
	ui_state_changed.emit(get_ui_snapshot())


func get_outgoing_damage_multiplier() -> float:
	return 1.25 if _wolf_claws_remaining > 0.0 else 1.0


func get_basic_attack_interval() -> float:
	return 0.48 if _wolf_claws_remaining > 0.0 else 0.62


func get_active_totem_snapshot() -> Array[Dictionary]:
	var snapshot: Array[Dictionary] = []
	for totem in _active_totems:
		snapshot.append({
			"id": str(totem.get("id", "")),
			"remaining": maxf(0.0, float(totem.get("remaining", 0.0))),
			"next_pulse": maxf(0.0, float(totem.get("next_pulse", 0.0))),
		})
	return snapshot


func _apply_default_loadout() -> void:
	var known := SPIRIT_ABILITY_ORDER if specialization_id == SPIRIT_CALLER else ELEMENTAL_ABILITY_ORDER
	_active_loadout = PackedStringArray()
	for index in ACTIVE_SLOT_COUNT:
		_active_loadout.append(known[index])


func _canonical_ability_id(ability_id: String) -> String:
	match ability_id:
		LEGACY_SPIRIT_BOLT:
			return SPIRIT_BOLT
		LEGACY_RENEWAL_TOTEM:
			return RENEWAL_TOTEM
		LEGACY_ECHO_ANCESTORS:
			return SPIRIT_LINK
		LEGACY_STORM_CHAIN:
			return CHAIN_LIGHTNING
	return ability_id


func _base_result(ability_id: String, cost: float, cooldown: float) -> Dictionary:
	return {
		"success": true, "ability_id": ability_id, "resource_name": RESOURCE_NAME,
		"resource_cost": cost, "resource_after": resource_current - cost, "cooldown": cooldown,
		"targets_hit": 0, "targets_healed": 0, "damage_done": 0.0, "healing_done": 0.0,
		"target_order": PackedStringArray(), "target_positions": [], "target_nodes": [],
	}


func _context_array(context: Dictionary, key: String) -> Array:
	var value: Variant = context.get(key, [])
	return value.duplicate() if value is Array else []


func _remove_totems_of_type(totem_id: String) -> void:
	var kept: Array[Dictionary] = []
	var same_type_count := 0
	for totem in _active_totems:
		if str(totem.get("id", "")) == totem_id:
			same_type_count += 1
			if same_type_count >= BASE_TOTEM_CAP:
				continue
		kept.append(totem)
	_active_totems = kept


func _tick_totems(delta: float) -> void:
	var surviving: Array[Dictionary] = []
	for totem in _active_totems:
		var source: Node3D = totem.get("source") as Node3D
		if not is_instance_valid(source):
			continue
		totem.remaining = float(totem.remaining) - delta
		totem.next_pulse = float(totem.next_pulse) - delta
		while float(totem.next_pulse) <= 0.0 and float(totem.remaining) >= -0.001:
			_pulse_totem(totem)
			totem.next_pulse = float(totem.next_pulse) + float(totem.interval)
		if float(totem.remaining) > 0.0:
			surviving.append(totem)
	_active_totems = surviving


func _pulse_totem(totem: Dictionary) -> void:
	var totem_id := str(totem.id)
	var source: Node3D = totem.source as Node3D
	var result := _base_result(totem_id, 0.0, 0.0)
	result.pulse = true
	result.first_pulse = bool(totem.first)
	if totem_id == RENEWAL_TOTEM:
		var context := {"allies": totem.allies}
		var multiplier := float(totem.first_multiplier) if bool(totem.first) else float(totem.pulse_multiplier)
		var amount := float(totem.healing) * multiplier
		for target in _get_healing_targets(source, context):
			if source.global_position.distance_to(target.global_position) <= float(totem.range) and _heal_target(target, amount):
				result.targets_healed += 1
				result.healing_done += amount
				result.target_order.append(_target_label(target))
				result.target_positions.append(target.global_position)
				_apply_spirit_link_transfer(source, target, amount, result)
	else:
		var candidates: Array = []
		for target in totem.targets:
			if is_instance_valid(target):
				candidates.append(target)
		var target := _nearest_target(source.global_position, candidates, float(totem.range))
		if is_instance_valid(target):
			var amount := float(totem.damage) * float(totem.damage_multiplier)
			_deal_damage(target, amount, source.global_position)
			target.set_meta("mythbounds_burning_until", _elapsed + 3.0)
			result.targets_hit = 1
			result.damage_done = amount
			result.target_order.append(_target_label(target))
			result.target_positions.append(target.global_position)
	totem.first = false
	totem_pulsed.emit(totem_id, result.duplicate(true))
	ui_state_changed.emit(get_ui_snapshot())


func _apply_spirit_link_transfer(source: Node3D, healed_target: Node3D, amount: float, result: Dictionary) -> void:
	if _spirit_link_remaining <= 0.0 or not is_instance_valid(_linked_ally):
		return
	var other: Node3D
	if healed_target == source:
		other = _linked_ally
	elif healed_target == _linked_ally:
		other = source
	else:
		return
	var transfer := amount * 0.35
	if _heal_target(other, transfer):
		result.healing_done += transfer
		result.link_transfer = float(result.get("link_transfer", 0.0)) + transfer


func _execute_damage_cone(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var facing: Vector3 = context.get("facing", Vector3.FORWARD)
	facing.y = 0.0
	facing = facing.normalized() if not facing.is_zero_approx() else Vector3.FORWARD
	var cosine_limit := cos(deg_to_rad(float(definition.get("half_arc_degrees", 45.0))))
	for target_value in _get_damage_targets(context, source):
		var target := target_value as Node3D
		var offset: Vector3 = target.global_position - source.global_position
		var flat := Vector3(offset.x, 0.0, offset.z)
		if flat.is_zero_approx() or flat.length() > float(definition.range) or facing.dot(flat.normalized()) < cosine_limit:
			continue
		var amount := float(context.get("damage", 1.0)) * float(definition.damage_multiplier)
		_deal_damage(target, amount, source.global_position)
		_append_damage_result(target, amount, result)


func _execute_damage_line(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	for target_value in _damage_targets_in_line(source, context, definition):
		var target := target_value as Node3D
		var amount := float(context.get("damage", 1.0)) * float(definition.damage_multiplier)
		_deal_damage(target, amount, source.global_position)
		_append_damage_result(target, amount, result)


func _damage_targets_in_line(source: Node3D, context: Dictionary, definition: Dictionary) -> Array:
	var facing: Vector3 = context.get("facing", Vector3.FORWARD)
	facing.y = 0.0
	facing = facing.normalized() if not facing.is_zero_approx() else Vector3.FORWARD
	var result: Array = []
	for target_value in _get_damage_targets(context, source):
		var target := target_value as Node3D
		var flat: Vector3 = target.global_position - source.global_position
		flat.y = 0.0
		var forward: float = flat.dot(facing)
		var lateral: float = (flat - facing * forward).length()
		if forward >= 0.0 and forward <= float(definition.range) and lateral <= float(definition.half_width):
			result.append(target)
	return result


func _healing_targets_in_line(source: Node3D, context: Dictionary, definition: Dictionary) -> Array:
	var facing: Vector3 = context.get("facing", Vector3.FORWARD)
	facing.y = 0.0
	facing = facing.normalized() if not facing.is_zero_approx() else Vector3.FORWARD
	var result: Array = []
	for target_value in _get_healing_targets(source, context):
		var target := target_value as Node3D
		var flat: Vector3 = target.global_position - source.global_position
		flat.y = 0.0
		var forward: float = flat.dot(facing)
		var lateral: float = (flat - facing * forward).length()
		if forward >= 0.0 and forward <= float(definition.range) and lateral <= float(definition.half_width):
			result.append(target)
	return result


func _append_damage_result(target: Node3D, amount: float, result: Dictionary) -> void:
	result.targets_hit += 1
	result.damage_done += amount
	result.target_order.append(_target_label(target))
	result.target_positions.append(target.global_position)
	result.target_nodes.append(target)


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


func _place_renewal_totem(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	_remove_totems_of_type(RENEWAL_TOTEM)
	_active_totems.append({
		"id": RENEWAL_TOTEM, "source": source, "allies": _context_array(context, "allies"),
		"targets": [], "remaining": float(definition.duration), "next_pulse": float(definition.initial_delay),
		"interval": float(definition.pulse_interval), "first": true, "healing": float(context.get("healing", 1.0)),
		"range": float(definition.range), "first_multiplier": float(definition.first_healing_multiplier),
		"pulse_multiplier": float(definition.pulse_healing_multiplier), "sequence": _elapsed,
	})
	result.totem_placed = true
	result.active_totems = _active_totems.size()
	result.first_pulse_delay = float(definition.initial_delay)


func _place_fire_totem(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	_remove_totems_of_type(FIRE_TOTEM)
	_active_totems.append({
		"id": FIRE_TOTEM, "source": source, "allies": [], "targets": _get_damage_targets(context, source),
		"remaining": float(definition.duration), "next_pulse": float(definition.initial_delay),
		"interval": float(definition.pulse_interval), "first": true, "damage": float(context.get("damage", 1.0)),
		"range": float(definition.range), "damage_multiplier": float(definition.damage_multiplier), "sequence": _elapsed,
	})
	result.totem_placed = true
	result.active_totems = _active_totems.size()
	result.first_pulse_delay = float(definition.initial_delay)


func _execute_ancestral_wave(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	_execute_damage_cone(source, context, definition, result)
	var amount := float(context.get("healing", 1.0)) * float(definition.healing_multiplier)
	for ally in _get_healing_targets(source, context):
		if source.global_position.distance_to(ally.global_position) <= float(definition.range) and _heal_target(ally, amount):
			result.targets_healed += 1
			result.healing_done += amount


func _execute_spirit_link(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var candidates := _get_healing_targets(source, context)
	candidates.erase(source)
	var target := _nearest_target(source.global_position, candidates, float(definition.range))
	if not is_instance_valid(target):
		return
	_linked_ally = target
	_spirit_link_remaining = float(definition.duration)
	result.linked = true
	result.linked_target = _target_label(target)
	result.buff_duration = _spirit_link_remaining


func _execute_ancestor_stampede(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var wave_definition := definition.duplicate(true)
	wave_definition.damage_multiplier = float(definition.damage_multiplier) * float(definition.wave_count)
	_execute_damage_line(source, context, wave_definition, result)
	var amount := float(context.get("healing", 1.0)) * float(definition.healing_multiplier)
	for ally in _healing_targets_in_line(source, context, definition):
		if _heal_target(ally, amount):
			result.targets_healed += 1
			result.healing_done += amount
	result.wave_count = int(definition.wave_count)


func _execute_tidal_wave(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	_execute_damage_line(source, context, definition, result)
	for target in result.get("target_nodes", []):
		if is_instance_valid(target):
			target.set_meta("mythbounds_wet_until", _elapsed + float(definition.wet_duration))
	result.wet_targets = int(result.targets_hit)
	result.pushed_targets = int(result.targets_hit)


func _execute_stone_spikes(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	_execute_damage_line(source, context, definition, result)
	for target in result.get("target_nodes", []):
		if is_instance_valid(target) and target.has_method("apply_stun"):
			target.call("apply_stun", float(definition.stagger_duration))
	result.staggered_targets = int(result.targets_hit)
	result.telegraph_seconds = 0.35


func _execute_storm_step(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	result.travel_distance = float(definition.travel_distance)
	var local_definition := {"range": float(definition.range), "half_arc_degrees": 180.0, "damage_multiplier": float(definition.damage_multiplier)}
	_execute_damage_cone(source, context, local_definition, result)


func _execute_elemental_convergence(source: Node3D, context: Dictionary, definition: Dictionary, result: Dictionary) -> void:
	var targets := _get_damage_targets(context, source)
	var base_damage := float(context.get("damage", 1.0)) * float(definition.damage_multiplier)
	for target in targets:
		if source.global_position.distance_to(target.global_position) > float(definition.range):
			continue
		target.set_meta("mythbounds_burning_until", _elapsed + 4.0)
		target.set_meta("mythbounds_wet_until", _elapsed + float(definition.wet_duration))
		var amount := base_damage * 1.25
		_deal_damage(target, amount, source.global_position)
		result.targets_hit += 1
		result.damage_done += amount
		result.target_order.append(_target_label(target))
		result.target_positions.append(target.global_position)
	result.element_sequence = PackedStringArray(["fire", "water", "lightning"])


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
		var reaction := 1.25 if float(current.get_meta("mythbounds_wet_until", 0.0)) > _elapsed else 1.0
		var amount := base_damage * multiplier * reaction
		_deal_damage(current, amount, source.global_position)
		result.targets_hit += 1
		result.damage_done += amount
		result.target_order.append(_target_label(current))
		result.target_positions.append(current.global_position)
		result.target_nodes.append(current)
		if reaction > 1.0:
			result.wet_reactions = int(result.get("wet_reactions", 0)) + 1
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
