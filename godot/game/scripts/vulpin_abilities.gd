extends Node

## Prototypowy kontroler Vulpina (D-054): zasob Cunning i cztery triki.
## Cunning buduje sie WYLACZNIE trafieniami z dystansu >= 6 m — kara za
## walke w zwarciu jest sercem tozsamosci klasy.

signal ability_used(ability_id: String, result: Dictionary)
signal ability_failed(ability_id: String, reason: String)
signal cooldowns_changed(cooldowns: Dictionary)
signal resource_changed(current: float, maximum: float)
signal specialization_changed(specialization_id: String, description: String)
signal ui_state_changed(snapshot: Dictionary)

const ABILITY_ORDER := ["vulpin_fox_step", "vulpin_trick_shot", "vulpin_snare_wire", "vulpin_steady_aim"]
const RESOURCE_MAX := 100.0
const RANGED_BUILD_DISTANCE := 6.0
const BASIC_HIT_CUNNING := 12.0
const COSTS := {
	"vulpin_fox_step": 20.0,
	"vulpin_trick_shot": 30.0,
	"vulpin_snare_wire": 25.0,
	"vulpin_steady_aim": 20.0,
}
const COOLDOWNS := {
	"vulpin_fox_step": 8.0,
	"vulpin_trick_shot": 6.0,
	"vulpin_snare_wire": 12.0,
	"vulpin_steady_aim": 12.0,
}

var specialization_id := "vulpin_trickster"
var cunning := 0.0
var _cooldowns: Dictionary = {}
var _steady_aim_armed := false


func _notify(text: String) -> void:
	var state := get_node_or_null("/root/GameState")
	if state != null:
		state.message_requested.emit(text)


func _process(delta: float) -> void:
	var changed := false
	for ability_id in _cooldowns.keys():
		_cooldowns[ability_id] = maxf(0.0, float(_cooldowns[ability_id]) - delta)
		if _cooldowns[ability_id] <= 0.0:
			_cooldowns.erase(ability_id)
		changed = true
	if changed:
		cooldowns_changed.emit(_cooldowns.duplicate())


func set_specialization(new_specialization_id: String) -> bool:
	if new_specialization_id in ["vulpin_trickster", "vulpin_longshot"]:
		specialization_id = new_specialization_id
	specialization_changed.emit(specialization_id, "Vulpin prototype specialization")
	ui_state_changed.emit(get_ui_snapshot())
	return true


func get_ability_for_slot(slot: int) -> String:
	return ABILITY_ORDER[slot - 1] if slot >= 1 and slot <= ABILITY_ORDER.size() else ""


func record_basic_hit(distance: float) -> void:
	if distance < RANGED_BUILD_DISTANCE:
		return
	_set_cunning(cunning + BASIC_HIT_CUNNING)


func get_outgoing_damage_multiplier() -> float:
	if _steady_aim_armed:
		_steady_aim_armed = false
		ui_state_changed.emit(get_ui_snapshot())
		return 2.0
	return 1.0


func try_use(ability_id: String, context: Dictionary) -> Dictionary:
	if not ability_id in ABILITY_ORDER:
		return {"success": false, "reason": "unknown_ability"}
	if float(_cooldowns.get(ability_id, 0.0)) > 0.0:
		ability_failed.emit(ability_id, "cooldown")
		return {"success": false, "reason": "cooldown"}
	var cost := float(COSTS.get(ability_id, 0.0))
	if cunning < cost:
		ability_failed.emit(ability_id, "resource")
		return {"success": false, "reason": "resource"}
	var source: Node3D = context.get("source")
	if not is_instance_valid(source):
		return {"success": false, "reason": "no_source"}
	var result := {"success": true}
	match ability_id:
		"vulpin_fox_step":
			var facing: Vector3 = context.get("facing", Vector3.FORWARD)
			source.global_position += facing.normalized() * 5.0
			if "invulnerable_time" in source:
				source.invulnerable_time = maxf(float(source.invulnerable_time), 0.25)
			_notify("Fox Step!")
		"vulpin_trick_shot":
			var target: Node3D = source.call("_nearest_enemy_in_front", 16.0) if source.has_method("_nearest_enemy_in_front") else null
			if not is_instance_valid(target):
				ability_failed.emit(ability_id, "no_target")
				return {"success": false, "reason": "no_target"}
			var base_damage := float(context.get("damage", 10.0)) * 1.4
			source.call("deal_damage_to", target, base_damage, source.global_position)
			var second := _nearest_other_enemy(target, 7.0)
			if is_instance_valid(second):
				source.call("deal_damage_to", second, base_damage * 0.7, target.global_position)
				_notify("Trick Shot ricochets!")
		"vulpin_snare_wire":
			var snared: Node3D = source.call("_nearest_enemy_in_front", 10.0) if source.has_method("_nearest_enemy_in_front") else null
			if not is_instance_valid(snared):
				ability_failed.emit(ability_id, "no_target")
				return {"success": false, "reason": "no_target"}
			if "stun_timer" in snared:
				snared.stun_timer = maxf(float(snared.stun_timer), 2.5)
			source.call("deal_damage_to", snared, float(context.get("damage", 10.0)) * 0.4, source.global_position)
			_notify("Snare Wire trips the target!")
		"vulpin_steady_aim":
			_steady_aim_armed = true
			_notify("Steady Aim: next shot is a guaranteed critical.")
	_set_cunning(cunning - cost)
	_cooldowns[ability_id] = float(COOLDOWNS.get(ability_id, 5.0))
	cooldowns_changed.emit(_cooldowns.duplicate())
	ability_used.emit(ability_id, result)
	ui_state_changed.emit(get_ui_snapshot())
	return result


func get_ui_snapshot() -> Dictionary:
	return {
		"class_id": "vulpin",
		"specialization": specialization_id,
		"resource_label": "Cunning",
		"resource_current": cunning,
		"resource_max": RESOURCE_MAX,
		"steady_aim_armed": _steady_aim_armed,
		"slots": ABILITY_ORDER.duplicate(),
		"cooldowns": _cooldowns.duplicate(),
	}


func _set_cunning(value: float) -> void:
	cunning = clampf(value, 0.0, RESOURCE_MAX)
	resource_changed.emit(cunning, RESOURCE_MAX)
	ui_state_changed.emit(get_ui_snapshot())


func _nearest_other_enemy(origin: Node3D, radius: float) -> Node3D:
	var nearest: Node3D
	var nearest_distance := INF
	var tree := origin.get_tree() if is_instance_valid(origin) else null
	if tree == null:
		return null
	for candidate in tree.get_nodes_in_group("enemies"):
		if candidate == origin or not candidate is Node3D or not is_instance_valid(candidate):
			continue
		if not candidate.has_method("take_damage"):
			continue
		var distance: float = origin.global_position.distance_to(candidate.global_position)
		if distance <= radius and distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest
