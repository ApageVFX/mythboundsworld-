extends SceneTree

var failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_check(scene != null, "main scene loads")
	if scene == null:
		_finish()
		return
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	await process_frame
	var database := root.get_node_or_null("KostkaDB")
	var game_state := root.get_node_or_null("GameState")
	_check(database != null and not database.project.is_empty(), "CubeForge database loads")
	_check(str(ProjectSettings.get_setting("application/config/name", "")) == "Mythbounds", "game window uses the Mythbounds title")
	_check(str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")) == "CubeForge — Vertical Slice", "Mythbounds keeps the legacy save directory")
	_check(database != null and database.get_all("races").size() == 5, "five races available")
	_check(database != null and database.has_entry("classes", "warrior"), "Warrior data available")
	_check(database != null and database.has_entry("creatures", "kamienny_zuk"), "Stone Beetle data available")
	_check(database != null and database.has_entry("loot_tables", "stone_beetle_loot"), "Stone Beetle loot available")
	_check(database != null and database.has_entry("creatures", "pradawny_straznik"), "Ancient Guardian data available")
	_check(database != null and database.has_entry("loot_tables", "ancient_guardian_loot"), "Ancient Guardian loot available")
	_check(database != null and database.has_entry("items", "rdzen_straznika"), "unique dungeon relic available")
	if database != null:
		var test_voxels: Array = []
		for x in range(4):
			for z in range(4):
				test_voxels.append({"position": [x, 0, z], "color": "#ffffff"})
		var greedy_mesh: ArrayMesh = database.build_voxel_mesh({"voxels": test_voxels, "voxel_scale": 1.0})
		var vertex_count := 0
		for surface_index in range(greedy_mesh.get_surface_count()):
			var arrays: Array = greedy_mesh.surface_get_arrays(surface_index)
			vertex_count += arrays[Mesh.ARRAY_VERTEX].size()
		_check(vertex_count == 36, "greedy meshing merges a 4x4 plate to six quads")
	_check(get_nodes_in_group("player").size() == 1, "one player spawned")
	_check(get_nodes_in_group("enemies").size() == 5, "three slimes and two beetles spawned")
	_check(is_instance_valid(game.dungeon_root) and game.dungeon_root.get_meta("dungeon_id", "") == "zapomniany_gaj", "lazy dungeon landmark spawned")
	_check(not is_instance_valid(game.dungeon_boss), "dungeon boss stays asleep before discovery")
	_check(game.get_node_or_null("HUD") != null, "HUD spawned")
	var chunk_world := game.get_node_or_null("ChunkWorld")
	var world_stats: Dictionary = chunk_world.get_stats() if chunk_world != null else {}
	_check(chunk_world != null and int(world_stats.get("target_chunks", 0)) == 421, "twenty-eight-chunk-wide streamed horizon is requested")
	_check(chunk_world != null and int(world_stats.get("active_chunks", 0)) + int(world_stats.get("pending_chunks", 0)) == 421, "horizon chunks are active or queued")
	_check(chunk_world != null and int(world_stats.get("detail_chunks", 0)) == 13, "near detail ring is fully spawned")
	_check(chunk_world != null and int(chunk_world.get_stats().terrain_triangles) > 0, "stepped terrain meshes spawned")
	var profession_system := game.get_node_or_null("ProfessionSystem")
	_check(profession_system != null and profession_system.get_profession_ids().size() == 6, "six shared professions spawned")
	var streamed_and_fixed_nodes := get_nodes_in_group("gathering_resources")
	var regional_streamer := game.get_node_or_null("StreamedWorldResources")
	_check(streamed_and_fixed_nodes.size() >= 30 and regional_streamer != null and regional_streamer.get_resource_count() > 0, "fixed, loose and regional gathering resources spawn across detailed chunks")
	var gathering_nodes: Array = game.gathering_resources.duplicate()
	var crafting_stations := get_nodes_in_group("crafting_stations")
	_check(crafting_stations.size() >= 4, "the four trail stations spawn, with a streamed village anvil when its POI is active")
	var crafting_menu := game.get_node_or_null("CraftingMenu")
	_check(crafting_menu != null, "crafting menu spawned")
	_check(game.get_node_or_null("PurrianScoutMira") != null, "Purrian scout NPC spawned")
	var quest_manager := game.get_node_or_null("QuestJournal")
	_check(quest_manager != null, "NPC quest chain spawned")
	# The dedicated First Hearth integration test exercises the five-step starter
	# chapter. This smoke section keeps the older Scout's Trail regression focused.
	if quest_manager != null:
		var scout_regression_state: Dictionary = quest_manager.export_state()
		var quest_states: Dictionary = scout_regression_state.get("quests", {})
		for starter_id in ["hearth_vessel_for_road", "hearth_water_for_trail", "hearth_meadow_remedy", "hearth_camp_before_night", "hearth_hold_the_night"]:
			quest_states[starter_id] = {"status": "completed", "progress": 1, "reward_claimed": true}
		scout_regression_state["quests"] = quest_states
		quest_manager.import_state(scout_regression_state)
		game_state.gold = 0
		_check(str(quest_manager.get_current_quest().get("id", "")) == "mira_zielona_plaga", "Scout's Trail remains available after the starter chapter")
	var player := get_first_node_in_group("player")
	if player != null:
		_check(float(player.max_health) > 0.0, "player stats initialized")
		_check(player.get_node_or_null("PurrianAvatar") != null, "detailed Purrian avatar spawned")
		_check(player.get_node_or_null("WarriorAbilities") != null, "Warrior ability controller spawned")
		_check(player.get_ability_snapshot().get("abilities", []).size() == 4, "four Weapon Master abilities available")
		var enemies := get_nodes_in_group("enemies")
		var slimes: Array[Node] = []
		var beetles: Array[Node] = []
		for enemy in enemies:
			if enemy.has_method("get_enemy_id") and str(enemy.get_enemy_id()) == "kamienny_zuk":
				beetles.append(enemy)
			else:
				slimes.append(enemy)
		_check(slimes.size() == 3, "three slimes spawned")
		_check(beetles.size() == 2, "two Stone Beetles spawned")
		if not slimes.is_empty():
			_check(slimes[0].get_node_or_null("ForestSlimeVoxelVisual") != null, "detailed voxel slime spawned")
			_check(not beetles.is_empty() and beetles[0].get_node_or_null("StoneBeetleVoxelVisual") != null, "detailed voxel beetle spawned")
			slimes[0].global_position = player.global_position + Vector3(0.0, 0.0, 2.0)
			var health_before: float = float(slimes[0].health)
			player.ability_controller.call("set_resource", 100.0)
			var stamina_before_ability := float(player.stamina)
			player.call("_use_ability", "warrior_charge")
			await process_frame
			_check(float(slimes[0].health) < health_before and is_equal_approx(float(player.stamina), stamina_before_ability), "integrated Warrior ability damages with Rage and preserves movement stamina")
			_check(game.try_interact(player), "player can interact with scout")
			_check(str(quest_manager.get_current_quest().status) == "active", "scout interaction accepts the quest")
			for enemy in slimes:
				enemy.take_damage(9999.0, player.global_position)
				await process_frame
			_check(get_nodes_in_group("enemies").size() == 2, "three slimes can be defeated")
			_check(get_nodes_in_group("loot").size() >= 1, "defeat creates loot")
			_check(game_state != null and game_state.xp > 0, "defeat grants XP")
			_check(str(quest_manager.get_current_quest().status) == "ready_to_turn_in", "first NPC quest becomes ready")
			_check(game.try_interact(player), "player can turn in quest at scout")
			_check(game_state != null and game_state.gold == 15, "first NPC quest grants gold")
			_check(quest_manager != null and bool(quest_manager.get_quest("mira_zielona_plaga").get("reward_claimed", false)), "first NPC quest completes and pays reward")
			_check(game.try_interact(player), "player can accept collection quest")
			game_state.add_item("galaz", 3)
			await process_frame
			_check(str(quest_manager.get_current_quest().status) == "ready_to_turn_in", "collected loot updates NPC quest")
			_check(game.try_interact(player), "player can turn in collection quest")
			_check(game.try_interact(player), "player can accept exploration quest")
			_check(game_state.discover_location("stare_sanktuarium"), "world discovery is recorded")
			await process_frame
			_check(str(quest_manager.get_current_quest().status) == "ready_to_turn_in", "discovery updates NPC quest")
			_check(game.try_interact(player), "player can turn in exploration quest")
			_check(str(quest_manager.get_current_quest().id) == "mira_straznik_gaju" and game_state.gold == 65, "exploration turn-in unlocks the guardian quest")
			_check(game_state.mark_boss_defeated("pradawny_straznik"), "boss victory can exist before accepting its quest")
			_check(game.try_interact(player), "player accepts the guardian quest")
			_check(str(quest_manager.get_current_quest().status) == "ready_to_turn_in", "boss history retroactively completes the guardian objective")
			_check(game.try_interact(player), "player turns in the guardian quest")
			_check(quest_manager.is_chain_completed() and game_state.gold == 120, "full integrated four-quest chain completes")
			for enemy in beetles:
				enemy.take_damage(9999.0, player.global_position)
				await process_frame
			_check(get_nodes_in_group("enemies").is_empty(), "all enemies can be defeated")
			var herb: Node3D
			for resource in gathering_nodes:
				if str(resource.resource_type) == "meadow_herb":
					herb = resource
					break
			if herb != null:
				player.global_position = herb.global_position
				_check(game.try_interact(player), "player can start gathering with E")
				game.call("_complete_gathering", player, herb)
				_check(bool(herb.is_depleted), "gathered resource becomes depleted")
				_check(int(game_state.inventory.get("srebrnik_lakowy", 0)) > 0, "gathering adds deterministic loot")
				_check(profession_system.get_xp("herbalism") > 0, "gathering advances profession XP")
			var workbench: Node3D
			for station in crafting_stations:
				if str(station.station_type) == "campfire_workbench":
					workbench = station
					break
			if workbench != null and crafting_menu != null:
				game_state.inventory["galaz"] = 5
				var swords_before := int(game_state.inventory.get("drewniany_miecz", 0))
				player.global_position = workbench.global_position
				_check(game.try_interact(player), "player can open a crafting station with E")
				_check(crafting_menu.is_open(), "crafting menu becomes visible")
				_check("miecz_z_galezi" in crafting_menu.get_visible_recipe_ids(), "workbench exposes its starter recipe")
				_check(crafting_menu.select_recipe("miecz_z_galezi") and crafting_menu.request_selected_craft(), "available recipe can be crafted from the menu")
				_check(int(game_state.inventory.get("galaz", 0)) == 0 and int(game_state.inventory.get("drewniany_miecz", 0)) == swords_before + 1, "crafting consumes ingredients and adds output")
				_check(profession_system.get_xp("blacksmithing") > 0, "crafting advances profession XP")
				crafting_menu.close_menu()
				_check(not paused, "closing crafting menu resumes gameplay")
	game.call("_sync_runtime_state", false)
	_check(game_state != null and game_state.profession_state.has("professions"), "profession state is prepared for save")
	_check(game_state != null and game_state.world_state.get("gathering_nodes", {}).size() == 4, "gathering node state is prepared for save")
	_check(game_state != null and game_state.save_game(Vector3(1, 2, 3)), "save file writes")
	_check(game_state != null and game_state.load_game(), "save file loads")
	_check(game_state != null and game_state.player_position.is_equal_approx(Vector3(1, 2, 3)), "saved position restores")
	_finish()

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)

func _finish() -> void:
	if failures.is_empty():
		print("CUBEFORGE_SMOKE_OK")
		quit(0)
	else:
		print("CUBEFORGE_SMOKE_FAILED: ", failures)
		quit(1)
