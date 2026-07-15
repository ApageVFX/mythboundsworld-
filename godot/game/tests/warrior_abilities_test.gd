extends SceneTree

class DamageTarget extends Node3D:
	var health := 500.0
	var last_damage := 0.0
	var stun_duration := 0.0

	func take_damage(amount: float, _attacker_position := Vector3.ZERO) -> void:
		last_damage = amount
		health -= amount

	func apply_stun(duration: float) -> void:
		stun_duration = duration


var failures: PackedStringArray = []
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
	warrior.global_position = Vector3.ZERO
	var front := DamageTarget.new()
	root.add_child(front)
	front.global_position = Vector3(0.0, 0.0, -2.0)
	var back := DamageTarget.new()
	root.add_child(back)
	back.global_position = Vector3(0.0, 0.0, 2.0)
	var far_target := DamageTarget.new()
	root.add_child(far_target)
	far_target.global_position = Vector3(0.0, 0.0, 3.55)

	var base_context := {
		"source": warrior,
		"targets": [front, back, far_target],
		"facing": Vector3.FORWARD,
		"damage": 20.0,
		"stamina": 100.0,
	}
	var strike: Dictionary = controller.try_use(controller.POWER_STRIKE, base_context)
	_check(strike.success, "Power Strike succeeds")
	_check(strike.targets_hit == 1, "Power Strike only hits its forward cone")
	_check(is_equal_approx(front.last_damage, 35.0), "Power Strike applies its damage multiplier")
	_check(front.stun_duration > 0.0, "Power Strike applies a short stun when supported")
	_check(is_equal_approx(strike.stamina_after, 82.0), "Power Strike spends stamina")
	var repeated: Dictionary = controller.try_use(controller.POWER_STRIKE, base_context)
	_check(not repeated.success and repeated.reason == "cooldown", "Cooldown prevents immediate repeat")
	controller.advance_time(3.5)
	_check(is_zero_approx(controller.get_cooldown_remaining(controller.POWER_STRIKE)), "Cooldown expires after elapsed time")

	var low_stamina := base_context.duplicate()
	low_stamina.stamina = 5.0
	var rejected: Dictionary = controller.try_use(controller.WHIRLWIND, low_stamina)
	_check(not rejected.success and rejected.reason == "not_enough_stamina", "Stamina requirement is enforced")

	front.last_damage = 0.0
	back.last_damage = 0.0
	var whirlwind: Dictionary = controller.try_use(controller.WHIRLWIND, base_context)
	_check(whirlwind.success and whirlwind.targets_hit == 2, "Whirlwind hits nearby targets in every direction")
	_check(is_equal_approx(whirlwind.damage_done, 36.0), "Base Whirlwind damage is deterministic")
	controller.advance_time(7.0)

	var cry: Dictionary = controller.try_use(controller.BATTLE_CRY, base_context)
	_check(cry.success and controller.get_outgoing_damage_multiplier() > 1.0, "Battle Cry activates damage buff")
	controller.advance_time(6.0)
	_check(is_equal_approx(controller.get_outgoing_damage_multiplier(), 1.0), "Battle Cry expires")

	_check(controller.set_specialization(controller.BLADEMASTER), "Blademaster specialization can be selected")
	var blademaster_definition: Dictionary = controller.get_ability_definition(controller.WHIRLWIND)
	_check(is_equal_approx(float(blademaster_definition.stamina_cost), 24.0), "Blademaster reduces Whirlwind stamina cost")
	_check(is_equal_approx(float(blademaster_definition.cooldown), 5.0), "Blademaster reduces Whirlwind cooldown")
	front.last_damage = 0.0
	back.last_damage = 0.0
	far_target.last_damage = 0.0
	var blademaster_context := base_context.duplicate()
	blademaster_context.stamina = 24.0
	var blademaster_whirlwind: Dictionary = controller.try_use(controller.WHIRLWIND, blademaster_context)
	_check(blademaster_whirlwind.success and blademaster_whirlwind.targets_hit == 3, "Blademaster Whirlwind gains meaningful range")
	_check(is_equal_approx(blademaster_whirlwind.damage_done, 75.0), "Blademaster Whirlwind gains meaningful damage")
	_check(is_zero_approx(blademaster_whirlwind.stamina_after), "Blademaster Whirlwind uses modified cost")

	var ui: Dictionary = controller.get_ui_snapshot(10.0)
	_check(ui.abilities.size() == 3, "UI snapshot exposes three abilities")
	_check(ui.specialization_id == controller.BLADEMASTER, "UI snapshot exposes specialization")
	_check(not bool(ui.abilities[1].available), "UI availability includes stamina and cooldown")
	_check(used_signal_count == 4, "Successful uses emit UI/gameplay signal")
	_check(failed_signal_count == 2, "Rejected uses emit failure signal")
	_check(not controller.set_specialization("unknown"), "Unknown specialization is rejected")
	_finish()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("CUBEFORGE_WARRIOR_ABILITIES_OK")
		quit(0)
	else:
		print("CUBEFORGE_WARRIOR_ABILITIES_FAILED: ", failures)
		quit(1)
