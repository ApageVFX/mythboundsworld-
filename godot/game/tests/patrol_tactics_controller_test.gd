extends SceneTree

const PatrolEnemy := preload("res://scripts/encounters/patrol_enemy.gd")
const PatrolTactics := preload("res://scripts/encounters/patrol_tactics_controller.gd")

class TargetDummy:
	extends Node3D
	var health := 300.0
	var stun_seconds := 0.0

	func take_damage(amount: float, _attacker_position: Vector3 = Vector3.ZERO) -> void:
		health -= maxf(0.0, amount)

	func apply_stun(duration: float) -> void:
		stun_seconds = maxf(stun_seconds, duration)

var failures := PackedStringArray()
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var target := TargetDummy.new()
	target.name = "SharedPlayerTarget"
	target.add_to_group("player")
	root.add_child(target)
	target.global_position = Vector3(0.0, 0.0, 4.5)

	var controller: Node = PatrolTactics.new()
	controller.configure({
		"group_id": "tactics_test",
		"tactic_profile": "coordinated_patrol",
		"retreat_health_ratio": 0.28,
		"retreat_member_count": 1,
		"retreat_timeout_seconds": 8.0,
		"focus_range": 18.0,
	})
	root.add_child(controller)
	var tactic_events: Array[String] = []
	var ability_events: Array[String] = []
	var resolved_events: Array[String] = []
	controller.tactic_changed.connect(func(_group: String, _previous: String, next: String, _reason: String) -> void: tactic_events.append(next))
	controller.ability_ordered.connect(func(_group: String, _member: String, ability: String, _position: Vector3) -> void: ability_events.append(ability))
	controller.encounter_resolved.connect(func(_group: String, outcome: String, survivors: int) -> void: resolved_events.append("%s:%d" % [outcome, survivors]))

	var definitions := [
		{"stable_id": "tactics_warrior", "class_id": "warrior", "role": "leader", "tactical_role": "vanguard", "group_id": "tactics_test", "member_index": 0, "ability_loadout": "shield_wall|power_strike"},
		{"stable_id": "tactics_hunter", "class_id": "hunter", "role": "ranged", "tactical_role": "skirmisher", "group_id": "tactics_test", "member_index": 1, "ability_loadout": "pinning_shot|quick_volley"},
		{"stable_id": "tactics_mage", "class_id": "mage", "role": "caster", "tactical_role": "artillery", "group_id": "tactics_test", "member_index": 2, "ability_loadout": "arc_burst|frost_nova"},
	]
	var members: Array[Node] = []
	for definition in definitions:
		var member: Node = PatrolEnemy.new()
		member.configure(definition)
		root.add_child(member)
		member.set_physics_process(false)
		members.append(member)
		_check(controller.register_member(member), "coordinator accepts member %s once" % member.class_id)
		_check(not controller.register_member(member), "coordinator rejects duplicate member %s" % member.class_id)

	_check(controller.activate(target, Vector3.ZERO), "three-member coordinated patrol activates")
	var engaged: Dictionary = controller.get_runtime_snapshot()
	_check(str(engaged.mode) == "engage" and int(engaged.member_count) == 3, "coordinator enters engage with exactly three members")
	_check(int(engaged.focus_target_id) == target.get_instance_id(), "all tactics share the selected player target")
	_check(tactic_events == ["engage"], "activation emits one readable engage transition")
	_check(members.all(func(member: Node) -> bool: return member.target == target and member.tactical_mode == "engage"), "every member receives the shared target and engage order")
	_check(members.map(func(member: Node) -> String: return str(member.tactical_role)) == ["vanguard", "skirmisher", "artillery"], "data loadouts preserve three distinct tactical roles")

	var hunter: Node = members[1]
	hunter._ability_timer = 0.0
	var target_health_before: float = target.health
	_check(hunter.try_tactical_ability(5.0), "Hunter uses its authored Pinning Shot in range")
	_check(target.health < target_health_before and target.stun_seconds >= 0.35, "Pinning Shot deals damage and exposes control")
	_check(ability_events == ["pinning_shot"], "member ability is re-emitted by the shared coordinator")
	hunter._ability_timer = 0.0
	_check(hunter.try_tactical_ability(5.0) and ability_events == ["pinning_shot", "quick_volley"], "Hunter alternates into its second authored ability")

	var warrior: Node = members[0]
	warrior.health = warrior.max_health * 0.5
	warrior._ability_timer = 0.0
	_check(warrior.try_tactical_ability(1.2), "wounded Vanguard uses Shield Wall before another attack")
	var guarded_health: float = warrior.health
	warrior.take_damage(20.0, Vector3.LEFT)
	_check(is_equal_approx(warrior.health, guarded_health - 11.0), "Shield Wall reduces incoming damage by forty-five percent")

	for member in members:
		member.health = member.max_health * 0.20
	controller.advance(0.25)
	var retreating: Dictionary = controller.get_runtime_snapshot()
	_check(str(retreating.mode) == "retreat" and float(retreating.average_health_ratio) <= 0.21, "shared low health triggers one group retreat")
	_check(tactic_events == ["engage", "retreat"], "retreat produces a stable tactic transition")
	_check(Vector3(retreating.retreat_exit).distance_to(Vector3.ZERO) >= 13.9, "retreat selects an exit beyond the encounter anchor")
	_check(members.all(func(member: Node) -> bool: return member.tactical_mode == "retreat"), "every survivor receives the same retreat order")

	controller.advance(8.1)
	_check(resolved_events == ["retreated:3"], "retreat timeout resolves once with all three survivors")
	await process_frame
	target.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_PATROL_TACTICS_OK checks=%d" % checks)
		quit(0)
	else:
		push_error("MYTHBOUNDS_PATROL_TACTICS_FAILED: %s" % failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
