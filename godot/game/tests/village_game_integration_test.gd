extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var state := root.get_node_or_null("GameState")
	var player: CharacterBody3D = game.player
	_check(game.world_poi_system != null, "game configures the streamed settlement POI")
	_check(not game.world_poi_system.is_loaded(), "First Hearth stays unloaded at the trailhead")
	var encoded: Array = game.settlement_instance_data.get("world_position", [])
	var village_position := Vector3(float(encoded[0]), float(encoded[1]), float(encoded[2]))
	player.global_position = village_position + Vector3(0, 0.4, 8.0)
	game.chunk_world.update_streaming(player.global_position, true)
	game.chunk_world.process_pending(9)
	await process_frame
	await physics_frame
	await physics_frame
	_check(game.world_poi_system.is_loaded() and is_instance_valid(game.village_root), "entering a covered chunk loads First Hearth once")
	_check(get_nodes_in_group("service_npc").size() == 5, "First Hearth spawns five lightweight service villagers, including the quest giver")
	_check(game.village_root.get_meta("draw_group_count", 0) <= 5, "village architecture stays within five MultiMesh draw groups")
	_check(get_nodes_in_group("crafting_stations").any(func(node: Node) -> bool: return str(node.get("stable_id")) == "hearthglow_anvil"), "village includes a linked physical anvil")
	_check(state.has_discovered_location(str(game.settlement_definition.get("id", "first_hearth"))), "walking into the village records discovery")

	var recipe_merchant := _provider_for_role("recipe_merchant")
	state.gold = 20
	player.global_position = recipe_merchant.global_position
	_check(game.try_interact(player) and game.village_service_menu.is_open(), "recipe merchant opens the English service menu")
	_check(game.village_service_menu.select_offer("learn_eliksir_pospiechu_plan"), "merchant exposes the vendor-only Hourstride formula")
	_check(game.village_service_menu.request_selected_action(), "recipe plan purchase request executes")
	_check(game.profession_system.knows_recipe("alchemy", "eliksir_pospiechu_plan") and state.gold == 5, "recipe purchase spends 15 gold and permanently teaches the plan")
	_check(not game.village_service_menu.request_selected_action() and state.gold == 5, "known plan cannot be charged twice")
	game.village_service_menu.close_menu()

	var trainer := _provider_for_role("trainer")
	state.gold = 30
	player.global_position = trainer.global_position
	_check(game.try_interact(player), "trainer opens specialization retraining")
	_check(game.village_service_menu.select_offer("retrain_warrior_guardian") and game.village_service_menu.request_selected_action(), "trainer accepts a valid same-class specialization")
	_check(state.specialization == "warrior_guardian" and state.gold == 5, "retraining changes only the specialization and charges the configured 25 gold")
	game.village_service_menu.close_menu()

	var merchant := _provider_for_role("general_merchant")
	state.gold = 5
	var water_before := int(state.inventory.get("fiolka_wody", 0))
	player.global_position = merchant.global_position
	_check(game.try_interact(player), "general merchant opens road supplies")
	_check(game.village_service_menu.select_offer("buy_fiolka_wody") and game.village_service_menu.request_selected_action(), "general merchant sells a water flask")
	_check(int(state.inventory.get("fiolka_wody", 0)) == water_before + 1 and state.gold == 4, "item purchase is atomic")
	game.village_service_menu.close_menu()

	var blacksmith := _provider_for_role("blacksmith")
	player.global_position = blacksmith.global_position
	_check(game.try_interact(player), "blacksmith service wins over the nearby anvil at the NPC position")
	_check(game.village_service_menu.select_offer("use_forge") and game.village_service_menu.request_selected_action(), "blacksmith links to the nearby physical forge")
	_check(game.crafting_menu.is_open() and str(game.crafting_menu.get_station().get("stable_id", "")) == "hearthglow_anvil", "forge link opens existing Blacksmithing crafting instead of duplicating it")
	game.crafting_menu.close_menu()

	player.global_position = Vector3.ZERO
	game.chunk_world.update_streaming(player.global_position, true)
	game.chunk_world.process_pending(9)
	await process_frame
	await process_frame
	_check(not game.world_poi_system.is_loaded() and get_nodes_in_group("service_npc").is_empty(), "leaving every covered chunk unloads the village and its NPCs")
	_finish()


func _provider_for_role(role_id: String) -> Area3D:
	for value in get_nodes_in_group("service_npc"):
		if str(value.get("role_id")) == role_id:
			return value as Area3D
	return null


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_VILLAGE_GAME_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_VILLAGE_GAME_FAILED: ", failures)
		quit(1)
