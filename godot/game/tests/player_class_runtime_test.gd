extends SceneTree


class RuntimeTarget extends Node3D:
	var health := 1000.0
	var damage_events: Array[float] = []

	func take_damage(amount: float, _attacker_position := Vector3.ZERO) -> void:
		damage_events.append(amount)
		health -= amount


var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := root.get_node("GameState")
	var database := root.get_node("KostkaDB")
	var previous_state: Dictionary = game_state.export_state()
	var previous_save_path: String = game_state.save_path
	var previous_current_scene := current_scene
	var test_save_path := "user://cubeforge_player_class_runtime_test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	game_state.save_path = test_save_path
	game_state.reset_progress()

	var packed_scene: PackedScene = load("res://scenes/main.tscn")
	_check(packed_scene != null, "main scene loads for class runtime test")
	if packed_scene == null:
		_restore_state(game_state, previous_state, previous_save_path, test_save_path, previous_current_scene)
		_finish()
		return
	var game := packed_scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	await process_frame

	var player := get_first_node_in_group("player")
	_check(is_instance_valid(player), "main scene spawns a player")
	if not is_instance_valid(player):
		game.queue_free()
		await process_frame
		_restore_state(game_state, previous_state, previous_save_path, test_save_path, previous_current_scene)
		_finish()
		return
	player.set_physics_process(false)

	var warrior_snapshot: Dictionary = player.get_ability_snapshot()
	_check(game_state.player_class == "warrior", "runtime starts as Warrior")
	_check(_controller_count(player) == 1 and player.get_node_or_null("WarriorAbilities") != null, "Warrior owns exactly one ability controller")
	_check(_ability_ids(warrior_snapshot) == PackedStringArray([
		"warrior_charge", "warrior_whirlwind", "warrior_guard_break", "warrior_weapon_guard"
	]), "Weapon Master exposes four canonical active slots")
	_check(str(warrior_snapshot.get("resource_name", "")) == "rage", "Warrior snapshot exposes separate Rage")
	_check(is_zero_approx(float(warrior_snapshot.get("resource_current", -1.0))) and int(warrior_snapshot.get("active_slot_count", 0)) == 4, "Warrior starts with empty Rage and a four-slot contract")
	var expected_warrior: Dictionary = database.build_character("purrianie", "male", "warrior", game_state.specialization, game_state.level)
	_check(is_equal_approx(float(player.max_health), float(expected_warrior.get("stats", {}).get("health", -1.0))), "Warrior runtime uses database class health")

	player.stamina = 61.0
	var physical_stamina := float(player.stamina)
	_check(game_state.set_player_class("shaman", "shaman_spirit_caller"), "GameState accepts Spirit Caller Shaman")
	_check(str(game_state.equipped.get("weapon", "")).is_empty(), "class change safely unequips a weapon restricted to the previous class")
	_check(game_state.equip_first_weapon() == "kostur_poczatkujacego", "quick equip skips the incompatible sword and finds the Shaman staff")
	player.reconfigure_class()
	await process_frame
	var spirit_snapshot: Dictionary = player.get_ability_snapshot()
	_check(_controller_count(player) == 1 and player.get_node_or_null("ShamanAbilities") != null, "class reconfiguration leaves exactly one Shaman controller")
	_check(_ability_ids(spirit_snapshot) == PackedStringArray([
		"shaman_spirit_bolt", "shaman_renewal_totem", "shaman_ancestral_wave", "shaman_wolf_claws"
	]), "Spirit Shaman exposes four canonical active slots")
	_check(str(spirit_snapshot.get("resource_name", "")) == "spirit", "Shaman snapshot exposes its separate Spirit resource")
	var spirit_at_start := float(spirit_snapshot.get("resource_current", -1.0))
	_check(float(spirit_snapshot.get("resource_max", 0.0)) > 0.0 and spirit_at_start >= 0.0 and spirit_at_start < 1.0 and int(spirit_snapshot.get("active_slot_count", 0)) == 4, "Shaman starts effectively empty and exposes four active slots")
	_check(is_equal_approx(float(player.stamina), physical_stamina), "switching to Shaman preserves physical stamina")
	_check(not is_equal_approx(float(spirit_snapshot.get("resource_current", -1.0)), float(player.stamina)), "Spirit is independent from physical stamina")
	var expected_shaman: Dictionary = database.build_character("purrianie", "male", "shaman", game_state.specialization, game_state.level)
	_check(is_equal_approx(float(player.max_health), float(expected_shaman.get("stats", {}).get("health", -1.0))), "Shaman runtime uses database class health")
	_check(not is_equal_approx(float(expected_warrior.get("stats", {}).get("health", 0.0)), float(player.max_health)), "class switch materially changes class statistics")

	for enemy in get_nodes_in_group("enemies"):
		enemy.remove_from_group("enemies")
	var target := RuntimeTarget.new()
	target.name = "ClassRuntimeTarget"
	target.add_to_group("enemies")
	game.add_child(target)
	player.rotation.y = 0.0
	target.global_position = player.global_position + Vector3(0.0, 0.0, 2.0)
	_check(game_state.equip_item_to_slot("kostur_poczatkujacego", "weapon", false, false), "Shaman can explicitly equip the staff used by the basic attack")
	var staff_progress_before := _skill_progress(game_state.weapon_skills.get("kostury", {}))
	var target_health_before := target.health
	player.attack_cooldown = 0.0
	var spirit_before_lmb := float(player.get_ability_snapshot().get("resource_current", 0.0))
	player.attack()
	_check(target.health < target_health_before, "Shaman basic staff attack damages a stable forward target")
	_check(is_equal_approx(float(player.get_ability_snapshot().get("resource_current", 0.0)) - spirit_before_lmb, 10.0), "confirmed Shaman LMB hit generates ten Spirit")
	var staff_progress_after_attack := _skill_progress(game_state.weapon_skills.get("kostury", {}))
	_check(staff_progress_after_attack > staff_progress_before, "successful Shaman basic attack advances staff proficiency")
	game_state.unequip_slot("weapon", false, false)
	var unarmed_health_before := target.health
	player.attack_cooldown = 0.0
	player.attack()
	_check(is_equal_approx(target.health, unarmed_health_before) and _skill_progress(game_state.weapon_skills.get("kostury", {})) == staff_progress_after_attack, "an empty weapon slot cannot deal basic-attack damage or farm proficiency")
	game_state.equip_item_to_slot("kostur_poczatkujacego", "weapon", false, false)
	player.ability_controller.call("set_resource", 40.0)

	var stamina_before_spell := float(player.stamina)
	var spirit_before_spell := float(player.get_ability_snapshot().get("resource_current", 0.0))
	var target_health_before_spell := target.health
	player.call("_use_ability_slot", 0)
	var after_spell: Dictionary = player.get_ability_snapshot()
	_check(target.health < target_health_before_spell, "Shaman Spirit Bolt damages the runtime target")
	_check(float(after_spell.get("resource_current", spirit_before_spell)) < spirit_before_spell, "Spirit Bolt spends Spirit")
	_check(is_equal_approx(float(player.stamina), stamina_before_spell), "casting a Shaman spell does not spend physical stamina")
	_check(_skill_progress(game_state.weapon_skills.get("kostury", {})) > staff_progress_after_attack, "successful Shaman spell advances staff proficiency")

	physical_stamina = float(player.stamina)
	_check(game_state.set_player_class("shaman", "shaman_storm_weaver"), "GameState accepts Storm Weaver Shaman")
	player.reconfigure_class()
	await process_frame
	var storm_snapshot: Dictionary = player.get_ability_snapshot()
	_check(_controller_count(player) == 1, "specialization reconfiguration keeps one controller")
	_check(_ability_ids(storm_snapshot) == PackedStringArray([
		"shaman_fire_totem", "shaman_chain_lightning", "shaman_tidal_wave", "shaman_stone_spikes"
	]), "Elementalist exposes four canonical active slots")
	_check(str(storm_snapshot.get("specialization_id", "")) == "shaman_storm_weaver", "snapshot reports the active Shaman specialization")
	_check(is_equal_approx(float(player.stamina), physical_stamina), "changing Shaman specialization preserves physical stamina")
	player.ability_controller.call("set_resource", 100.0)
	var shaman_health_before_burst := target.health
	player._class_power_charge_time = player.CLASS_POWER_MAX_CHARGE_SECONDS
	player._class_power_charging = true
	player.call("_use_class_power_action")
	_check(target.health < shaman_health_before_burst and is_zero_approx(float(player.get_ability_snapshot().get("resource_current", -1.0))), "fully charged Shaman RMB spends 100 Spirit and damages the target")
	_check(is_equal_approx(float(player.stamina), physical_stamina), "Shaman RMB remains independent from movement stamina")

	_check(game_state.set_player_class("warrior", "warrior_blademaster"), "GameState can return to Warrior")
	_check(str(game_state.equipped.get("weapon", "")).is_empty(), "returning to Warrior safely unequips the Shaman-only staff")
	player.reconfigure_class()
	await process_frame
	var restored_warrior: Dictionary = player.get_ability_snapshot()
	_check(_controller_count(player) == 1 and player.get_node_or_null("WarriorAbilities") != null and player.get_node_or_null("ShamanAbilities") == null, "returning to Warrior replaces the Shaman controller")
	_check(_ability_ids(restored_warrior) == PackedStringArray([
		"warrior_charge", "warrior_whirlwind", "warrior_guard_break", "warrior_weapon_guard"
	]), "returning to Warrior restores four Weapon Master slots")
	_check(str(restored_warrior.get("resource_name", "")) == "rage" and is_zero_approx(float(restored_warrior.get("resource_current", -1.0))), "returning to Warrior restores empty Rage without changing physical stamina")
	game_state.equipped["weapon"] = "kostur_poczatkujacego"
	var transitional_health_before := target.health
	var transitional_staff_progress := _skill_progress(game_state.weapon_skills.get("kostury", {}))
	player.attack_cooldown = 0.0
	player.attack()
	_check(is_equal_approx(target.health, transitional_health_before) and _skill_progress(game_state.weapon_skills.get("kostury", {})) == transitional_staff_progress and str(player.get_weapon_skill_combat_snapshot().get("skill_id", "")).is_empty(), "Player rejects an incompatible weapon even during a transient raw equipment state")
	game_state.equipped["weapon"] = ""
	var warrior_weapon_id := str(game_state.equip_first_weapon())
	_check(not warrior_weapon_id.is_empty() and game_state.can_equip_item_in_slot(warrior_weapon_id, "weapon"), "Warrior equips a compatible starter weapon for the canonical loop")
	var warrior_stamina_before := float(player.stamina)
	var warrior_health_before := target.health
	player.attack_cooldown = 0.0
	player.attack()
	var rage_after_lmb := float(player.get_ability_snapshot().get("resource_current", 0.0))
	_check(target.health < warrior_health_before and rage_after_lmb > 0.0, "confirmed Warrior LMB damage generates Rage")
	_check(is_equal_approx(float(player.stamina), warrior_stamina_before), "Warrior LMB does not spend movement stamina")
	player.ability_controller.call("set_resource", 100.0)
	var health_before_finisher := target.health
	player._class_power_charge_time = player.CLASS_POWER_MAX_CHARGE_SECONDS
	player._class_power_charging = true
	player.call("_use_class_power_action")
	_check(target.health < health_before_finisher and is_zero_approx(float(player.get_ability_snapshot().get("resource_current", -1.0))), "fully charged Warrior RMB spends 100 Rage and damages the target")
	_check(is_equal_approx(float(player.stamina), warrior_stamina_before), "Warrior RMB remains independent from movement stamina")

	game.queue_free()
	await process_frame
	_restore_state(game_state, previous_state, previous_save_path, test_save_path, previous_current_scene)
	_finish()


func _controller_count(player: Node) -> int:
	var count := 0
	for child in player.get_children():
		if child.has_method("try_use") and child.has_method("get_ui_snapshot"):
			count += 1
	return count


func _ability_ids(snapshot: Dictionary) -> PackedStringArray:
	var ids := PackedStringArray()
	for raw_ability in snapshot.get("abilities", []):
		if raw_ability is Dictionary:
			ids.append(str(raw_ability.get("id", "")))
	return ids


func _skill_progress(raw_state: Variant) -> float:
	if not raw_state is Dictionary:
		return 0.0
	var state: Dictionary = raw_state
	return float(state.get("points", 0)) * 100000.0 + float(state.get("xp", 0.0))


func _restore_state(game_state: Node, previous_state: Dictionary, previous_save_path: String, test_save_path: String, previous_current_scene: Node) -> void:
	current_scene = previous_current_scene if is_instance_valid(previous_current_scene) else null
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("CUBEFORGE_PLAYER_CLASS_RUNTIME_OK checks=45")
		quit(0)
	else:
		print("CUBEFORGE_PLAYER_CLASS_RUNTIME_FAILED: ", failures)
		quit(1)
