extends SceneTree

class CombatTarget extends Node3D:
	var health := 500.0
	var healing_received := 0.0
	var damage_events: Array[float] = []

	func take_damage(amount: float, _attacker_position := Vector3.ZERO) -> void:
		damage_events.append(amount)
		health -= amount

	func receive_healing(amount: float) -> void:
		healing_received += amount
		health += amount


var failures: PackedStringArray = []
var used_signal_count := 0
var failed_signal_count := 0
var resource_signal_count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var controller_script: Script = load("res://scripts/shaman_abilities.gd")
	_check(controller_script != null, "Shaman ability controller loads")
	if controller_script == null:
		_finish()
		return
	var controller: Node = controller_script.new()
	controller.auto_tick = false
	root.add_child(controller)
	controller.ability_used.connect(func(_id: String, _result: Dictionary): used_signal_count += 1)
	controller.ability_failed.connect(func(_id: String, _reason: String): failed_signal_count += 1)
	controller.resource_changed.connect(func(_current: float, _maximum: float): resource_signal_count += 1)
	await process_frame

	var shaman := CombatTarget.new()
	shaman.name = "Shaman"
	root.add_child(shaman)
	shaman.global_position = Vector3.ZERO
	var first := _make_target("First", Vector3(0.0, 0.0, -4.0))
	var second := _make_target("Second", Vector3(2.5, 0.0, -5.0))
	var third := _make_target("Third", Vector3(5.5, 0.0, -5.0))
	var fourth := _make_target("Fourth", Vector3(9.5, 0.0, -5.0))
	var isolated := _make_target("Isolated", Vector3(-11.0, 0.0, 0.0))
	var ally := _make_target("Ally", Vector3(3.0, 0.0, 0.0))
	var far_ally := _make_target("FarAlly", Vector3(8.0, 0.0, 0.0))

	var base_context := {
		"source": shaman,
		"targets": [isolated, third, first, fourth, second],
		"damage": 20.0,
		"healing": 25.0,
	}
	_check(controller.specialization_id == controller.SPIRIT_CALLER, "Spirit Caller is the deterministic default specialization")
	_check(Array(controller.get_ability_order()) == [controller.SPIRIT_BOLT, controller.RENEWAL_TOTEM, controller.ECHO_ANCESTORS], "Spirit Caller exposes Bolt, Totem and Echo only")
	_check(controller.get_ability_for_slot(1) == controller.SPIRIT_BOLT and controller.get_ability_for_slot(3) == controller.ECHO_ANCESTORS, "One-based slot lookup follows Spirit Caller loadout")
	_check(controller.get_ability_for_slot(0).is_empty() and controller.get_ability_for_slot(4).is_empty(), "Invalid slots return stable empty ability")
	var inactive_chain: Dictionary = controller.try_use(controller.STORM_CHAIN, base_context)
	_check(not inactive_chain.success and inactive_chain.reason == "inactive_specialization_ability", "Spirit Caller cannot cast Storm Weaver signature")

	var bolt: Dictionary = controller.try_use(controller.SPIRIT_BOLT, base_context)
	_check(bolt.success, "Spirit Bolt succeeds")
	_check(bolt.targets_hit == 1 and bolt.target_order[0] == "First", "Spirit Bolt deterministically selects nearest target")
	_check(is_equal_approx(first.damage_events[0], 20.0), "Spirit Bolt applies deterministic single-target damage")
	_check(is_equal_approx(bolt.resource_after, 88.0), "Spirit Bolt spends internal spirit")
	_check(bolt.target_positions.size() == 1 and bolt.target_positions[0] == first.global_position, "Spirit Bolt result exposes VFX target position")
	var repeated: Dictionary = controller.try_use(controller.SPIRIT_BOLT, base_context)
	_check(not repeated.success and repeated.reason == "cooldown", "Cooldown rejects immediate Spirit Bolt repeat")
	controller.advance_time(1.25)
	_check(is_zero_approx(controller.get_cooldown_remaining(controller.SPIRIT_BOLT)), "Cooldown expires deterministically")
	_check(is_equal_approx(controller.resource_current, 95.5), "Spirit Caller regenerates spirit while cooldown advances")

	controller.set_resource(5.0)
	var starved: Dictionary = controller.try_use(controller.ECHO_ANCESTORS, base_context)
	_check(not starved.success and starved.reason == "not_enough_spirit", "Spirit cost is enforced")
	controller.set_resource(100.0)

	var totem_context := base_context.duplicate()
	totem_context.allies = [ally, ally, far_ally]
	var totem: Dictionary = controller.try_use(controller.RENEWAL_TOTEM, totem_context)
	_check(totem.success and totem.targets_healed == 2, "Renewal Totem heals source and unique nearby ally")
	_check(is_equal_approx(totem.healing_done, 70.0), "Renewal Totem reports specialized total healing")
	_check(is_equal_approx(shaman.healing_received, 35.0) and is_equal_approx(ally.healing_received, 35.0), "Renewal Totem applies its specialized pulse")
	_check(is_zero_approx(far_ally.healing_received), "Renewal Totem respects range")
	_check(totem.target_positions == [shaman.global_position, ally.global_position], "Renewal Totem exposes ordered VFX positions")
	controller.advance_time(12.0)

	controller.set_resource(100.0)
	var echo_context := base_context.duplicate()
	echo_context.allies = [third, first, second, ally, fourth, ally]
	var echo: Dictionary = controller.try_use(controller.ECHO_ANCESTORS, echo_context)
	_check(echo.success and echo.targets_healed == 4, "Spirit Caller Echo heals four unique targets")
	_check(Array(echo.target_order) == ["Shaman", "Ally", "First", "Second"], "Echo chooses healing targets deterministically by distance")
	_check(is_equal_approx(echo.healing_done, 190.0), "Echo healing is deterministic")
	_check(echo.target_positions == [shaman.global_position, ally.global_position, first.global_position, second.global_position], "Echo exposes ordered VFX target positions")
	_check(is_equal_approx(echo.resource_after, 76.0) and is_equal_approx(float(echo.cooldown), 7.0), "Echo uses specialization cost and cooldown")

	var spirit_totem: Dictionary = controller.get_ability_definition(controller.RENEWAL_TOTEM)
	_check(is_equal_approx(float(spirit_totem.resource_cost), 24.0), "Spirit Caller reduces Totem cost")
	_check(is_equal_approx(float(spirit_totem.healing_multiplier), 1.4), "Spirit Caller strengthens Totem healing")
	controller.set_resource(0.0)
	controller.advance_time(2.0)
	_check(is_equal_approx(controller.resource_current, 12.0), "Spirit Caller increases passive spirit regeneration")
	controller.advance_time(5.0)
	_check(is_zero_approx(controller.get_cooldown_remaining(controller.ECHO_ANCESTORS)), "Echo cooldown expires deterministically")

	_check(controller.set_specialization(controller.STORM_WEAVER), "Storm Weaver specialization can be selected")
	_check(Array(controller.get_ability_order()) == [controller.SPIRIT_BOLT, controller.RENEWAL_TOTEM, controller.STORM_CHAIN], "Storm Weaver replaces only slot three with Chain Lightning")
	_check(controller.get_ability_for_slot(3) == controller.STORM_CHAIN, "Slot three lookup follows Storm Weaver loadout")
	var inactive_echo: Dictionary = controller.try_use(controller.ECHO_ANCESTORS, echo_context)
	_check(not inactive_echo.success and inactive_echo.reason == "inactive_specialization_ability", "Storm Weaver cannot cast Spirit Caller signature")
	var storm_definition: Dictionary = controller.get_ability_definition(controller.STORM_CHAIN)
	_check(int(storm_definition.max_targets) == 4 and is_equal_approx(float(storm_definition.resource_cost), 24.0) and is_equal_approx(float(storm_definition.cooldown), 7.0), "Storm Weaver defines chain target cap, cost and cooldown")
	controller.set_resource(100.0)
	var storm_chain: Dictionary = controller.try_use(controller.STORM_CHAIN, base_context)
	_check(storm_chain.success and storm_chain.targets_hit == 4, "Storm Weaver chain reaches a fourth target")
	_check(Array(storm_chain.target_order) == ["First", "Second", "Third", "Fourth"], "Storm Weaver preserves deterministic chain order")
	_check(is_equal_approx(storm_chain.damage_done, 87.872512), "Storm Weaver total damage is deterministic")
	_check(storm_chain.target_positions == [first.global_position, second.global_position, third.global_position, fourth.global_position], "Chain Lightning exposes ordered VFX positions")
	controller.set_resource(0.0)
	controller.advance_time(2.0)
	_check(is_equal_approx(controller.resource_current, 8.0), "Storm Weaver uses base spirit regeneration")

	var ui: Dictionary = controller.get_ui_snapshot()
	_check(ui.class_id == "shaman" and ui.resource_name == "spirit", "UI snapshot exposes class and resource identity")
	_check(ui.resource_current == ui.current and ui.resource_max == ui.max, "UI snapshot exposes current and maximum resource")
	_check(ui.abilities.size() == 3 and ui.abilities[0].slot == 1 and ui.abilities[2].slot == 3, "UI snapshot exposes exactly three numbered Shaman slots")
	_check(ui.abilities[2].id == controller.STORM_CHAIN and ui.abilities.all(func(entry: Dictionary): return entry.id != controller.ECHO_ANCESTORS), "UI snapshot contains only active specialization abilities")
	_check(ui.specialization_id == controller.STORM_WEAVER and ui.spec.id == controller.STORM_WEAVER, "UI snapshot exposes active specialization")
	_check(not bool(ui.abilities[2].available), "UI availability reflects spirit and active cooldown")
	_check(not controller.set_specialization("unknown"), "Unknown specialization is rejected")
	_check(used_signal_count == 4, "Successful casts emit gameplay signal")
	_check(failed_signal_count == 4, "Rejected casts emit failure signal")
	_check(resource_signal_count >= 6, "Resource mutations emit observable state")
	_finish()


func _make_target(target_name: String, position: Vector3) -> CombatTarget:
	var target := CombatTarget.new()
	target.name = target_name
	root.add_child(target)
	target.global_position = position
	return target


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("CUBEFORGE_SHAMAN_ABILITIES_OK checks=49")
		quit(0)
	else:
		print("CUBEFORGE_SHAMAN_ABILITIES_FAILED: ", failures)
		quit(1)
