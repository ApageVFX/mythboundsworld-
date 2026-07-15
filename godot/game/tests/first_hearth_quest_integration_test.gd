extends SceneTree

const GatheringNode = preload("res://scripts/gathering/gathering_resource_node.gd")

var failures := PackedStringArray()
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var state := root.get_node_or_null("GameState")
	var database := root.get_node_or_null("KostkaDB")
	state.save_path = "user://first_hearth_quest_integration_test.json"
	state.reset_progress()
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	await physics_frame
	var player: CharacterBody3D = game.player
	var journal: Node = game.quest_manager

	player.global_position = game.scout_npc.global_position
	_check(game.try_interact(player), "Mira accepts interaction at the trailhead")
	_check(str(journal.get_current_quest().get("id", "")) == "hearth_vessel_for_road" and journal.is_quest_active("hearth_vessel_for_road"), "First Hearth quest starts through the real NPC interaction")
	_check(state.gold == 6 and not state.inventory.has("pusta_fiolka"), "new character starts with enough gold but no quest flask")

	var encoded: Array = game.settlement_instance_data.get("world_position", [])
	var village_position := Vector3(float(encoded[0]), float(encoded[1]), float(encoded[2]))
	player.global_position = village_position + Vector3(0, 0.4, 8.0)
	game.chunk_world.update_streaming(player.global_position, true)
	game.chunk_world.process_pending(13)
	await process_frame
	await physics_frame
	var merchant := _provider_for_role("general_merchant")
	var alchemist := _provider_for_role("recipe_merchant")
	_check(is_instance_valid(merchant) and is_instance_valid(alchemist), "First Hearth service NPCs stream into the world")

	player.global_position = merchant.global_position
	_check(game.try_interact(player) and game.village_service_menu.is_open(), "active purchase quest still allows Sela's shop to open")
	_check(game.village_service_menu.select_offer("buy_pusta_fiolka") and game.village_service_menu.request_selected_action(), "Empty Flask is bought through the real service contract")
	_check(int(state.inventory.get("pusta_fiolka", 0)) == 1 and state.gold == 5, "purchase commits inventory and price atomically")
	_check(str(journal.get_quest("hearth_vessel_for_road").get("status", "")) == "ready_to_turn_in", "purchase event reaches the journal hook")
	game.village_service_menu.close_menu()
	_check(game.try_interact(player), "Sela receives the completed vessel quest")
	_check(state.gold == 8 and bool(journal.get_quest("hearth_vessel_for_road").get("reward_claimed", false)), "turn-in pays the first reward once")
	_check(game.try_interact(player) and journal.is_quest_active("hearth_water_for_trail"), "Sela offers the next linked quest on a new interaction")

	var well := _spawn_resource(game, database.get_entry("world_resources", "first_hearth_well"), "quest_test_well", player.global_position)
	_check(game.call("_begin_gathering", player, well), "First Hearth well starts the normal timed gathering contract")
	game.call("_complete_gathering", player, well)
	_check(not state.inventory.has("pusta_fiolka") and int(state.inventory.get("fiolka_wody", 0)) == 1, "well consumes the empty flask and produces water")
	_check(str(journal.get_quest("hearth_water_for_trail").get("status", "")) == "ready_to_turn_in", "resource ID completes the water quest")

	player.global_position = alchemist.global_position
	_check(game.try_interact(player) and state.gold == 12, "Nim receives the water and pays its reward")
	_check(game.try_interact(player) and journal.is_quest_active("hearth_meadow_remedy"), "Nim offers the regional herb lesson")
	var herb := _spawn_resource(game, database.get_entry("world_resources", "meadow_silverleaf"), "quest_test_silverleaf", player.global_position)
	_check(game.call("_begin_gathering", player, herb), "Meadow Silverleaf uses the profession-aware gathering flow")
	game.call("_complete_gathering", player, herb)
	_check(int(state.inventory.get("srebrnik_lakowy", 0)) >= 1 and str(journal.get_quest("hearth_meadow_remedy").get("status", "")) == "ready_to_turn_in", "regional herb yield and quest progress commit together")
	_check(game.try_interact(player) and state.gold == 18, "Nim receives Meadow Remedy")
	_check(game.try_interact(player) and journal.is_quest_active("hearth_camp_before_night"), "Nim unlocks the camp lesson")

	player.global_position = merchant.global_position
	_check(game.try_interact(player) and game.village_service_menu.is_open(), "Sela remains usable while another NPC owns the quest")
	_check(game.village_service_menu.select_offer("buy_travel_bedroll") and game.village_service_menu.request_selected_action(), "Travel Bedroll can be bought with the chapter's earned gold")
	_check(state.gold == 0 and int(state.inventory.get("travel_bedroll", 0)) == 1, "starter economy exactly funds the required bedroll")
	game.village_service_menu.close_menu()

	player.global_position = Vector3(-10.0, float(game.chunk_world.get_terrain_height_at_world(Vector3(-10.0, 0.0, 8.0))) + 0.25, 8.0)
	var surface := {
		"valid": true,
		"position": player.global_position + Vector3(3.0, -0.25, 0.0),
		"normal": Vector3.UP,
		"terrain_tag": "ground",
		"is_clear": true,
	}
	_check(bool(game.camp_placement_system.begin_preview("bedroll").get("success", false)), "Travel Bedroll preview begins")
	_check(bool(game.camp_placement_system.update_preview(surface, player.global_position, state.inventory).get("success", false)), "bedroll preview validates flat ground")
	game.call("_confirm_camp_preview")
	_check(game.camp_placement_system.has_active_object("bedroll") and not state.inventory.has("travel_bedroll"), "confirmed placement consumes and creates the bedroll")
	_check(str(journal.get_quest("hearth_camp_before_night").get("status", "")) == "ready_to_turn_in", "placement hook completes camp preparation")

	player.global_position = game.scout_npc.global_position
	_check(game.try_interact(player) and state.gold == 8, "Mira receives the camp report")
	_check(game.try_interact(player) and journal.is_quest_active("hearth_hold_the_night"), "Mira offers the final night watch")
	game.call("_on_patrol_encounter_resolved", "quest_test_patrol", "retreated", 1)
	_check(str(journal.get_quest("hearth_hold_the_night").get("status", "")) == "ready_to_turn_in", "defeating or driving off a coordinated patrol completes the watch")
	_check(game.try_interact(player) and state.gold == 28, "final turn-in completes the five-step chapter and pays its reward")
	_check(str(journal.get_current_quest().get("id", "")) == "mira_zielona_plaga", "the longer Scout's Trail opens after First Hearth preparation")

	well.queue_free()
	herb.queue_free()
	_finish()


