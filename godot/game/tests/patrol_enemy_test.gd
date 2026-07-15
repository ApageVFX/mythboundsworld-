extends SceneTree

const PatrolEnemy := preload("res://scripts/encounters/patrol_enemy.gd")
const PatrolVisual := preload("res://scripts/encounters/patrol_enemy_visual.gd")

class TargetDummy:
	extends Node3D
	var health := 200.0
	func take_damage(amount: float) -> void:
		health -= amount

var failures: PackedStringArray = []
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var members: Array[Node] = []
	var definitions := [
		{"stable_id": "night_patrol_leader", "class_id": "warrior", "role": "leader", "tactical_role": "vanguard", "member_index": 0, "formation_offset": Vector3(0, 0, 0), "ability_loadout": "shield_wall|power_strike"},
		{"stable_id": "night_patrol_hunter", "class_id": "hunter", "role": "ranged", "tactical_role": "skirmisher", "member_index": 1, "formation_offset": Vector3(-1.4, 0, 1.0), "ability_loadout": "pinning_shot|quick_volley"},
		{"stable_id": "night_patrol_mage", "class_id": "mage", "role": "caster", "tactical_role": "artillery", "member_index": 2, "formation_offset": Vector3(1.4, 0, 1.0), "ability_loadout": "arc_burst|frost_nova"},
	]
	for definition in definitions:
		var member: Node = PatrolEnemy.new()
		member.configure(definition)
		root.add_child(member)
		members.append(member)
	await process_frame
	_check(members.size() == 3, "patrol creates exactly three class members")
	_check(get_nodes_in_group("class_patrol_enemy").size() == 3, "all members share the lightweight patrol group")
	_check(members.map(func(value: Node) -> String: return str(value.get("class_id"))) == ["warrior", "hunter", "mage"], "patrol exposes warrior, hunter and mage classes from data")
	_check(members[0].max_health > members[1].max_health, "warrior leader is the durable front line")
	_check(members[1].attack_range > members[0].attack_range, "hunter keeps a real ranged profile")
	_check(members[2].attack_range > members[0].attack_range, "mage uses a ranged caster profile")
	_check(members.map(func(value: Node) -> String: return str(value.get("tactical_role"))) == ["vanguard", "skirmisher", "artillery"], "members expose their authored tactical roles")
	for member in members:
		var snapshot: Dictionary = member.get_runtime_snapshot()
		_check(int(snapshot.draw_groups) <= PatrolVisual.MAX_DRAW_GROUPS, "%s stays within six MultiMesh draw groups" % member.class_id)
		_check(int(snapshot.draw_groups) >= 5, "%s keeps a readable class silhouette" % member.class_id)
		_check(member.get_enemy_id() == "wandering_class_patrol", "%s exposes a stable encounter enemy id" % member.class_id)
	var health_before: float = float(members[1].health)
	members[1].take_damage(12.0, Vector3.LEFT)
	_check(is_equal_approx(members[1].health, health_before - 12.0), "patrol members receive combat damage")
	_check(members[0].get_default_drops().size() == 1 and members[1].get_default_drops().is_empty(), "only the leader carries the patrol material reward")
	var target := TargetDummy.new()
	root.add_child(target)
	var mage: Node = members[2]
	mage.set_shared_target(target)
	mage._ability_timer = 0.0
	_check(mage.try_tactical_ability(5.0), "mage executes an authored ranged tactical ability")
	_check(target.health < 200.0 and "arc_burst" in mage.ability_loadout, "Arc Burst damages the shared target")
	mage.set_tactical_order("retreat", Vector3(0.0, 0.0, 12.0), 8.0)
	_check(str(mage.get_runtime_snapshot().tactical_mode) == "retreat", "member snapshot exposes the shared retreat order")
	for member in members:
		member.queue_free()
	target.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_PATROL_ENEMY_OK checks=%d" % checks)
		quit(0)
	else:
		push_error("MYTHBOUNDS_PATROL_ENEMY_FAILED: %s" % failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
