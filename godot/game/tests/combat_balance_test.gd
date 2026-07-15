extends SceneTree

const CombatBalance = preload("res://scripts/combat_balance.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node("KostkaDB")
	var slime: Dictionary = database.get_entry("creatures", "lesny_slime")
	var beetle: Dictionary = database.get_entry("creatures", "kamienny_zuk")
	var guardian: Dictionary = database.get_entry("creatures", "pradawny_straznik")
	var slime_1 := CombatBalance.resolve_enemy_stats(slime, 1)
	var slime_3 := CombatBalance.resolve_enemy_stats(slime, 3)
	var slime_20 := CombatBalance.resolve_enemy_stats(slime, 20)
	_check(int(slime_1.level) == 1 and is_equal_approx(float(slime_1.health), 120.0), "level-one slime keeps its authored baseline")
	_check(int(slime_3.level) == 3 and float(slime_3.health) > float(slime_1.health) and int(slime_3.xp_reward) > int(slime_1.xp_reward), "enemy health and XP grow with its resolved level")
	_check(slime_20 == slime_3, "enemy scaling clamps every stat at the authored maximum level")
	var guardian_5 := CombatBalance.resolve_enemy_stats(guardian, 5)
	var guardian_8 := CombatBalance.resolve_enemy_stats(guardian, 8)
	_check(int(guardian_5.level) == 5 and is_equal_approx(float(guardian_5.health), 3000.0), "guardian begins at level five with the tuned boss health")
	_check(int(guardian_8.level) == 8 and float(guardian_8.health) > float(guardian_5.health) and float(guardian_8.damage) > float(guardian_5.damage), "guardian scales health and damage through level eight")

	var warrior_slime := CombatBalance.estimate_basic_attack_ttk(float(slime_1.health), 18.0, 0.48)
	var shaman_slime := CombatBalance.estimate_basic_attack_ttk(float(slime_1.health), 20.0, 0.62)
	var beetle_2 := CombatBalance.resolve_enemy_stats(beetle, 2)
	var warrior_beetle := CombatBalance.estimate_basic_attack_ttk(float(beetle_2.health), 20.0, 0.48)
	var shaman_beetle := CombatBalance.estimate_basic_attack_ttk(float(beetle_2.health), 22.0, 0.62)
	var warrior_guardian := CombatBalance.estimate_basic_attack_ttk(float(guardian_5.health), 32.5, 0.48)
	var shaman_guardian := CombatBalance.estimate_basic_attack_ttk(float(guardian_5.health), 33.5, 0.62)
	_check(_in_window(warrior_slime.action_window_seconds, 3.0, 4.5) and _in_window(shaman_slime.action_window_seconds, 3.0, 4.5), "same-level slime basic TTK stays in the three-to-four-second combat window")
	_check(_in_window(warrior_beetle.action_window_seconds, 6.0, 10.0) and _in_window(shaman_beetle.action_window_seconds, 6.0, 10.0), "stone beetle basic TTK stays in the six-to-ten-second combat window")
	_check(_in_window(warrior_guardian.action_window_seconds, 40.0, 60.0) and _in_window(shaman_guardian.action_window_seconds, 40.0, 60.0), "level-five guardian basic TTK stays in the forty-to-sixty-second boss window")
	_check(_relative_gap(float(warrior_guardian.action_window_seconds), float(shaman_guardian.action_window_seconds)) <= 0.3, "ranged and melee boss baselines stay within a thirty-percent pacing gap")
	_check(int(warrior_slime.hits) == 7 and is_equal_approx(float(warrior_slime.seconds_from_first_hit), 2.88), "TTK helper distinguishes first-hit time from the full action window")

	var sword_1: Dictionary = database.weapon_skill_bonuses("miecze", 1)
	var sword_100: Dictionary = database.weapon_skill_bonuses("miecze", 100)
	var sword_300: Dictionary = database.weapon_skill_bonuses("miecze", 300)
	_check(is_equal_approx(float(sword_1.damage_percent), 0.05) and is_equal_approx(float(sword_100.damage_percent), 5.0), "sword mastery converts points into its documented damage percentage")
	_check(is_equal_approx(float(sword_300.damage_percent), 15.0) and float(sword_300.accuracy_percent) > float(sword_100.accuracy_percent), "maximum weapon mastery exposes a meaningful capped-save bonus")

	var sword: Dictionary = database.get_entry("items", "drewniany_miecz")
	var staff: Dictionary = database.get_entry("items", "kostur_poczatkujacego")
	var totem: Dictionary = database.get_entry("items", "totem_srebrnego_laka")
	var leggings: Dictionary = database.get_entry("items", "nogawice_zielonego_szlaku")
	_check(database.can_equip_item("warrior", sword) and not database.can_equip_item("shaman", sword), "sword class restriction accepts Warrior and rejects Shaman")
	_check(database.can_equip_item("shaman", staff) and not database.can_equip_item("warrior", staff), "staff class restriction accepts Shaman and rejects Warrior")
	_check(database.can_equip_item("shaman", totem) and not database.can_equip_item("warrior", totem), "totem remains a Shaman-only off-hand")
	_check(database.can_equip_item("warrior", leggings) and database.can_equip_item("shaman", leggings), "shared leather leggings remain valid for both playable classes")

	if failures.is_empty():
		print("MYTHBOUNDS_COMBAT_BALANCE_OK checks=18")
		quit(0)
	else:
		print("MYTHBOUNDS_COMBAT_BALANCE_FAILED: ", failures)
		quit(1)


func _in_window(value: float, minimum: float, maximum: float) -> bool:
	return value >= minimum and value <= maximum


func _relative_gap(first: float, second: float) -> float:
	return absf(first - second) / maxf(0.001, minf(first, second))


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
