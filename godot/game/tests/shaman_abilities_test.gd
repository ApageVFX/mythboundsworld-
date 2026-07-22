extends SceneTree

class CombatTarget extends Node3D:
	var health := 500.0
	var healing_received := 0.0
	var damage_events: Array[float] = []
	var stun_received := 0.0

	func take_damage(amount: float, _attacker_position := Vector3.ZERO) -> void:
		damage_events.append(amount)
		health -= amount

	func receive_healing(amount: float) -> void:
		healing_received += amount
		health += amount

	func apply_stun(duration: float) -> void:
		stun_received = maxf(stun_received, duration)


var failures := PackedStringArray()
var used_signal_count := 0
var failed_signal_count := 0
var pulse_events: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var controller_script: Script = load("res://scripts/shaman_abilities.gd")
	_check(controller_script != null, "canonical Shaman controller loads")
	if controller_script == null:
		_finish()
		return
	var controller: Node = controller_script.new()
	controller.auto_tick = false
	root.add_child(controller)
	controller.ability_used.connect(func(_id: String, _result: Dictionary): used_signal_count += 1)
	controller.ability_failed.connect(func(_id: String, _reason: String): failed_signal_count += 1)
	controller.totem_pulsed.connect(func(id: String, result: Dictionary): pulse_events.append({"id": id, "result": result}))
	await process_frame

	var shaman := _make_target("Shaman", Vector3.ZERO)
	var first := _make_target("First", Vector3(0.0, 0.0, 4.0))
	var second := _make_target("Second", Vector3(2.0, 0.0, 5.0))
	var third := _make_target("Third", Vector3(4.0, 0.0, 6.0))
	var fourth := _make_target("Fourth", Vector3(5.0, 0.0, 7.0))
	var side := _make_target("Side", Vector3(7.0, 0.0, 0.0))
	var ally := _make_target("Ally", Vector3(2.0, 0.0, 0.0))
	var context := {
		"source": shaman,
		"targets": [side, fourth, second, first, third],
		"allies": [ally],
		"damage": 20.0,
		"healing": 25.0,
		"facing": Vector3.BACK,
	}

	_check(controller.specialization_id == controller.SPIRIT_SHAMAN, "Spirit Shaman is the default specialization")
	_check(is_zero_approx(controller.resource_current), "Shaman starts with empty Spirit")
	_check(Array(controller.get_known_ability_order()) == Array(controller.SPIRIT_ABILITY_ORDER), "Spirit Shaman knows six authored abilities")
	_check(Array(controller.get_ability_order()) == [controller.SPIRIT_BOLT, controller.RENEWAL_TOTEM, controller.ANCESTRAL_WAVE, controller.WOLF_CLAWS], "Spirit Shaman exposes four default active slots")
	_check(controller.get_ability_for_slot(1) == controller.SPIRIT_BOLT and controller.get_ability_for_slot(4) == controller.WOLF_CLAWS, "one-based slot lookup covers all four slots")
	_check(controller.get_ability_for_slot(0).is_empty() and controller.get_ability_for_slot(5).is_empty(), "invalid slots remain empty")
	_check(not controller.set_active_loadout([controller.SPIRIT_BOLT, controller.SPIRIT_BOLT, controller.SPIRIT_LINK, controller.ANCESTOR_STAMPEDE]), "loadout rejects duplicate abilities")
	_check(controller.set_active_loadout([controller.SPIRIT_BOLT, controller.SPIRIT_LINK, controller.ANCESTRAL_WAVE, controller.ANCESTOR_STAMPEDE]), "four unique known abilities can be assigned")
	_check(controller.get_ability_for_slot(2) == controller.SPIRIT_LINK and controller.get_ability_for_slot(4) == controller.ANCESTOR_STAMPEDE, "custom loadout preserves authored order")

	_check(is_equal_approx(controller.record_basic_hit(1), 10.0) and is_equal_approx(controller.resource_current, 10.0), "confirmed LMB hit generates ten Spirit")
	_check(is_zero_approx(controller.record_basic_hit(0)), "zero hits never generate Spirit")
	var starved: Dictionary = controller.try_use(controller.SPIRIT_BOLT, context)
	_check(not starved.success and starved.reason == "not_enough_spirit", "active spell enforces Spirit cost")
	controller.set_resource(40.0)
	var bolt: Dictionary = controller.try_use(controller.LEGACY_SPIRIT_BOLT, context)
	_check(bolt.success and bolt.ability_id == controller.SPIRIT_BOLT, "legacy Spirit Bolt ID migrates to canonical runtime")
	_check(bolt.targets_hit == 1 and bolt.target_order[0] == "First", "Spirit Bolt selects the nearest valid target")
	_check(is_equal_approx(first.damage_events[-1], 23.0), "Spirit Bolt applies canonical damage")
	_check(is_equal_approx(controller.resource_current, 30.0), "Spirit Bolt pays twenty and refunds ten on hit")
	_check(not controller.try_use(controller.SPIRIT_BOLT, context).success, "Spirit Bolt cooldown rejects immediate repetition")
	controller.advance_time(1.0)
	_check(is_zero_approx(controller.get_cooldown_remaining(controller.SPIRIT_BOLT)), "Spirit Bolt cooldown expires deterministically")

	controller.set_resource(100.0)
	var renewal: Dictionary = controller.try_use(controller.RENEWAL_TOTEM, context)
	_check(renewal.success and renewal.totem_placed and renewal.targets_healed == 0, "Renewal Totem is placed without an instant heal")
	_check(controller.get_active_totem_snapshot().size() == 1 and is_equal_approx(float(controller.get_active_totem_snapshot()[0].next_pulse), 3.0), "Renewal Totem schedules its first pulse after three seconds")
	var before_acceleration := float(controller.get_active_totem_snapshot()[0].next_pulse)
	controller.record_basic_hit(1)
	_check(float(controller.get_active_totem_snapshot()[0].next_pulse) < before_acceleration, "Ancestral Current accelerates the oldest totem on LMB hit")
	controller.advance_time(2.7)
	_check(pulse_events.size() == 1 and pulse_events[0].id == controller.RENEWAL_TOTEM, "accelerated Renewal Totem emits its first pulse")
	var first_pulse: Dictionary = pulse_events[0].result
	_check(first_pulse.first_pulse and first_pulse.targets_healed == 2, "large first pulse heals Shaman and nearby ally")
	_check(is_equal_approx(float(first_pulse.healing_done), 90.0), "large first pulse uses the 1.8 healing multiplier")
	controller.advance_time(3.0)
	_check(pulse_events.size() == 2 and not bool(pulse_events[1].result.first_pulse), "later Renewal pulse is marked as a smaller repeat")
	_check(float(pulse_events[1].result.healing_done) < float(first_pulse.healing_done), "repeat healing is weaker than the opening pulse")
	controller.advance_time(6.4)
	controller.set_resource(100.0)
	var replacement: Dictionary = controller.try_use(controller.RENEWAL_TOTEM, context)
	_check(replacement.success and controller.get_active_totem_snapshot().size() == 1, "base runtime hard-caps one Renewal Totem of the same type")

	controller.set_resource(100.0)
	var wave: Dictionary = controller.try_use(controller.ANCESTRAL_WAVE, context)
	_check(wave.success and wave.targets_hit >= 2 and wave.targets_healed == 2, "Ancestral Wave mixes frontal damage with nearby healing")
	controller.set_resource(100.0)
	var claws: Dictionary = controller.try_use(controller.WOLF_CLAWS, context)
	_check(claws.success and controller.get_outgoing_damage_multiplier() > 1.0 and controller.get_basic_attack_interval() < 0.62, "Wolf Claws strengthens and accelerates Spirit Strike")
	controller.advance_time(6.0)
	_check(is_equal_approx(controller.get_outgoing_damage_multiplier(), 1.0), "Wolf Claws expires deterministically")
	controller.set_resource(100.0)
	var link: Dictionary = controller.try_use(controller.SPIRIT_LINK, context)
	_check(link.success and link.linked_target == "Ally", "Spirit Link selects one nearby ally")
	controller.set_resource(100.0)
	var stampede: Dictionary = controller.try_use(controller.ANCESTOR_STAMPEDE, context)
	_check(stampede.success and stampede.wave_count == 3 and stampede.targets_hit >= 2, "Ancestor Stampede executes three spectral corridor waves")
	_check(is_zero_approx(controller.resource_current), "Spirit ultimate consumes the full resource bar")

	_check(controller.set_specialization(controller.ELEMENTALIST), "Elementalist specialization can be selected")
	_check(Array(controller.get_known_ability_order()) == Array(controller.ELEMENTAL_ABILITY_ORDER), "Elementalist knows six authored abilities")
	_check(Array(controller.get_ability_order()) == [controller.FIRE_TOTEM, controller.CHAIN_LIGHTNING, controller.TIDAL_WAVE, controller.STONE_SPIKES], "Elementalist exposes four default active slots")
	_check(not controller.try_use(controller.SPIRIT_BOLT, context).success, "Elementalist rejects Spirit Shaman abilities")

	pulse_events.clear()
	controller.set_resource(100.0)
	var fire: Dictionary = controller.try_use(controller.FIRE_TOTEM, context)
	_check(fire.success and fire.totem_placed, "Fire Totem enters the shared bounded totem runtime")
	var first_health_before := first.health
	controller.advance_time(1.5)
	_check(pulse_events.size() == 1 and first.health < first_health_before, "Fire Totem shoots the nearest enemy on its first pulse")
	_check(float(first.get_meta("mythbounds_burning_until", 0.0)) > 0.0, "Fire Totem applies a lightweight burning marker")

	controller.set_resource(100.0)
	var tidal: Dictionary = controller.try_use(controller.TIDAL_WAVE, context)
	_check(tidal.success and tidal.wet_targets >= 2 and tidal.pushed_targets == tidal.wet_targets, "Tidal Wave damages, marks Wet and reports push targets")
	controller.set_resource(100.0)
	var chain: Dictionary = controller.try_use(controller.CHAIN_LIGHTNING, context)
	_check(chain.success and chain.targets_hit == 4, "Chain Lightning reaches four deterministic targets")
	_check(int(chain.get("wet_reactions", 0)) >= 2, "lightning reacts with Wet at 1.25x")
	controller.set_resource(100.0)
	var spikes: Dictionary = controller.try_use(controller.STONE_SPIKES, context)
	_check(spikes.success and spikes.staggered_targets >= 1 and first.stun_received > 0.0, "Stone Spikes damages and staggers its line")
	controller.set_resource(100.0)
	var step: Dictionary = controller.try_use(controller.STORM_STEP, context)
	_check(step.success and is_equal_approx(float(step.travel_distance), 4.0), "Storm Step returns a bounded four-metre movement request")
	controller.set_resource(100.0)
	var convergence: Dictionary = controller.try_use(controller.ELEMENTAL_CONVERGENCE, context)
	_check(convergence.success and Array(convergence.element_sequence) == ["fire", "water", "lightning"], "Elemental Convergence executes the authored three-element sequence")
	_check(is_zero_approx(controller.resource_current), "Elementalist ultimate consumes one full Spirit bar")

	controller.set_resource(24.0)
	var weak_burst: Dictionary = controller.try_use_burst(context, 25.0)
	_check(not weak_burst.success and weak_burst.reason == "not_enough_spirit", "Totemic Burst enforces its twenty-five Spirit floor")
	controller.set_resource(100.0)
	var full_burst: Dictionary = controller.try_use_burst(context, 100.0)
	_check(full_burst.success and is_equal_approx(float(full_burst.resource_cost), 100.0) and is_equal_approx(float(full_burst.charge_ratio), 1.0), "fully charged RMB consumes one hundred Spirit")
	_check(full_burst.targets_hit >= 2 and is_zero_approx(controller.resource_current), "fully charged Totemic Burst damages its broad frontal wave")

	controller.set_resource(0.0)
	controller.advance_time(2.0)
	_check(is_zero_approx(controller.resource_current), "Spirit does not regenerate passively without an item bonus")
	controller.set_resource_regen_bonus(2.0)
	controller.advance_time(2.0)
	_check(is_equal_approx(controller.resource_current, 4.0), "explicit equipment regeneration remains supported")
	var ui: Dictionary = controller.get_ui_snapshot()
	_check(ui.abilities.size() == 4 and ui.active_slot_count == 4 and ui.known_ability_ids.size() == 6, "HUD snapshot exposes four active and six known abilities")
	_check(ui.basic_attack.id == controller.SPIRIT_STRIKE and ui.class_power.id == controller.TOTEMIC_BURST, "HUD snapshot exposes permanent LMB and RMB actions")
	_check(ui.specialization_name == "Elementalist" and ui.resource_name == "spirit", "HUD snapshot uses canonical specialization and resource names")
	_check(not controller.set_specialization("unknown"), "unknown specialization is rejected")
	_check(used_signal_count >= 10 and failed_signal_count >= 4, "successful and rejected actions remain observable")

	controller.queue_free()
	for node in [shaman, first, second, third, fourth, side, ally]:
		node.queue_free()
	await process_frame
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
		print("MYTHBOUNDS_SHAMAN_CANONICAL_LOOP_OK checks=59")
		quit(0)
	else:
		print("MYTHBOUNDS_SHAMAN_CANONICAL_LOOP_FAILED: ", failures)
		quit(1)