func _spawn_resource(game: Node3D, definition: Dictionary, stable_id: String, position: Vector3) -> Node3D:
	var normalized := definition.duplicate(true)
	if normalized.get("yields", null) is String:
		var parts := str(normalized.yields).split(",", false)
		normalized["yields"] = [{
			"item_id": str(parts[0]).strip_edges(),
			"min_count": int(str(parts[1]).strip_edges()) if parts.size() > 1 else 1,
			"max_count": int(str(parts[2]).strip_edges()) if parts.size() > 2 else 1,
			"chance": float(str(parts[3]).strip_edges()) if parts.size() > 3 else 1.0,
		}]
	var resource: Node3D = GatheringNode.create_from_definition(normalized, stable_id)
	resource.add_to_group("gathering_resources")
	game.add_child(resource)
	resource.global_position = position
	return resource


func _provider_for_role(role_id: String) -> Area3D:
	for value in get_nodes_in_group("service_npc"):
		if str(value.get("role_id")) == role_id:
			return value as Area3D
	return null


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("FIRST_HEARTH_QUEST_INTEGRATION_OK checks=%d" % checks)
		quit(0)
	else:
		print("FIRST_HEARTH_QUEST_INTEGRATION_FAILED checks=%d failures=%d" % [checks, failures.size()])
		quit(1)
