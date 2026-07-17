extends SceneTree


class DamageTarget extends Node3D:
	var health := 1000.0
	var last_damage := 0.0
	var stun_duration := 0.0
	var armor_break_duration := 0.0

	func take_damage(amount: float, _attacker_position := Vector3.ZERO) -> void:
		last_damage = amount
		health -= amount

	func apply_stun(duration: float) -> void:
		stun_duration = duration

	func apply_armor_break(duration: float) -> void:
		armor_break_duration = duration


var failures := PackedStringArray()
var used_signal_count := 0
var failed_signal_count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var controller_script: Script = load("res://scripts/warrior_abilities.gd")
	_check(controller_script != null, "Warrior ability controller loads")
	if controller_script == null:
		_finish()
		return
	var controller: Node = controller_script.new()
	controller.auto_tick = false
	root.add_child(controller)
	controller.ability_used.connect(func(_id: String, _result: Dictionary): used_signal_count += 1)
	controller.ability_failed.connect(func(_id: String, _reason: String): failed_signal_count += 1)
	await process_frame

	var warrior := Node3D.new()
	root.add_child(warrior)
	var front := DamageTarget.new()
	root.add_child(front)
	front.global_position = Vector3(0.0, 0.0, -2.0)
	var back := DamageTarget.new()
	root.add_child(back)
	back.global_position = Vector3(0.0, 0.0, 2.0)
	var edge := DamageTarget.new()
	root.add_child(edge)
	edge.global_position = Vector3(0.0, 0.0, -3.45)
	var context := {
		"source": warrior,
		"targets": [front, back, edge],
		"facing": Vector3.FORWARD,
		"damage": 20.0,
	}

	var initial: Dictionary = controller.get_ui_snapshot()
	_check(initial.resource_name == "rage" and is_zero_approx(float(initial.resource_current)), "Warrior starts with empty separate Rage")
	_check(initial.active_slot_count == 4 and initial.abilities.size() == 4, "Weapon Master exposes four active slots")
	_check(initial.basic_attack == controller.WEAPON_COMBO and initial.right_mouse_ability == controller.WEAPON_FINISHER, "snapshot exposes fixed LMB and RMB actions")
	_check(controller.get_ability_for_slot(1) == controller.CHARGE and controller.get_ability_for_slot(4) == controller.WEAPON_GUARD, "one-based slot lookup covers all four actions")
	_check(controller.get_ability_for_slot(0).is_empty() and controller.get_ability_for_slot(5).is_empty(), "invalid active slots are stable")

	var starved: Dictionary = controller.try_use(controller.CHARGE, context)
	_check(not starved.success and starved.reason == "not_enough_rage", "active abilities cannot consume physical stamina instead of Rage")
	_check(is_equal_approx(controller.record_basic_hit(2), 28.0), "two confirmed LMB hits generate deterministic Rage")
	_check(is_equal_approx(float(controller.get_ui_snapshot().resource_current), 28.0), "generated Rage is visible to UI")
	_check(is_zero_approx(controller.record_basic_hit(0)), "missed LMB cannot generate Rage")

	var charge: Dictionary = controller.try_use(controller.CHARGE, context)
	_check(charge.success and charge.targets_hit == 1, "Charge hits only the readable forward assault area")
	_check(is_equal_approx(front.last_damage, 27.0), "Charge applies deterministic Weapon Master damage")
	_check(front.stun_duration > 0.0, "Charge applies its short supported stagger")
	_check(is_equal_approx(float(charge.resource_after), 8.0), "Charge spends Rage rather than stamina")
	var repeated: Dictionary = controller.try_use(controller.CHARGE, context)
	_check(not repeated.success and repeated.reason == "cooldown", "Charge cooldown rejects immediate repeat")
	controller.advance_time(4.0)
	_check(is_zero_approx(controller.get_cooldown_remaining(controller.CHARGE)), "Charge cooldown expires deterministically")

	controller.set_resource(100.0)
	front.last_damage = 0.0
	back.last_damage = 0.0
	edge.last_damage = 0.0
	var whirlwind: Dictionary = controller.try_use(controller.WHIRLWIND, context)
	_check(whirlwind.success and whirlwind.targets_hit == 3, "Whirlwind performs one circular hit around the Warrior")
	_check(is_equal_approx(float(whirlwind.resource_cost), 30.0), "Weapon Master modifies Whirlwind Rage cost")
	_check(is_equal_approx(float(whirlwind.damage_done), 69.0), "Weapon Master Whirlwind damage is deterministic")

	controller.set_resource(100.0)
	front.armor_break_duration = 0.0
	var guard_break: Dictionary = controller.try_use(controller.GUARD_BREAK, context)
	_check(guard_break.success and guard_break.targets_hit == 1, "Guard Break uses a narrow forward strike")
	_check(front.armor_break_duration > 0.0, "Guard Break applies armor weakness when a target supports it")

	controller.set_resource(100.0)
	var guard: Dictionary = controller.try_use(controller.WEAPON_GUARD, context)
	_check(guard.success and controller.get_incoming_damage_multiplier() < 1.0, "Weapon Guard activates meaningful damage reduction")
	controller.advance_time(2.5)
	_check(is_equal_approx(controller.get_incoming_damage_multiplier(), 1.0), "Weapon Guard expires after its short defensive window")

	controller.set_resource(100.0)
	front.last_damage = 0.0
	var quick_finisher: Dictionary = controller.try_use_finisher(context, 25.0)
	_check(quick_finisher.success and is_equal_approx(float(quick_finisher.resource_cost), 25.0), "quick RMB spends the 25 Rage floor")
	_check(quick_finisher.targets_hit == 1 and is_equal_approx(front.last_damage, 28.0), "quick RMB uses the low charge damage profile")
	_check(is_equal_approx(float(controller.get_ui_snapshot().resource_current), 75.0), "quick RMB leaves unused Rage available")

	controller.set_resource(100.0)
	front.last_damage = 0.0
	var full_finisher: Dictionary = controller.try_use_finisher(context, 100.0)
	_check(full_finisher.success and is_equal_approx(float(full_finisher.resource_cost), 100.0), "fully charged RMB spends the full Rage bar")
	_check(is_equal_approx(front.last_damage, 80.0) and is_equal_approx(float(full_finisher.charge_ratio), 1.0), "full RMB scales to its readable maximum hit")
	_check(is_zero_approx(float(controller.get_ui_snapshot().resource_current)), "full RMB empties Rage")
	var empty_finisher: Dictionary = controller.try_use_finisher(context, 25.0)
	_check(not empty_finisher.success and empty_finisher.reason == "not_enough_rage", "RMB cannot fire below 25 Rage")

	_check(controller.set_specialization(controller.WEAPON_MASTER), "Weapon Master specialization remains selectable by stable save ID")
	_check(controller.get_ui_snapshot().specialization_name == "Weapon Master", "legacy technical specialization ID displays the canonical name")
	_check(controller.get_ability_definition(controller.LEGACY_POWER_STRIKE).name == "Charge", "legacy Power Strike ID migrates to Charge")
	_check(used_signal_count == 6, "every successful class action emits one gameplay signal")
	_check(failed_signal_count == 3, "rejected class actions emit stable failure signals")
	_check(not controller.set_specialization("unknown"), "unknown specialization is rejected")
	_finish()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_WARRIOR_CANONICAL_LOOP_OK checks=35")
		quit(0)
	else:
		print("MYTHBOUNDS_WARRIOR_CANONICAL_LOOP_FAILED: ", failures)
		quit(1)
