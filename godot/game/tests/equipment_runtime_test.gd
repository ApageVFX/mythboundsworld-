extends SceneTree

const State = preload("res://scripts/game_state.gd")
const ScoutQuestChain = preload("res://scripts/quests/purrian_scout_quest_chain.gd")

var failures := PackedStringArray()

class DamageProbe extends Node3D:
	var received_damage := 0.0
	func take_damage(amount: float, _attacker_position := Vector3.ZERO) -> void:
		received_damage += amount


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_state := root.get_node("GameState")
	var database := root.get_node("KostkaDB")
	var previous_state: Dictionary = game_state.export_state()
	var previous_save_path: String = game_state.save_path
	var previous_current_scene := current_scene
	var test_save_path := "user://cubeforge_equipment_runtime_test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	game_state.save_path = test_save_path
	game_state.reset_progress()

	var packed_scene: PackedScene = load("res://scenes/main.tscn")
	_check(packed_scene != null, "main scene loads for equipment runtime test")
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
	_check(is_instance_valid(player), "main scene spawns a player for equipment integration")
	if not is_instance_valid(player):
		game.queue_free()
		await process_frame
		_restore_state(game_state, previous_state, previous_save_path, test_save_path, previous_current_scene)
		_finish()
		return
	player.set_physics_process(false)

	var built: Dictionary = database.build_character("purrianie", "male", "warrior", game_state.specialization, game_state.level)
	var baseline: Dictionary = player.get_runtime_stat_snapshot()
	_check(float(baseline.move_speed) >= float(built.stats.speed) - 0.001, "runtime preserves the Purrian movement passive")
	_check(float(baseline.armor) >= float(built.stats.armor) - 0.001, "runtime preserves Warrior base and passive armor")
	var live_slime: Node = null
	for enemy in get_nodes_in_group("enemies"):
		if enemy.has_method("get_enemy_id") and str(enemy.call("get_enemy_id")) == "lesny_slime":
			live_slime = enemy
			break
	if is_instance_valid(live_slime):
		var original_level: int = game_state.level
		live_slime.health = live_slime.max_health * 0.5
		game_state.level = 3
		game.call("_refresh_enemy_scaling")
		var expected_region_level := int(game.call("_danger_level_for", live_slime.global_position, "lesny_slime"))
		_check(int(live_slime.call("get_enemy_level")) == expected_region_level and is_equal_approx(float(live_slime.health), float(live_slime.max_health) * 0.5), "runtime refresh follows regional scaling without healing combat progress")
		game_state.level = original_level
		game.call("_refresh_enemy_scaling")
		live_slime.health = live_slime.max_health
	else:
		_check(false, "runtime level refresh rescales active enemies without healing their combat progress")
	var previous_sword_skill: Dictionary = (game_state.weapon_skills.get("miecze", {}) as Dictionary).duplicate(true)
	game_state.weapon_skills["miecze"] = {"points": 100, "xp": 0.0}
	var skilled: Dictionary = player.get_runtime_stat_snapshot()
	_check(is_equal_approx(float(skilled.effective_damage), float(skilled.damage) * 1.05), "one hundred sword points increase live basic and ability damage by five percent")
	var damage_probe := DamageProbe.new()
	game.add_child(damage_probe)
	damage_probe.add_to_group("enemies")
	damage_probe.global_position = player.global_position + Vector3(0.0, 0.0, 1.0)
	player.rotation.y = 0.0
	player.attack_cooldown = 0.0
	var expected_basic_hit := (float(player.damage) + float(game_state.level) * 1.5) * 1.05
	player.attack()
	_check(is_equal_approx(damage_probe.received_damage, expected_basic_hit), "live Warrior basic attack applies the weapon mastery multiplier to a real target")
	damage_probe.queue_free()
	await process_frame
	game_state.weapon_skills["miecze"] = previous_sword_skill

	game_state.add_item("amulet_straznika_gaju", 1)
	await process_frame
	var equipped: Dictionary = player.get_runtime_stat_snapshot()
	_check(str(game_state.equipped.get("amulet", "")) == "amulet_straznika_gaju", "first acquired amulet auto-equips into its empty slot")
	_check(is_equal_approx(float(equipped.max_health), float(baseline.max_health) + 30.0), "six Stamina from the amulet grants thirty health")
	_check(float(equipped.move_speed) > float(baseline.move_speed) and float(equipped.damage) > float(baseline.damage), "Agility and class-weighted core stats change runtime movement and damage")
	_check(is_equal_approx(float(equipped.armor), float(baseline.armor) + 2.0), "amulet armor is included exactly once")
	_check(float(equipped.versatility) > 0.0 and is_equal_approx(float(equipped.health_regen), 0.25), "Versatility and Spirit expose active universal effects")
	var amulet_visual := player.find_child("GuardianAmulet", true, false) as Node3D
	_check(is_instance_valid(amulet_visual) and amulet_visual.visible, "equipped guardian amulet has a visible voxel model on the Purrian")
	game_state.add_item("nogawice_zielonego_szlaku", 1)
	await process_frame
	_check(str(game_state.equipped.get("legs", "")) == "nogawice_zielonego_szlaku", "first dropped leggings auto-equip into the empty legs slot")
	var live_avatar := player.get_node_or_null("PurrianAvatar") as Node3D
	_check(_find_equipped_slot(live_avatar, "belt") != null and _find_equipped_slot(live_avatar, "legs_l") != null and _find_equipped_slot(live_avatar, "legs_r") != null, "equipped leggings build a readable fitted three-part voxel wearable")
	_check(game_state.save_game(player.global_position), "equipment save includes the newly filled legs slot")
	game_state.unequip_slot("legs", false, false)
	_check(game_state.load_game() and str(game_state.equipped.get("legs", "")) == "nogawice_zielonego_szlaku", "loading restores the saved leggings assignment")
	await process_frame

	player.health = player.max_health
	player.invulnerable_time = 0.0
	var expected_damage := 100.0 * (100.0 / (100.0 + float(player.armor))) * (1.0 - float(player.versatility) * 0.5)
	player.take_damage(100.0)
	_check(is_equal_approx(float(player.max_health - player.health), expected_damage), "armor and half Versatility reduce incoming damage with the documented formula")
	var hud_text := str(game.hud.inventory_label.text)
	_check(hud_text.contains("Grove Guardian Amulet") and hud_text.contains("Armor"), "inventory HUD names the equipped amulet and shows live combat stats")

	var crafting_inventory := {"rdzen_straznika": 1, "ruda_zlota": 3, "material_lniany": 6}
	var craft_check: Dictionary = game.profession_system.get_craft_check("blacksmithing", "amulet_straznika_gaju_kowalstwo", crafting_inventory, 1)
	_check(str(craft_check.get("reason", "")) == "ready", "guardian core and Mira material set satisfy the anvil recipe")
	var craft_result: Dictionary = game.profession_system.craft_recipe("blacksmithing", "amulet_straznika_gaju_kowalstwo", crafting_inventory, 1)
	_check(bool(craft_result.get("success", false)) and int(crafting_inventory.get("amulet_straznika_gaju", 0)) == 1 and not crafting_inventory.has("rdzen_straznika"), "amulet crafting atomically consumes the unique core and creates the equipment")

	var legacy := State.new()
	legacy.save_path = "user://cubeforge_equipment_legacy_test.json"
	legacy.initialize(database)
	root.add_child(legacy)
	legacy.import_state({
		"version": 5,
		"player_class": "shaman",
		"specialization": "shaman_spirit_caller",
		"inventory": {"drewniany_miecz": 1, "kostur_poczatkujacego": 1},
		"equipped": {"weapon": "drewniany_miecz", "armor": "stary_napiersnik"},
	})
	_check(int(legacy.export_state().version) == State.SAVE_VERSION, "version-five save migrates to equipment save version six")
	_check(str(legacy.equipped.weapon) == "kostur_poczatkujacego" and str(legacy.equipped.chest) == "stary_napiersnik", "legacy Shaman receives its staff while the old armor slot migrates to chest")
	var restricted_save := State.new()
	restricted_save.initialize(database)
	root.add_child(restricted_save)
	restricted_save.import_state({
		"version": State.SAVE_VERSION,
		"player_class": "shaman",
		"specialization": "shaman_spirit_caller",
		"inventory": {"drewniany_miecz": 1, "kostur_poczatkujacego": 1},
		"equipped": {"weapon": "drewniany_miecz"},
	})
	_check(str(restricted_save.equipped.weapon).is_empty() and int(restricted_save.inventory.get("drewniany_miecz", 0)) == 1, "current save import returns a newly incompatible weapon to inventory")
	_check(restricted_save.equip_first_weapon() == "kostur_poczatkujacego", "sanitized Shaman save can quick-equip the first compatible weapon")
	restricted_save.queue_free()
	legacy.inventory = {"amulet_straznika_gaju": 1}
	legacy.equipped = State.DEFAULT_EQUIPPED.duplicate(true)
	legacy.equipped.amulet = "amulet_straznika_gaju"
	legacy.equipped.chest = "amulet_straznika_gaju"
	_check(legacy.get_equipped_items().size() == 1, "invalid duplicate equipment references cannot multiply one owned amulet")
	var test_items: Dictionary = database.indexes.get("items", {})
	test_items["test_ring_a"] = {"id": "test_ring_a", "name": "Test Ring A", "kind": "armor", "slot": "ring", "armor_type": "none"}
	test_items["test_ring_b"] = {"id": "test_ring_b", "name": "Test Ring B", "kind": "armor", "slot": "ring", "armor_type": "none"}
	test_items["test_ring_c"] = {"id": "test_ring_c", "name": "Test Ring C", "kind": "armor", "slot": "ring", "armor_type": "none"}
	legacy.inventory = {"test_ring_a": 1, "test_ring_b": 1, "test_ring_c": 1}
	legacy.equipped = State.DEFAULT_EQUIPPED.duplicate(true)
	_check(legacy.equip_item_to_slot("test_ring_a", "ring_1", false, false) and legacy.equip_item_to_slot("test_ring_b", "ring_2", false, false), "both ring slots accept explicit valid equipment")
	legacy.cycle_equipment_slot("ring_1")
	_check(str(legacy.equipped.ring_1) == "test_ring_c" and str(legacy.equipped.ring_2) == "test_ring_b", "cycling ring one changes only ring one and respects owned copy counts")
	legacy.cycle_equipment_slot("ring_2")
	_check(str(legacy.equipped.ring_1) == "test_ring_c" and str(legacy.equipped.ring_2) == "test_ring_a", "cycling ring two changes only ring two")
	for test_ring_id in ["test_ring_a", "test_ring_b", "test_ring_c"]:
		test_items.erase(test_ring_id)

	var completed_three: Dictionary = {
		"version": ScoutQuestChain.SAVE_VERSION,
		"chain_id": ScoutQuestChain.CHAIN_ID,
		"current_index": 3,
		"quests": {
			"mira_zielona_plaga": {"status": ScoutQuestChain.STATUS_COMPLETED, "progress": 3, "reward_claimed": true},
			"mira_zapasy_na_szlak": {"status": ScoutQuestChain.STATUS_COMPLETED, "progress": 3, "reward_claimed": true},
			"mira_stare_sanktuarium": {"status": ScoutQuestChain.STATUS_COMPLETED, "progress": 1, "reward_claimed": true},
			"mira_straznik_gaju": {"status": ScoutQuestChain.STATUS_ACTIVE, "progress": 0, "reward_claimed": false},
		},
	}
	game.quest_manager.import_state(completed_three)
	game_state.world_state["defeated_bosses"] = {"pradawny_straznik": true}
	game.call("_reconcile_current_quest_from_state")
	game.call("_reconcile_current_quest_from_state")
	var guardian_quest: Dictionary = game.quest_manager.get_current_quest()
	_check(str(guardian_quest.status) == ScoutQuestChain.STATUS_READY and int(guardian_quest.progress) == 1, "loaded boss history retroactively completes the active guardian quest exactly once")
	var gold_before: int = int(game_state.gold)
	var xp_before: int = int(game_state.xp)
	game.quest_manager.turn_in_current_quest(game_state)
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(test_save_path))
	var saved_quest: Dictionary = saved.get("quest_state", {}) if saved is Dictionary else {}
	var saved_guardian: Dictionary = saved_quest.get("quests", {}).get("mira_straznik_gaju", {})
	_check(saved is Dictionary and int(saved.get("gold", -1)) == game_state.gold and int(saved.get("xp", -1)) == game_state.xp, "turn-in atomically saves the same XP and gold held in memory")
	_check(str(saved_guardian.get("status", "")) == ScoutQuestChain.STATUS_COMPLETED and bool(saved_guardian.get("reward_claimed", false)) and game_state.gold == gold_before + 55 and game_state.xp >= xp_before, "atomic turn-in save contains the completed guardian quest and its reward")

	game.queue_free()
	await process_frame
	legacy.queue_free()
	await process_frame
	_restore_state(game_state, previous_state, previous_save_path, test_save_path, previous_current_scene)
	_finish()


func _restore_state(game_state: Node, previous_state: Dictionary, previous_save_path: String, test_save_path: String, previous_current_scene: Node) -> void:
	current_scene = previous_current_scene if is_instance_valid(previous_current_scene) else null
	game_state.import_state(previous_state)
	game_state.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://cubeforge_equipment_legacy_test.json"))
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _find_equipped_slot(node: Node, slot_id: String) -> Node:
	if not is_instance_valid(node):
		return null
	if str(node.get_meta("slot_id", node.get_meta("equipment_slot", ""))) == slot_id:
		return node
	for child in node.get_children():
		var found := _find_equipped_slot(child, slot_id)
		if found != null:
			return found
	return null


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("CUBEFORGE_EQUIPMENT_RUNTIME_OK checks=32")
		quit(0)
	else:
		print("CUBEFORGE_EQUIPMENT_RUNTIME_FAILED: ", failures)
		quit(1)
