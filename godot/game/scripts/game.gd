extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const SlimeScript = preload("res://scripts/slime.gd")
const StoneBeetleScript = preload("res://scripts/stone_beetle.gd")
const LootScript = preload("res://scripts/loot_pickup.gd")
const HudScript = preload("res://scripts/hud.gd")
const ChunkWorld = preload("res://scripts/world/chunk_world.gd")
const ScoutBuilder = preload("res://scripts/npcs/purrian_scout_builder.gd")
const QuestJournalScript = preload("res://scripts/quests/quest_journal.gd")
const VoxelMaterials = preload("res://scripts/materials/voxel_material_library.gd")
const ProfessionRuntime = preload("res://scripts/professions/profession_system.gd")
const ProfessionCatalogData = preload("res://scripts/professions/profession_catalog.gd")
const GatheringResource = preload("res://scripts/gathering/gathering_resource_node.gd")
const StreamedLooseResourcesScript = preload("res://scripts/gathering/streamed_loose_resources.gd")
const StreamedWorldResourcesScript = preload("res://scripts/gathering/streamed_world_resources.gd")
const DangerRegionSystemScript = preload("res://scripts/world/danger_region_system.gd")
const CraftingStation = preload("res://scripts/crafting/crafting_station.gd")
const CraftingMenuScript = preload("res://scripts/crafting/crafting_menu.gd")
const ClassSelectionMenuScript = preload("res://scripts/class_selection_menu.gd")
const EquipmentMenuScript = preload("res://scripts/equipment_menu.gd")
const AdventureMenuScript = preload("res://scripts/adventure_menu.gd")
const SettlementCatalog = preload("res://scripts/world/settlement_catalog.gd")
const WorldPoiSystem = preload("res://scripts/world/world_poi_system.gd")
const WorldClockScript = preload("res://scripts/world/world_clock.gd")
const AtmosphereScript = preload("res://scripts/world/atmosphere_system.gd")
const PlaygroundPanelScript = preload("res://scripts/debug/playground_panel.gd")
const PurrianVillageBuilder = preload("res://scripts/world/purrian_village_builder.gd")
const NpcServiceProvider = preload("res://scripts/npcs/npc_service_provider.gd")
const VillageServiceSystemScript = preload("res://scripts/npcs/village_service_system.gd")
const VillageServiceMenuScript = preload("res://scripts/npcs/village_service_menu.gd")
const CampPlacementSystemScript = preload("res://scripts/camping/camp_placement_system.gd")
const CampMenuScript = preload("res://scripts/camping/camp_menu.gd")
const RestEncounterSystemScript = preload("res://scripts/camping/rest_encounter_system.gd")
const PatrolEnemyScript = preload("res://scripts/encounters/patrol_enemy.gd")
const PatrolTacticsScript = preload("res://scripts/encounters/patrol_tactics_controller.gd")
const ZapomnianyGajBuilder = preload("res://scripts/world/zapomniany_gaj_builder.gd")
const AncientGuardianScript = preload("res://scripts/ancient_guardian.gd")
const Text = preload("res://scripts/localization/game_text.gd")
const CoopSessionScript = preload("res://scripts/network/coop_session.gd")
const CoopLobbyScript = preload("res://scripts/network/coop_lobby.gd")

const WORLD_SEED := 70421
const SHRINE_ID := "stare_sanktuarium"
const DUNGEON_ID := "zapomniany_gaj"
const DUNGEON_BOSS_ID := "pradawny_straznik"
const DUNGEON_ORIGIN := Vector3(38.0, 0.0, -14.0)
const DUNGEON_DECORATION_EXCLUSION := Rect2(Vector2(29.0, -29.0), Vector2(18.0, 32.0))
const DUNGEON_GOLD_REWARD := 40
const FIRST_SETTLEMENT_ID := "first_hearth"

var player: CharacterBody3D
var hud: CanvasLayer
var quest_manager: Node
var chunk_world: Node3D
var scout_npc: Area3D
var profession_system: Node
var gathering_resources: Array[Node3D] = []
var streamed_loose_resources: Node3D
var streamed_world_resources: Node3D
var danger_region_system: RefCounted
var _current_danger_region_id := ""
var _danger_chunk_coord := Vector2i(2147483647, 2147483647)
var crafting_stations: Array[Node3D] = []
var crafting_menu: CanvasLayer
var class_menu: CanvasLayer
var equipment_menu: CanvasLayer
var adventure_menu: CanvasLayer
var village_service_system: Node
var village_service_menu: CanvasLayer
var camp_placement_system: Node3D
var camp_menu: CanvasLayer
var rest_encounter_system: Node
var world_poi_system: Node3D
var world_clock: Node
var world_environment: WorldEnvironment
var sun_light: DirectionalLight3D
var _atmosphere_snapshot: Dictionary = {}
var _atmosphere_dungeon_blend := 0.0
var playground_panel: CanvasLayer
var _is_playground_build := false
var _is_test_build := false
var _playground_invincible := false
var _playground_fog_override := -1
var village_root: Node3D
var settlement_definition: Dictionary = {}
var settlement_instance_data: Dictionary = {}
var dungeon_root: Node3D
var dungeon_boss: CharacterBody3D
var _active_harvest: Node3D
var _active_service_contract: Dictionary = {}
var _resting := false
var _rest_camp_type := ""
var _rest_elapsed_seconds := 0.0
var _rest_next_check_total_minute := 0.0
var spawn_point := Vector3(0, 0.25, 5)
var _slime_spawns := [Vector3(-6, 0.25, -3), Vector3(5, 0.25, -5), Vector3(7, 0.25, 4)]
var _beetle_spawns := [Vector3(11, 0.25, -6), Vector3(21, 0.25, 4)]
var coop_session: Node
var coop_lobby: CanvasLayer


func _ready() -> void:
	_configure_build_mode()
	_build_environment()
	GameState.initialize(KostkaDB)
	_setup_world_clock()
	_setup_rest_encounters()
	_prepare_first_settlement()
	_setup_professions()
	_setup_village_services()
	_setup_quest_chain()
	_spawn_player()
	_setup_chunk_world()
	_setup_danger_regions()
	_setup_streamed_loose_resources()
	_setup_streamed_world_resources()
	_spawn_gathering_resources()
	_spawn_crafting_stations()
	_build_landmarks()
	_build_first_dungeon()
	_spawn_scout()
	for position in _slime_spawns:
		_spawn_slime(position)
	for position in _beetle_spawns:
		_spawn_stone_beetle(position)
	_build_hud()
	_setup_crafting_menu()
	_setup_class_menu()
	_setup_equipment_menu()
	_setup_adventure_menu()
	_setup_camping()
	_setup_build_tools()
	_setup_coop()
	GameState.message_requested.emit("Welcome to the open Purrian Trail")


func _configure_build_mode() -> void:
	var args := OS.get_cmdline_user_args()
	var launch_mode := str(get_tree().root.get_meta("mythbounds_launch_mode", ""))
	_is_playground_build = "--playground" in args or launch_mode == "playground"
	_is_test_build = _is_playground_build or "--test-build" in args or launch_mode == "test"
	if _is_playground_build:
		GameState.save_path = "user://mythbounds_playground_save.json"
	elif _is_test_build:
		GameState.save_path = "user://mythbounds_test_build_save.json"


func _setup_build_tools() -> void:
	if _is_test_build:
		_build_test_badge("MYTHBOUNDS PLAYGROUND 0.35" if _is_playground_build else "MYTHBOUNDS TEST BUILD 0.35")
	if not _is_playground_build:
		return
	playground_panel = PlaygroundPanelScript.new()
	playground_panel.name = "PlaygroundTools"
	add_child(playground_panel)
	playground_panel.bind(self, true)


func _setup_coop() -> void:
	coop_session = CoopSessionScript.new()
	coop_session.name = "CoopSession"
	add_child(coop_session)
	coop_session.configure(player)
	coop_lobby = CoopLobbyScript.new()
	coop_lobby.name = "CoopLobby"
	add_child(coop_lobby)
	coop_lobby.bind(coop_session, player)
	if str(get_tree().root.get_meta("mythbounds_launch_mode", "")) == "coop_menu":
		coop_lobby.open()


func is_remote_client_world_locked() -> bool:
	return is_instance_valid(coop_session) and coop_session.is_client_world_locked()


func _build_test_badge(text: String) -> void:
	var layer_node := CanvasLayer.new()
	layer_node.name = "TestingBuildBadge"
	layer_node.layer = 110
	add_child(layer_node)
	var badge := Label.new()
	badge.text = text
	badge.position = Vector2(18, 688)
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", Color("#baf3ae"))
	badge.add_theme_color_override("font_shadow_color", Color.BLACK)
	badge.add_theme_constant_override("shadow_offset_x", 2)
	badge.add_theme_constant_override("shadow_offset_y", 2)
	layer_node.add_child(badge)


func playground_action(action_id: String) -> String:
	if not is_instance_valid(player):
		return "Player is not ready."
	match action_id:
		"teleport_trailhead":
			return _playground_teleport(spawn_point, "Trailhead")
		"teleport_village":
			return _playground_teleport(_playground_village_position(), "First Hearth")
		"teleport_dungeon":
			var entrance := DUNGEON_ORIGIN + Vector3(0.0, 0.0, 14.0)
			if is_instance_valid(dungeon_root):
				var marker := dungeon_root.get_node_or_null("EntranceMarker") as Marker3D
				if is_instance_valid(marker):
					entrance = marker.global_position + Vector3(0.0, 0.0, 2.5)
			return _playground_teleport(entrance, "Forgotten Grove")
		"teleport_camp":
			return _playground_teleport(Vector3(-14.0, 0.0, -14.0), "Camp test spot")
		"time_dawn":
			return _playground_time(360.0, "Dawn 06:00")
		"time_day":
			return _playground_time(720.0, "Day 12:00")
		"time_dusk":
			return _playground_time(1140.0, "Dusk 19:00")
		"time_night":
			return _playground_time(1380.0, "Night 23:00")
		"toggle_fog":
			if not is_instance_valid(world_environment) or world_environment.environment == null:
				return "Environment is not ready."
			var enabled := not world_environment.environment.fog_enabled
			world_environment.environment.fog_enabled = enabled
			_playground_fog_override = 1 if enabled else 0
			return "Distance fog: %s" % ("ON" if enabled else "OFF")
		"class_warrior":
			return _playground_set_class("warrior", "warrior_blademaster")
		"class_shaman":
			return _playground_set_class("shaman", "shaman_spirit_caller")
		"full_heal":
			player.respawn(player.global_position)
			return "Health and stamina restored."
		"starter_kit":
			_playground_add_starter_kit()
			return "Starter test kit added (+250 gold)."
		"spawn_slime":
			var slime := _spawn_slime(_playground_spawn_position(Vector3(-2.0, 0.0, -5.0)), false)
			slime.set_meta("playground_spawn", true)
			return "Forest Slime spawned."
		"spawn_beetle":
			var beetle := _spawn_stone_beetle(_playground_spawn_position(Vector3(2.0, 0.0, -5.0)), false)
			beetle.set_meta("playground_spawn", true)
			return "Stone Beetle spawned."
		"spawn_patrol":
			return _playground_spawn_patrol()
		"clear_test_enemies":
			return "Removed %d playground enemies." % _playground_clear_test_enemies()
		"toggle_invincibility":
			_playground_invincible = not _playground_invincible
			player.set_meta("playground_invincible", _playground_invincible)
			return "Invincibility: %s" % ("ON" if _playground_invincible else "OFF")
		"capture_screenshot":
			return _playground_capture_screenshot()
		"save_playground":
			_sync_runtime_state(false)
			GameState.save_game(player.global_position)
			return "Playground save written."
	return "Unknown playground action: %s" % action_id


func _playground_teleport(target: Vector3, label: String) -> String:
	if _resting:
		_end_rest("", false)
	var grounded := _grounded_position(target)
	grounded.y += 0.45
	player.respawn(grounded)
	GameState.player_position = grounded
	if is_instance_valid(chunk_world) and chunk_world.has_method("process_pending"):
		chunk_world.process_pending(12)
	return "Teleported to %s." % label


func _playground_village_position() -> Vector3:
	var encoded: Array = settlement_instance_data.get("world_position", settlement_instance_data.get("position", [8.0, 0.0, 8.0]))
	if encoded.size() < 3:
		return Vector3(8.0, 0.0, 8.0)
	return Vector3(float(encoded[0]), float(encoded[1]), float(encoded[2]))


func _playground_time(minute: float, label: String) -> String:
	if not is_instance_valid(world_clock):
		return "World clock is not ready."
	world_clock.import_data({"version": 1, "day": world_clock.day, "minute_of_day": minute})
	return "World time: %s." % label


func _playground_set_class(class_id: String, specialization_id: String) -> String:
	if not GameState.set_player_class(class_id, specialization_id):
		return "Could not set class."
	if player.has_method("reconfigure_class"):
		player.reconfigure_class()
	return "Class set to %s." % class_id.capitalize()


func _playground_add_starter_kit() -> void:
	var kit := {
		"campfire_kit": 3,
		"travel_bedroll": 2,
		"trail_tent": 2,
		"firewood": 30,
		"loose_stone": 30,
		"material_lniany": 30,
		"ruda_zlota": 15,
		"mikstura_leczenia": 10,
		"bandaz_lniany": 10,
		"fiolka_wody": 10,
	}
	for item_id in kit:
		GameState.inventory[item_id] = int(GameState.inventory.get(item_id, 0)) + int(kit[item_id])
	GameState.gold += 250
	GameState.state_changed.emit()
	GameState.autosave()


func _playground_spawn_position(offset: Vector3) -> Vector3:
	var basis_offset := player.global_transform.basis * offset
	var result := _grounded_position(player.global_position + Vector3(basis_offset.x, 0.0, basis_offset.z))
	result.y += 0.25
	return result


func _playground_spawn_patrol() -> String:
	var existing: Dictionary = {}
	for value in get_tree().get_nodes_in_group("class_patrol_enemy"):
		existing[value.get_instance_id()] = true
	var definition := _rest_encounter_definition("patrol", "purrian_meadow")
	if definition.is_empty():
		return "No class patrol definition is available."
	_spawn_rest_encounter({"outcome": "patrol", "encounter_seed": Time.get_ticks_msec()}, definition)
	var added := 0
	for value in get_tree().get_nodes_in_group("class_patrol_enemy"):
		if not existing.has(value.get_instance_id()):
			value.set_meta("playground_spawn", true)
			added += 1
	return "Spawned a %d-member class patrol." % added


func _playground_clear_test_enemies() -> int:
	var removed := 0
	for value in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(value) and bool(value.get_meta("playground_spawn", false)):
			value.queue_free()
			removed += 1
	return removed


func _playground_capture_screenshot() -> String:
	var timestamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "user://mythbounds_playground_%s.png" % timestamp
	var error := get_viewport().get_texture().get_image().save_png(path)
	if error != OK:
		return "Screenshot failed (error %d)." % error
	return "Screenshot saved: %s" % ProjectSettings.globalize_path(path)


func _process(_delta: float) -> void:
	_update_atmosphere_region(_delta)
	_update_danger_region_notice()
	if is_camp_preview_active():
		_update_camp_preview()
	if _resting:
		_update_resting(_delta)
	# Class and specialization changes are gameplay services now. The direct
	# class menu API remains available to automated tests and future debug tools.
	if Input.is_action_just_pressed("equip_accessory"):
		GameState.cycle_equipment_slot("amulet")
	if Input.is_action_just_pressed("quick_save") and is_instance_valid(player) and not is_remote_client_world_locked():
		_sync_runtime_state(false)
		GameState.save_game(player.global_position)
	if Input.is_action_just_pressed("quick_load") and not is_remote_client_world_locked():
		if _resting:
			_end_rest("", false)
		if GameState.load_game() and is_instance_valid(player):
			if player.has_method("reconfigure_class"):
				player.reconfigure_class()
			_refresh_enemy_scaling()
			player.global_position = GameState.player_position
			player.respawn(GameState.player_position)
			quest_manager.import_state(GameState.quest_state)
			_reconcile_current_quest_from_state()
			profession_system.import_state(GameState.profession_state)
			_import_gathering_state()
			if is_instance_valid(streamed_loose_resources):
				streamed_loose_resources.import_state(GameState.world_state.get("loose_resources", {}))
			if is_instance_valid(streamed_world_resources):
				streamed_world_resources.import_state(GameState.world_state.get("regional_resources", {}))
			if is_instance_valid(world_clock):
				world_clock.import_data(GameState.world_state.get("world_time", {}))
			if is_instance_valid(camp_placement_system):
				camp_placement_system.import_state(GameState.world_state.get("placed_camps", {}))
			if is_instance_valid(rest_encounter_system):
				rest_encounter_system.import_state(GameState.world_state.get("rest_encounters", {}))
			_sync_profession_state(false)
			if is_instance_valid(crafting_menu):
				crafting_menu.bind(profession_system, GameState.inventory)
			_update_quest_marker()
			if is_instance_valid(chunk_world):
				chunk_world.update_streaming(player.global_position, true)
			_reconcile_dungeon_from_state(true)
	if is_instance_valid(player) and player.global_position.y < -6.0:
		player.respawn(spawn_point)


func _refresh_enemy_scaling() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.has_method("refresh_scaled_stats"):
			enemy.call("refresh_scaled_stats", _danger_level_for(enemy.global_position, str(enemy.get_meta("creature_id", ""))))


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if _resting and (event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel")):
		_end_rest("Rest ended")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("professions_menu"):
		if _open_adventure_menu("professions"):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		if _open_equipment_menu():
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("camp_menu"):
		if _open_camp_menu():
			get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not is_camp_preview_active() or not event.is_pressed():
		return
	if event.is_action_pressed("attack") or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		_confirm_camp_preview()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		camp_menu.cancel_preview()
		get_viewport().set_input_as_handled()


func is_camp_preview_active() -> bool:
	return is_instance_valid(camp_placement_system) and camp_placement_system.is_preview_active()


func _update_camp_preview() -> void:
	if not is_instance_valid(player):
		return
	var check: Dictionary = camp_placement_system.update_preview(
		_camp_surface_snapshot(),
		player.global_position,
		GameState.inventory,
		player.rotation.y
	)
	camp_menu.set_preview_feedback(check)


func _camp_surface_snapshot() -> Dictionary:
	var direction := Vector3(sin(player.rotation.y), 0.0, cos(player.rotation.y)).normalized()
	if player.has_method("get_aim_ground_direction"):
		direction = player.call("get_aim_ground_direction")
	var target := player.global_position + direction * 3.6
	target.y = float(chunk_world.get_terrain_height_at_world(target))
	var step := 0.45
	var left := float(chunk_world.get_terrain_height_at_world(target + Vector3(-step, 0, 0)))
	var right := float(chunk_world.get_terrain_height_at_world(target + Vector3(step, 0, 0)))
	var back := float(chunk_world.get_terrain_height_at_world(target + Vector3(0, 0, -step)))
	var front := float(chunk_world.get_terrain_height_at_world(target + Vector3(0, 0, step)))
	var normal := Vector3(left - right, step * 2.0, back - front).normalized()
	var clear := not _camp_target_blocked(target)
	return {"valid": true, "position": target, "normal": normal, "terrain_tag": "ground", "is_clear": clear}


func _camp_target_blocked(target: Vector3) -> bool:
	var point := Vector2(target.x, target.z)
	if DUNGEON_DECORATION_EXCLUSION.has_point(point):
		return true
	if not settlement_instance_data.is_empty() and SettlementCatalog.footprint(settlement_instance_data).has_point(point):
		return true
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.global_position.distance_to(target) < 7.0:
			return true
	if is_instance_valid(camp_placement_system):
		for camp_type in camp_placement_system.get_active_types():
			if camp_placement_system.get_active_object(camp_type).global_position.distance_to(target) < 2.4:
				return true
	return false


func try_interact(actor: Node3D) -> bool:
	if not is_instance_valid(actor):
		return false
	if is_remote_client_world_locked():
		GameState.message_requested.emit("Co-op Alpha: the host owns world interactions for now.")
		return true
	if is_camp_preview_active():
		_confirm_camp_preview()
		return true
	var camp_object := _nearest_camp_object(actor.global_position)
	if is_instance_valid(camp_object):
		return _interact_camp_object(camp_object)
	var resource := _nearest_gathering_resource(actor.global_position)
	var station := _nearest_crafting_station(actor.global_position)
	var service_npc := _nearest_service_npc(actor.global_position)
	if is_instance_valid(service_npc):
		var npc_distance := actor.global_position.distance_to(service_npc.global_position)
		var station_distance := actor.global_position.distance_to(station.global_position) if is_instance_valid(station) else INF
		var resource_distance := actor.global_position.distance_to(resource.global_position) if is_instance_valid(resource) else INF
		if npc_distance <= station_distance and npc_distance <= resource_distance:
			return _open_village_service(actor, service_npc)
	if is_instance_valid(resource) and is_instance_valid(station):
		if actor.global_position.distance_to(station.global_position) <= actor.global_position.distance_to(resource.global_position):
			return _open_crafting_station(actor, station)
		return _begin_gathering(actor, resource)
	if is_instance_valid(station):
		return _open_crafting_station(actor, station)
	if is_instance_valid(resource):
		return _begin_gathering(actor, resource)
	if not is_instance_valid(scout_npc):
		return false
	var radius := float(scout_npc.get_meta("interaction_radius", 2.35)) + 0.35
	if actor.global_position.distance_to(scout_npc.global_position) > radius:
		return false
	return _interact_with_quest_npc("zwiadowczyni_mira")


func _nearest_camp_object(actor_position: Vector3) -> Node3D:
	if not is_instance_valid(camp_placement_system):
		return null
	var nearest: Node3D
	var nearest_distance := INF
	for camp_type in camp_placement_system.get_active_types():
		var object := camp_placement_system.get_active_object(camp_type) as Node3D
		if not is_instance_valid(object) or not bool(object.get("is_enabled")):
			continue
		var distance := actor_position.distance_to(object.global_position)
		if distance <= 2.8 and distance < nearest_distance:
			nearest = object
			nearest_distance = distance
	return nearest


func _interact_camp_object(object: Node3D) -> bool:
	var camp_type := str(object.get("camp_type"))
	if camp_type == "campfire":
		if get_tree().paused or _is_camp_menu_open() or _is_equipment_menu_open() or _is_adventure_menu_open():
			return false
		crafting_menu.bind(profession_system, GameState.inventory)
		crafting_menu.open_for_station({
			"stable_id": str(object.get("stable_id")),
			"display_name": "Campfire Workbench",
			"supported_professions": ["blacksmithing"],
			"recipe_station_ids": ["campfire", "workbench"],
		})
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		GameState.message_requested.emit("Opened: Campfire Workbench")
		return true
	if camp_type in ["bedroll", "tent"]:
		return _begin_rest(camp_type)
	return false


func _begin_rest(camp_type: String) -> bool:
	if _resting or not is_instance_valid(world_clock):
		return false
	var minute := float(world_clock.minute_of_day)
	if minute >= 6.0 * 60.0 and minute < 18.0 * 60.0:
		GameState.message_requested.emit("Rest is available after dusk")
		return true
	_resting = true
	_rest_camp_type = camp_type
	_rest_elapsed_seconds = 0.0
	var total_minute := _absolute_world_minute()
	_rest_next_check_total_minute = floor(total_minute / 90.0 + 1.0) * 90.0
	world_clock.set_resting(true, 5.0)
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	GameState.message_requested.emit("Resting in %s — time passes ×5. Press E or Esc to wake." % ("the tent" if camp_type == "tent" else "the bedroll"))
	return true


func _update_resting(delta: float) -> void:
	if not _resting or not is_instance_valid(player) or not is_instance_valid(world_clock):
		return
	_rest_elapsed_seconds += maxf(0.0, delta)
	player.heal(delta * (3.0 if _rest_camp_type == "tent" else 1.5))
	var total_minute := _absolute_world_minute()
	while _resting and total_minute >= _rest_next_check_total_minute:
		var sleep_check_index := int(floor(_rest_next_check_total_minute / 90.0))
		_rest_next_check_total_minute += 90.0
		if _resolve_rest_encounter_check(sleep_check_index):
			return
	var minute := float(world_clock.minute_of_day)
	if minute >= 6.0 * 60.0 and minute < 8.0 * 60.0:
		_end_rest("You wake at dawn")


func _end_rest(message: String, sync_state: bool = true) -> void:
	if not _resting:
		return
	_resting = false
	_rest_camp_type = ""
	_rest_elapsed_seconds = 0.0
	_rest_next_check_total_minute = 0.0
	if is_instance_valid(world_clock):
		world_clock.set_resting(false)
	if is_instance_valid(player):
		player.set_physics_process(true)
	if not message.is_empty():
		GameState.message_requested.emit(message)
	if sync_state:
		_sync_runtime_state(true)


func _absolute_world_minute() -> float:
	if not is_instance_valid(world_clock):
		return 0.0
	return float(maxi(1, int(world_clock.day)) - 1) * 1440.0 + float(world_clock.minute_of_day)


func _resolve_rest_encounter_check(sleep_check_index: int) -> bool:
	if not is_instance_valid(rest_encounter_system):
		return false
	var seed_value := int(GameState.world_state.get("seed", WORLD_SEED))
	var biome_id := _current_rest_biome_id()
	# The final First Hearth lesson is intentionally reliable: the first sleep
	# check after accepting it always creates the patrol the quest describes.
	if _has_active_quest("hearth_hold_the_night") and get_tree().get_nodes_in_group("patrol_tactics_controller").is_empty():
		var patrol_definition := _rest_encounter_definition("patrol", biome_id)
		var forced_result := {
			"success": true,
			"reason": "quest_encounter",
			"outcome": "patrol",
			"interrupted": true,
			"encounter_seed": absi(hash("first_hearth_watch:%d:%d" % [seed_value, sleep_check_index])),
		}
		if _handle_rest_encounter_result(forced_result, patrol_definition):
			return true
	if rest_encounter_system.has_resolved_check(seed_value, biome_id, 1.0, _rest_camp_type, sleep_check_index):
		return false
	var result: Dictionary = rest_encounter_system.resolve_sleep_check(seed_value, biome_id, 1.0, _rest_camp_type, sleep_check_index)
	GameState.world_state["rest_encounters"] = rest_encounter_system.export_state()
	if not bool(result.get("success", false)) or not bool(result.get("interrupted", false)):
		return false
	var definition := _rest_encounter_definition(str(result.get("outcome", "")), biome_id)
	return _handle_rest_encounter_result(result, definition)


func _handle_rest_encounter_result(result: Dictionary, definition: Dictionary) -> bool:
	if definition.is_empty() or not bool(result.get("interrupted", false)) or _rest_elapsed_seconds < float(definition.get("minimum_rest_seconds", 0.0)):
		return false
	_end_rest("You are awakened by danger!", false)
	_spawn_rest_encounter(result, definition)
	GameState.world_state["rest_encounters"] = rest_encounter_system.export_state()
	_sync_runtime_state(true)
	return true


func _current_rest_biome_id() -> String:
	# The current vertical slice is the Purrian Meadow. Keeping this as a stable
	# data ID makes the resolver ready for a future chunk-to-biome lookup.
	return "purrian_meadow"


func _rest_encounter_definition(outcome: String, biome_id: String) -> Dictionary:
	var expected_type := "class_patrol" if outcome == "patrol" else "biome_animal" if outcome == "animal" else ""
	if expected_type.is_empty():
		return {}
	for value in KostkaDB.get_all("rest_encounters"):
		if not value is Dictionary:
			continue
		var entry: Dictionary = value
		if str(entry.get("enabled", "yes")) == "no" or str(entry.get("outcome_type", "")) != expected_type:
			continue
		var biomes := _parse_csv_ids(str(entry.get("biomes", "")))
		if biome_id in biomes:
			return entry.duplicate(true)
	return {}


func _spawn_rest_encounter(result: Dictionary, definition: Dictionary) -> void:
	var outcome := str(result.get("outcome", ""))
	if outcome == "animal":
		_spawn_rest_animal_encounter(result, definition)
	elif outcome == "patrol":
		_spawn_rest_class_patrol(result, definition)


func _spawn_rest_animal_encounter(result: Dictionary, definition: Dictionary) -> void:
	var party_size := clampi(int(definition.get("party_size", 1)), 1, 4)
	var radius := maxf(5.0, float(definition.get("spawn_radius", 12.0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(result.get("encounter_seed", 1))
	var creature_id := _first_weighted_id(str(definition.get("creature_pool", "")), "kamienny_zuk")
	for index in range(party_size):
		var angle := rng.randf_range(0.0, TAU) + float(index) * TAU / float(party_size)
		var position := _grounded_position(player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius)
		position.y += 0.25
		if creature_id == "kamienny_zuk":
			_spawn_stone_beetle(position, false)
		else:
			_spawn_slime(position, false)
	GameState.message_requested.emit("Wild creatures disturbed your camp!")


func _spawn_rest_class_patrol(result: Dictionary, definition: Dictionary) -> void:
	var party_size := clampi(int(definition.get("party_size", 3)), 1, 3)
	var radius := maxf(7.0, float(definition.get("spawn_radius", 16.0)))
	var classes := _weighted_ids(str(definition.get("class_pool", "")))
	if classes.is_empty():
		classes = ["warrior", "hunter", "mage"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(result.get("encounter_seed", 1))
	var angle := rng.randf_range(0.0, TAU)
	var anchor := _grounded_position(player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius)
	var formation := [Vector3(0, 0, 0), Vector3(-1.4, 0, 1.0), Vector3(1.4, 0, 1.0)]
	var group_id := "rest_patrol_%d" % int(result.get("encounter_seed", 0))
	var loadouts := _parse_patrol_loadouts(str(definition.get("patrol_loadouts", "")))
	var controller: Node = PatrolTacticsScript.new()
	controller.name = "PatrolTactics_%s" % group_id
	controller.configure({
		"group_id": group_id,
		"tactic_profile": str(definition.get("tactic_profile", "coordinated_patrol")),
		"retreat_health_ratio": float(definition.get("retreat_health_ratio", 0.28)),
		"retreat_member_count": int(definition.get("retreat_member_count", 1)),
		"retreat_timeout_seconds": float(definition.get("retreat_timeout_seconds", 8.0)),
		"focus_range": float(definition.get("focus_range", 18.0)),
	})
	add_child(controller)
	controller.retreat_started.connect(_on_patrol_retreat_started)
	controller.encounter_resolved.connect(_on_patrol_encounter_resolved)
	for index in range(party_size):
		var class_id := str(classes[index % classes.size()])
		var loadout: Dictionary = loadouts.get(class_id, {})
		var member: CharacterBody3D = PatrolEnemyScript.new()
		member.configure({
			"stable_id": "%s_%d" % [group_id, index],
			"class_id": class_id,
			"role": "leader" if index == 0 else "ranged" if class_id == "hunter" else "caster",
			"tactical_role": str(loadout.get("role", "")),
			"ability_loadout": loadout.get("abilities", PackedStringArray()),
			"group_id": group_id,
			"member_index": index,
			"formation_offset": formation[index],
		})
		member.set_encounter_anchor(anchor)
		add_child(member)
		member.global_position = _grounded_position(anchor + formation[index]) + Vector3(0, 0.25, 0)
		member.set_meta("creature_id", "wandering_class_patrol")
		member.refresh_scaled_stats(_danger_level_for(member.global_position))
		member.defeated.connect(_on_rest_patrol_member_defeated)
		controller.register_member(member)
	controller.activate(player, anchor)
	GameState.message_requested.emit("A wandering class patrol found your camp!")


func _parse_csv_ids(raw: String) -> PackedStringArray:
	var result := PackedStringArray()
	for token in raw.replace("\n", ",").split(",", false):
		var value := token.strip_edges()
		if not value.is_empty() and value not in result:
			result.append(value)
	return result


func _weighted_ids(raw: String) -> PackedStringArray:
	var result := PackedStringArray()
	for line in raw.replace(";", "\n").split("\n", false):
		var parts := line.split(",", false)
		var id := str(parts[0]).strip_edges() if not parts.is_empty() else ""
		if not id.is_empty() and id not in result:
			result.append(id)
	return result


func _parse_patrol_loadouts(raw: String) -> Dictionary:
	var result := {}
	for line in raw.replace(";", "\n").split("\n", false):
		var parts := line.split(",", false, 2)
		if parts.size() < 3:
			continue
		var class_id := str(parts[0]).strip_edges().to_lower()
		var role := str(parts[1]).strip_edges().to_lower()
		var abilities := PackedStringArray()
		for token in str(parts[2]).replace(",", "|").split("|", false):
			var ability_id := str(token).strip_edges().to_lower()
			if not ability_id.is_empty() and ability_id not in abilities:
				abilities.append(ability_id)
		if not class_id.is_empty() and not role.is_empty() and not abilities.is_empty():
			result[class_id] = {"role": role, "abilities": abilities}
	return result


func _first_weighted_id(raw: String, fallback: String) -> String:
	var values := _weighted_ids(raw)
	return str(values[0]) if not values.is_empty() else fallback


func _nearest_service_npc(actor_position: Vector3) -> Area3D:
	var nearest: Area3D
	var nearest_distance := INF
	for value in get_tree().get_nodes_in_group("service_npc"):
		var npc := value as Area3D
		if not is_instance_valid(npc):
			continue
		var distance := actor_position.distance_to(npc.global_position)
		var radius := float(npc.get("interaction_radius"))
		if distance <= radius and distance < nearest_distance:
			nearest = npc
			nearest_distance = distance
	return nearest


func _open_village_service(actor: Node3D, provider: Area3D) -> bool:
	if get_tree().paused or not _ensure_village_service_menu():
		return false
	if _is_crafting_menu_open() or _is_class_menu_open() or _is_equipment_menu_open() or _is_adventure_menu_open() or _is_village_service_menu_open():
		return false
	var interaction: Dictionary = provider.request_interaction(actor.global_position)
	if not bool(interaction.get("ok", false)):
		return false
	var provider_summary: Dictionary = provider.get_summary()
	if _interact_with_quest_npc(str(provider_summary.get("stable_id", "")), true):
		return true
	_active_service_contract = _build_service_contract(provider)
	if _active_service_contract.is_empty() or not village_service_menu.open_for_provider(_active_service_contract):
		return false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return true


func _interact_with_quest_npc(npc_id: String, continue_service_on_progress: bool = false) -> bool:
	if not is_instance_valid(quest_manager) or npc_id.is_empty():
		return false
	var dialogue: Dictionary = quest_manager.get_interaction(npc_id)
	if dialogue.is_empty():
		return false
	if is_instance_valid(hud) and hud.has_method("show_dialogue"):
		hud.show_dialogue(dialogue)
	var action := str(dialogue.get("action", ""))
	var quest: Dictionary = dialogue.get("quest", {})
	var quest_id := str(quest.get("id", ""))
	match action:
		"offer":
			var accepted: Dictionary = quest_manager.accept_quest(quest_id)
			if not accepted.is_empty():
				GameState.message_requested.emit("Quest accepted: %s" % str(accepted.name))
		"turn_in":
			quest_manager.turn_in_quest(quest_id, GameState)
		"progress":
			GameState.message_requested.emit("%s: %d/%d" % [str(quest.get("name", "Quest")), int(quest.get("progress", 0)), int(quest.get("required", 0))])
			return not continue_service_on_progress
	return true


func _build_service_contract(provider: Area3D) -> Dictionary:
	var summary: Dictionary = provider.get_summary()
	var record: Dictionary = provider.get_meta("settlement_record", {})
	var role_id := str(summary.get("role_id", "general_merchant"))
	var service_ids: Array[String] = []
	var offers: Array[Dictionary] = []
	match role_id:
		"trainer":
			service_ids.append(VillageServiceSystemScript.SPECIALIZATION_RETRAINING)
			var class_specializations: Array = GameState.CLASS_SPECIALIZATIONS.get(GameState.player_class, [])
			for specialization_id_value in class_specializations:
				var specialization_id := str(specialization_id_value)
				offers.append({
					"id": "retrain_%s" % specialization_id,
					"service_id": VillageServiceSystemScript.SPECIALIZATION_RETRAINING,
					"name": "Retrain: %s" % _specialization_display_name(specialization_id),
					"class_id": GameState.player_class,
					"specialization_id": specialization_id,
					"price": maxi(0, int(record.get("respec_cost", 10))),
				})
		"recipe_merchant":
			service_ids.append(VillageServiceSystemScript.RECIPE_MERCHANT)
			for recipe_id in _csv_ids(record.get("offer_recipes", "")):
				var profession_id := _profession_for_recipe(recipe_id)
				if profession_id.is_empty():
					continue
				var recipe: Dictionary = (profession_system.get_definition(profession_id).get("recipes", {}) as Dictionary).get(recipe_id, {})
				offers.append({
					"id": "learn_%s" % recipe_id,
					"service_id": VillageServiceSystemScript.RECIPE_MERCHANT,
					"name": "Learn: %s" % str(recipe.get("name", recipe_id.replace("_", " ").capitalize())),
					"profession_id": profession_id,
					"recipe_id": recipe_id,
					"price": maxi(0, int(recipe.get("vendor_price", 10))),
				})
		"blacksmith":
			service_ids.append(VillageServiceSystemScript.BLACKSMITH_LINK)
		"general_merchant":
			service_ids.append(VillageServiceSystemScript.GENERAL_MERCHANT)
			var multiplier := maxf(0.1, float(record.get("price_multiplier", 1.0)))
			for item_id in _csv_ids(record.get("offer_items", "")):
				var item: Dictionary = KostkaDB.get_entry("items", item_id)
				if item.is_empty():
					continue
				offers.append({
					"id": "buy_%s" % item_id,
					"service_id": VillageServiceSystemScript.GENERAL_MERCHANT,
					"name": "Buy: %s" % str(item.get("name", item_id.replace("_", " ").capitalize())),
					"item_id": item_id,
					"count": 1,
					"price": maxi(1, roundi(float(item.get("value", 1)) * multiplier)),
				})
	return {
		"stable_id": str(summary.get("stable_id", "")),
		"role_id": role_id,
		"display_name": str(summary.get("display_name", "Village Service")),
		"linked_station_id": str(summary.get("linked_station_id", "")),
		"enabled": true,
		"service_ids": service_ids,
		"offers": offers,
	}


func _profession_for_recipe(recipe_id: String) -> String:
	for profession_id in profession_system.get_profession_ids():
		var recipes: Dictionary = profession_system.get_definition(profession_id).get("recipes", {})
		if recipes.has(recipe_id):
			return str(profession_id)
	return ""


func _csv_ids(value: Variant) -> Array[String]:
	var result: Array[String] = []
	for part in str(value).replace("\n", ",").split(",", false):
		var clean := part.strip_edges()
		if not clean.is_empty() and clean not in result:
			result.append(clean)
	return result


func _specialization_display_name(specialization_id: String) -> String:
	match specialization_id:
		"warrior_guardian": return "Berserker"
		"warrior_blademaster": return "Weapon Master"
		"shaman_spirit_caller": return "Spirit Shaman"
		"shaman_storm_weaver": return "Elementalist"
	return specialization_id.replace("_", " ").capitalize()


func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "PurrianPlayer"
	player.set_script(PlayerScript)
	add_child(player)
	player.global_position = GameState.player_position if GameState.player_position.length() > 0.1 else spawn_point
	player.died.connect(_on_player_died)


func _prepare_first_settlement() -> void:
	settlement_definition = SettlementCatalog.get_first_enabled(KostkaDB)
	var settlement_id := str(settlement_definition.get("id", FIRST_SETTLEMENT_ID))
	var saved_instances: Dictionary = GameState.world_state.get("poi_instances", {})
	var saved_instance: Dictionary = saved_instances.get(settlement_id, {})
	settlement_instance_data = SettlementCatalog.resolve(
		settlement_definition,
		int(GameState.world_state.get("seed", WORLD_SEED)),
		saved_instance
	)
	if settlement_instance_data.is_empty():
		return
	saved_instances[settlement_id] = settlement_instance_data.duplicate(true)
	GameState.world_state["poi_instances"] = saved_instances


func _setup_chunk_world() -> void:
	var seed_value := int(GameState.world_state.get("seed", WORLD_SEED))
	var village_footprint := SettlementCatalog.footprint(settlement_instance_data)
	chunk_world = ChunkWorld.attach(self, player, seed_value, {
		"chunk_size": 16,
		"view_radius_chunks": 5,
		"detail_radius_chunks": 2,
		"decorations_per_chunk": 30,
		"tree_model_ref": "cubeforge://models/drzewo_bazowe",
		"tree_scale_min": 1.35,
		"tree_scale_max": 1.70,
		"build_budget": 4,
		"decoration_exclusions": [DUNGEON_DECORATION_EXCLUSION, village_footprint],
		"terrain_flatten_regions": [DUNGEON_DECORATION_EXCLUSION, village_footprint],
	})
	if not settlement_instance_data.is_empty():
		var encoded_position: Array = settlement_instance_data.get("world_position", settlement_instance_data.get("position", [0.0, 0.0, 0.0]))
		var position := Vector3(float(encoded_position[0]), float(encoded_position[1]), float(encoded_position[2]))
		position.y = float(chunk_world.get_terrain_height_at_world(position))
		settlement_instance_data["position"] = [position.x, position.y, position.z]
		settlement_instance_data["world_position"] = [position.x, position.y, position.z]
		var saved_instances: Dictionary = GameState.world_state.get("poi_instances", {})
		saved_instances[str(settlement_instance_data.get("id", FIRST_SETTLEMENT_ID))] = settlement_instance_data.duplicate(true)
		GameState.world_state["poi_instances"] = saved_instances
		world_poi_system = WorldPoiSystem.new()
		world_poi_system.name = "WorldPoiSystem"
		add_child(world_poi_system)
		world_poi_system.configure(
			chunk_world,
			settlement_instance_data,
			Callable(self, "_build_first_settlement_poi"),
			Callable(self, "_unload_first_settlement_poi")
		)
	chunk_world.process_pending(13)


func _setup_professions() -> void:
	profession_system = ProfessionRuntime.new(ProfessionCatalogData.get_definitions_with_database(KostkaDB))
	profession_system.name = "ProfessionSystem"
	add_child(profession_system)
	if not GameState.profession_state.is_empty():
		profession_system.import_state(GameState.profession_state)
	profession_system.skill_level_up.connect(_on_profession_level_up)
	profession_system.unlock_granted.connect(_on_profession_unlock)
	_sync_profession_state(false)


func _setup_village_services() -> void:
	village_service_system = VillageServiceSystemScript.new()
	village_service_system.name = "VillageServiceSystem"
	add_child(village_service_system)
	village_service_system.configure(profession_system, KostkaDB)


func _ensure_village_service_menu() -> bool:
	if is_instance_valid(village_service_menu):
		return true
	village_service_menu = VillageServiceMenuScript.new()
	village_service_menu.name = "VillageServiceMenu"
	add_child(village_service_menu)
	village_service_menu.bind(village_service_system, GameState)
	village_service_menu.service_action_requested.connect(_on_village_service_action_requested)
	village_service_menu.forge_requested.connect(_on_village_forge_requested)
	village_service_menu.closed.connect(_on_village_service_menu_closed)
	return true


func _build_first_settlement_poi(poi_definition: Dictionary) -> Node3D:
	var build_definition := poi_definition.duplicate(true)
	build_definition["display_name"] = str(settlement_definition.get("name", "First Hearth"))
	build_definition["name_key"] = str(settlement_definition.get("name_key", "settlement.first_hearth.name"))
	village_root = PurrianVillageBuilder.build(null, build_definition)
	var npc_records := SettlementCatalog.get_npcs(KostkaDB, str(settlement_definition.get("id", FIRST_SETTLEMENT_ID)))
	for record in npc_records:
		var role_id := str(record.get("service_type", "general_merchant"))
		var marker := village_root.get_node_or_null("NpcMarkers/%s" % _service_marker_name(role_id)) as Marker3D
		if marker == null:
			continue
		var provider_definition := {
			"stable_id": str(record.get("id", "first_hearth_%s" % role_id)),
			"role_id": role_id,
			"display_name": str(record.get("display_name", role_id.replace("_", " ").capitalize())),
			"name_key": str(record.get("name_key", "service.%s.name" % role_id)),
			"linked_station_id": "hearthglow_anvil" if role_id == "blacksmith" else "",
			"interaction_radius": 2.4,
			"look_seed": int(poi_definition.get("variant_seed", 1)) + int(record.get("seed_salt", 0)),
		}
		var provider: Area3D = NpcServiceProvider.create(provider_definition)
		provider.set_meta("settlement_record", record.duplicate(true))
		marker.add_child(provider)
		_ensure_service_quest_marker(provider)
		_set_service_quest_marker(provider, quest_manager.get_marker_state(str(record.get("id", ""))))

	var anvil_marker := village_root.get_node_or_null("StationMarkers/AnvilForge") as Marker3D
	if anvil_marker != null:
		var village_anvil: Node3D = CraftingStation.create_from_preset("anvil_forge", "hearthglow_anvil")
		village_anvil.add_to_group("crafting_stations")
		anvil_marker.add_child(village_anvil)
		crafting_stations.append(village_anvil)
	var discovery := village_root.get_node_or_null("DiscoveryArea") as Area3D
	if discovery != null:
		discovery.body_entered.connect(_on_first_settlement_entered)
	return village_root


func _unload_first_settlement_poi(instance: Node3D, _poi_definition: Dictionary) -> void:
	for station in crafting_stations.duplicate():
		if not is_instance_valid(station) or instance.is_ancestor_of(station):
			crafting_stations.erase(station)
	if village_root == instance:
		village_root = null
	if _is_village_service_menu_open():
		village_service_menu.close_menu()


func _service_marker_name(role_id: String) -> String:
	match role_id:
		"trainer": return "Trainer"
		"recipe_merchant": return "RecipeMerchant"
		"blacksmith": return "Blacksmith"
	return "GeneralMerchant"


func _on_first_settlement_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	var settlement_id := str(settlement_instance_data.get("id", FIRST_SETTLEMENT_ID))
	if GameState.has_discovered_location(settlement_id):
		return
	settlement_instance_data["discovered"] = true
	var instances: Dictionary = GameState.world_state.get("poi_instances", {})
	instances[settlement_id] = settlement_instance_data.duplicate(true)
	GameState.world_state["poi_instances"] = instances
	if GameState.discover_location(settlement_id):
		GameState.message_requested.emit("Discovered: %s" % str(settlement_definition.get("name", "First Hearth")))


func _spawn_gathering_resources() -> void:
	var definitions := [
		{"preset": "gold_ore", "id": "zloto_szlak_01", "position": Vector3(9.0, 0.0, -5.0)},
		{"preset": "meadow_herb", "id": "srebrnik_oboz_01", "position": Vector3(-4.0, 0.0, 2.0)},
		{"preset": "branch_tree", "id": "mlode_drzewo_01", "position": Vector3(-8.0, 0.0, -4.0)},
		{"preset": "fishing_spot", "id": "lowisko_szlak_01", "position": Vector3(6.0, 0.0, 9.0)},
	]
	for entry in definitions:
		var resource: Node3D = GatheringResource.create_from_preset(str(entry.preset), str(entry.id))
		resource.add_to_group("gathering_resources")
		add_child(resource)
		resource.global_position = _grounded_position(entry.position)
		gathering_resources.append(resource)
	_import_gathering_state()


func _setup_streamed_loose_resources() -> void:
	streamed_loose_resources = StreamedLooseResourcesScript.new()
	streamed_loose_resources.name = "StreamedLooseResources"
	add_child(streamed_loose_resources)
	var saved: Dictionary = GameState.world_state.get("loose_resources", {})
	if not saved.is_empty():
		streamed_loose_resources.import_state(saved)
	streamed_loose_resources.bind_chunk_world(chunk_world)


func _setup_danger_regions() -> void:
	danger_region_system = DangerRegionSystemScript.new(KostkaDB.get_all("danger_regions"))


func _setup_streamed_world_resources() -> void:
	streamed_world_resources = StreamedWorldResourcesScript.new()
	streamed_world_resources.name = "StreamedWorldResources"
	add_child(streamed_world_resources)
	streamed_world_resources.configure(KostkaDB.get_all("world_resources"), danger_region_system)
	var saved: Dictionary = GameState.world_state.get("regional_resources", {})
	if not saved.is_empty():
		streamed_world_resources.import_state(saved)
	streamed_world_resources.bind_chunk_world(chunk_world)


func _update_danger_region_notice() -> void:
	if not is_instance_valid(player) or danger_region_system == null:
		return
	var chunk_size := float(chunk_world.chunk_size) if is_instance_valid(chunk_world) else 16.0
	var player_chunk := Vector2i(floori(player.global_position.x / chunk_size), floori(player.global_position.z / chunk_size))
	if player_chunk == _danger_chunk_coord:
		return
	_danger_chunk_coord = player_chunk
	var region: Dictionary = danger_region_system.get_region(player.global_position)
	var region_id := str(region.get("id", ""))
	if region_id.is_empty() or region_id == _current_danger_region_id:
		return
	_current_danger_region_id = region_id
	GameState.message_requested.emit("%s — enemy levels %d–%d" % [str(region.get("display_name", region_id)), int(region.get("level_min", 1)), int(region.get("level_max", 1))])


func _danger_level_for(position: Vector3, creature_id: String = "") -> int:
	if danger_region_system == null:
		return GameState.level
	var creature: Dictionary = KostkaDB.get_entry("creatures", creature_id) if not creature_id.is_empty() else {}
	return danger_region_system.resolve_enemy_level(position, creature, GameState.level)


func _spawn_crafting_stations() -> void:
	var definitions := [
		{"preset": "alchemy_table", "id": "alchemia_oboz_01", "position": Vector3(-7.0, 0.0, 6.0)},
		{"preset": "anvil_forge", "id": "kowadlo_oboz_01", "position": Vector3(7.0, 0.0, 7.0)},
		{"preset": "first_aid_kit", "id": "pierwsza_pomoc_01", "position": Vector3(-5.0, 0.0, -1.0)},
		{"preset": "campfire_workbench", "id": "warsztat_oboz_01", "position": Vector3(5.0, 0.0, 8.0)},
	]
	for entry in definitions:
		var station: Node3D = CraftingStation.create_from_preset(str(entry.preset), str(entry.id))
		station.add_to_group("crafting_stations")
		add_child(station)
		station.global_position = _grounded_position(entry.position)
		crafting_stations.append(station)


func _nearest_crafting_station(actor_position: Vector3) -> Node3D:
	var nearest: Node3D
	var nearest_distance := INF
	for station in crafting_stations:
		if not is_instance_valid(station) or not bool(station.is_enabled):
			continue
		var distance := actor_position.distance_to(station.global_position)
		if distance <= float(station.interaction_radius) and distance < nearest_distance:
			nearest = station
			nearest_distance = distance
	return nearest


func _open_crafting_station(actor: Node3D, station: Node3D) -> bool:
	if get_tree().paused or _is_equipment_menu_open() or _is_class_menu_open() or _is_adventure_menu_open() or _is_village_service_menu_open():
		return false
	var interaction: Dictionary = station.request_interaction(actor.global_position)
	if not bool(interaction.get("ok", false)):
		return false
	if not is_instance_valid(crafting_menu):
		return false
	crafting_menu.bind(profession_system, GameState.inventory)
	crafting_menu.open_for_station(station.get_summary())
	crafting_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.message_requested.emit("Opened: %s" % str(station.display_name))
	return true


func _nearest_gathering_resource(actor_position: Vector3) -> Node3D:
	var nearest: Node3D
	var nearest_distance := INF
	for value in get_tree().get_nodes_in_group("gathering_resources"):
		var resource := value as Node3D
		if not is_instance_valid(resource) or bool(resource.is_depleted):
			continue
		var distance := actor_position.distance_to(resource.global_position)
		if distance <= float(resource.interaction_radius) and distance < nearest_distance:
			nearest = resource
			nearest_distance = distance
	return nearest


func _begin_gathering(actor: Node3D, resource: Node3D) -> bool:
	if is_instance_valid(_active_harvest):
		GameState.message_requested.emit("Finish the current gathering action first")
		return true
	var requirement: Dictionary = resource.begin_harvest(actor.global_position, _profession_levels(), GameState.inventory)
	if not bool(requirement.get("ok", false)):
		if str(requirement.get("reason", "")) == "profession_skill":
			GameState.message_requested.emit("Required: %s skill %d" % [str(requirement.get("profession", "profession")).capitalize(), int(requirement.get("required_skill", 1))])
		elif str(requirement.get("reason", "")) == "required_item":
			var item: Dictionary = KostkaDB.get_entry("items", str(requirement.get("item_id", "")))
			GameState.message_requested.emit("Required: %s ×%d" % [str(item.get("name", requirement.get("item_id", "container"))), int(requirement.get("required_count", 1))])
		else:
			GameState.message_requested.emit("This resource cannot be gathered right now")
		return true
	_active_harvest = resource
	GameState.message_requested.emit("Gathering: %s (%.1f s)" % [str(resource.display_name), float(resource.harvest_time)])
	var timer := get_tree().create_timer(float(resource.harvest_time))
	timer.timeout.connect(func(): _complete_gathering(actor, resource))
	return true


func _complete_gathering(actor: Node3D, resource: Node3D) -> void:
	if not is_instance_valid(resource):
		_active_harvest = null
		return
	if not is_instance_valid(actor) or actor.global_position.distance_to(resource.global_position) > float(resource.interaction_radius) + 0.4:
		resource.cancel_harvest()
		_active_harvest = null
		GameState.message_requested.emit("Gathering interrupted — move closer")
		return
	var yields: Array[Dictionary] = resource.complete_harvest(GameState.inventory)
	if yields.is_empty():
		_active_harvest = null
		return
	for drop in yields:
		GameState.add_item(str(drop.get("item_id", "")), int(drop.get("count", 0)))
	var profession_id := str(resource.required_profession)
	if not profession_id.is_empty():
		profession_system.gain_skill_xp(profession_id, _gathering_xp(str(resource.resource_type)))
	var quest_changed: Dictionary = quest_manager.notify_event("gather_resource", str(resource.resource_type), 1)
	if not quest_changed.is_empty():
		_sync_quest_state()
	_active_harvest = null
	_sync_runtime_state(true)
	GameState.message_requested.emit("Gathered: %s" % str(resource.display_name))


func _gathering_xp(resource_type: String) -> int:
	match resource_type:
		"gold_ore": return 32
		"loose_stone": return 8
		"meadow_herb": return 24
		"meadow_silverleaf": return 24
		"ember_bloom": return 35
		"moonleaf": return 48
		"heartwood_bloom": return 65
		"branch_tree": return 8
		"fishing_spot": return 22
	return 0


func _profession_levels() -> Dictionary:
	var result: Dictionary = {}
	for profession_id in profession_system.get_profession_ids():
		result[profession_id] = profession_system.get_level(profession_id)
	return result


func _sync_profession_state(autosave: bool = true) -> void:
	GameState.profession_skills = _profession_levels()
	GameState.profession_state = profession_system.export_state()
	GameState.state_changed.emit()
	if autosave:
		GameState.autosave()


func _export_gathering_state() -> void:
	var saved_nodes: Dictionary = {}
	for resource in gathering_resources:
		if is_instance_valid(resource):
			saved_nodes[str(resource.stable_id)] = resource.export_data()
	GameState.world_state["gathering_nodes"] = saved_nodes
	if is_instance_valid(streamed_loose_resources):
		GameState.world_state["loose_resources"] = streamed_loose_resources.export_state()
	if is_instance_valid(streamed_world_resources):
		GameState.world_state["regional_resources"] = streamed_world_resources.export_state()


func _import_gathering_state() -> void:
	var saved_nodes: Dictionary = GameState.world_state.get("gathering_nodes", {})
	for resource in gathering_resources:
		if is_instance_valid(resource) and saved_nodes.has(str(resource.stable_id)):
			var restored_position := resource.global_position
			resource.import_data(saved_nodes[str(resource.stable_id)])
			resource.global_position = restored_position


func _sync_runtime_state(autosave: bool = true) -> void:
	GameState.quest_state = quest_manager.export_state()
	_export_gathering_state()
	if is_instance_valid(world_clock):
		GameState.world_state["world_time"] = world_clock.export_data()
	if is_instance_valid(camp_placement_system):
		GameState.world_state["placed_camps"] = camp_placement_system.export_state()
	if is_instance_valid(rest_encounter_system):
		GameState.world_state["rest_encounters"] = rest_encounter_system.export_state()
	_sync_profession_state(autosave)


func _setup_world_clock() -> void:
	world_clock = WorldClockScript.new()
	world_clock.name = "WorldClock"
	add_child(world_clock)
	world_clock.import_data(GameState.world_state.get("world_time", {}))
	world_clock.time_changed.connect(_on_world_time_changed)
	_on_world_time_changed(world_clock.get_snapshot())


func _setup_rest_encounters() -> void:
	rest_encounter_system = RestEncounterSystemScript.new()
	rest_encounter_system.name = "RestEncounterSystem"
	add_child(rest_encounter_system)
	rest_encounter_system.import_state(GameState.world_state.get("rest_encounters", {}))


func _on_world_time_changed(snapshot: Dictionary) -> void:
	if not is_instance_valid(sun_light) or not is_instance_valid(world_environment):
		return
	var minute := float(snapshot.get("minute_of_day", 480.0))
	var daylight := clampf(sin((minute - 360.0) / 720.0 * PI), 0.0, 1.0)
	sun_light.light_energy = lerpf(0.08, 0.9, daylight)
	sun_light.rotation_degrees.x = lerpf(-8.0, -58.0, daylight)
	_atmosphere_snapshot = snapshot.duplicate(true)
	AtmosphereScript.apply_time(world_environment.environment, _atmosphere_snapshot, _atmosphere_dungeon_blend)
	if _playground_fog_override >= 0:
		world_environment.environment.fog_enabled = _playground_fog_override == 1


func _update_atmosphere_region(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(world_environment) or _atmosphere_snapshot.is_empty():
		return
	var target := AtmosphereScript.dungeon_blend_for_position(player.global_position, DUNGEON_ORIGIN)
	var previous := _atmosphere_dungeon_blend
	_atmosphere_dungeon_blend = move_toward(_atmosphere_dungeon_blend, target, maxf(0.0, delta) * 0.85)
	if not is_equal_approx(previous, _atmosphere_dungeon_blend):
		AtmosphereScript.apply_time(world_environment.environment, _atmosphere_snapshot, _atmosphere_dungeon_blend)


func _on_profession_level_up(profession_id: String, _old_level: int, new_level: int) -> void:
	GameState.message_requested.emit("%s increased to %d" % [Text.profession_name(profession_id), new_level])


func _on_profession_unlock(_profession_id: String, unlock: Dictionary) -> void:
	GameState.message_requested.emit("New recipe or action: %s" % Text.unlock_name(unlock))


func _grounded_position(position: Vector3) -> Vector3:
	if is_instance_valid(chunk_world) and chunk_world.has_method("get_terrain_height_at_world"):
		position.y = float(chunk_world.get_terrain_height_at_world(position))
	return position


func _spawn_scout() -> void:
	scout_npc = ScoutBuilder.build(self, Vector3(2.0, 0.0, 4.0))
	_update_quest_marker()


func _spawn_slime(position: Vector3, respawn_on_defeat: bool = true) -> CharacterBody3D:
	var slime := CharacterBody3D.new()
	slime.name = "ForestSlime" if respawn_on_defeat else "RestEncounterSlime"
	slime.set_script(SlimeScript)
	add_child(slime)
	slime.global_position = position
	slime.set_meta("creature_id", "lesny_slime")
	slime.refresh_scaled_stats(_danger_level_for(position, "lesny_slime"))
	if respawn_on_defeat:
		slime.defeated.connect(_on_slime_defeated)
	else:
		slime.add_to_group("rest_encounter_enemy")
		slime.defeated.connect(_on_rest_slime_defeated)
	return slime


func _spawn_stone_beetle(position: Vector3, respawn_on_defeat: bool = true) -> CharacterBody3D:
	var beetle := CharacterBody3D.new()
	beetle.name = "StoneBeetle" if respawn_on_defeat else "RestEncounterStoneBeetle"
	beetle.set_script(StoneBeetleScript)
	add_child(beetle)
	beetle.global_position = position
	beetle.set_meta("creature_id", "kamienny_zuk")
	beetle.refresh_scaled_stats(_danger_level_for(position, "kamienny_zuk"))
	if respawn_on_defeat:
		beetle.defeated.connect(_on_beetle_defeated)
	else:
		beetle.add_to_group("rest_encounter_enemy")
		beetle.defeated.connect(_on_rest_beetle_defeated)
	return beetle


func _build_first_dungeon() -> void:
	var seed_value := int(GameState.world_state.get("seed", WORLD_SEED)) ^ 0x20A0
	dungeon_root = ZapomnianyGajBuilder.build(self, seed_value)
	dungeon_root.position = _grounded_position(DUNGEON_ORIGIN)
	var discovery := dungeon_root.get_node_or_null("DiscoveryArea") as Area3D
	if is_instance_valid(discovery):
		discovery.body_entered.connect(_on_dungeon_entered)
	_reconcile_dungeon_from_state()


func _on_dungeon_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if GameState.discover_location(DUNGEON_ID):
		GameState.message_requested.emit("Discovered: Forgotten Grove")
	_spawn_dungeon_boss_if_needed()


func _spawn_dungeon_boss_if_needed() -> bool:
	if GameState.is_boss_defeated(DUNGEON_BOSS_ID) or is_instance_valid(dungeon_boss) or not is_instance_valid(dungeon_root):
		return false
	var marker := dungeon_root.get_node_or_null("BossSpawn") as Marker3D
	if not is_instance_valid(marker):
		return false
	dungeon_boss = CharacterBody3D.new()
	dungeon_boss.name = "AncientGuardian"
	dungeon_boss.set_script(AncientGuardianScript)
	dungeon_boss.position = marker.position
	dungeon_root.add_child(dungeon_boss)
	dungeon_boss.defeated.connect(_on_dungeon_boss_defeated)
	if is_instance_valid(hud) and hud.has_method("bind_boss"):
		hud.bind_boss(dungeon_boss)
	GameState.message_requested.emit("The Ancient Guardian awakens deep in the grove")
	return true


func _on_dungeon_boss_defeated(position: Vector3, loot_table: String, xp_reward: int) -> void:
	var drops: Array[Dictionary] = KostkaDB.roll_loot(loot_table) if is_instance_valid(KostkaDB) else []
	if drops.is_empty():
		drops = [{"item_id": "rdzen_straznika", "count": 1}]
	if GameState.complete_unique_encounter(DUNGEON_BOSS_ID, xp_reward, drops, DUNGEON_GOLD_REWARD):
		quest_manager.notify_enemy_defeated(DUNGEON_BOSS_ID)
		_sync_quest_state()
		GameState.message_requested.emit("Forgotten Grove cleared: +%d XP, +%d gold" % [xp_reward, DUNGEON_GOLD_REWARD])
		if is_instance_valid(dungeon_root):
			dungeon_root.set_meta("completed", true)
	dungeon_boss = null


func _reconcile_dungeon_from_state(force_refresh: bool = false) -> void:
	if not is_instance_valid(dungeon_root):
		return
	var should_exist := GameState.has_discovered_location(DUNGEON_ID) and not GameState.is_boss_defeated(DUNGEON_BOSS_ID)
	if force_refresh and is_instance_valid(dungeon_boss):
		if dungeon_boss.get_parent() != null:
			dungeon_boss.get_parent().remove_child(dungeon_boss)
		dungeon_boss.queue_free()
		dungeon_boss = null
	if should_exist:
		_spawn_dungeon_boss_if_needed()
	elif is_instance_valid(dungeon_boss):
		if dungeon_boss.get_parent() != null:
			dungeon_boss.get_parent().remove_child(dungeon_boss)
		dungeon_boss.queue_free()
		dungeon_boss = null
	dungeon_root.set_meta("completed", GameState.is_boss_defeated(DUNGEON_BOSS_ID))


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "HUD"
	hud.set_script(HudScript)
	add_child(hud)
	hud.bind_player(player)
	hud.bind_quest_manager(quest_manager)
	hud.bind_chunk_world(chunk_world)
	hud.bind_profession_system(profession_system)
	hud.bind_world_clock(world_clock)
	if is_instance_valid(dungeon_boss):
		hud.bind_boss(dungeon_boss)


func _setup_crafting_menu() -> void:
	crafting_menu = CanvasLayer.new()
	crafting_menu.name = "CraftingMenu"
	crafting_menu.set_script(CraftingMenuScript)
	crafting_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(crafting_menu)
	crafting_menu.bind(profession_system, GameState.inventory)
	crafting_menu.craft_requested.connect(_on_craft_requested)
	crafting_menu.closed.connect(_on_crafting_menu_closed)


func _setup_class_menu() -> void:
	class_menu = CanvasLayer.new()
	class_menu.name = "ClassSelectionMenu"
	class_menu.set_script(ClassSelectionMenuScript)
	add_child(class_menu)
	class_menu.layer = 50
	class_menu.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	class_menu.selection_requested.connect(_on_class_selection_requested)
	class_menu.closed.connect(_on_class_menu_closed)


func _setup_equipment_menu() -> void:
	equipment_menu = CanvasLayer.new()
	equipment_menu.name = "EquipmentMenu"
	equipment_menu.set_script(EquipmentMenuScript)
	equipment_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(equipment_menu)
	equipment_menu.bind_player(player)
	equipment_menu.equip_requested.connect(_on_equipment_equip_requested)
	equipment_menu.unequip_requested.connect(_on_equipment_unequip_requested)
	equipment_menu.closed.connect(_on_equipment_menu_closed)


func _setup_adventure_menu() -> void:
	adventure_menu = CanvasLayer.new()
	adventure_menu.name = "AdventureMenu"
	adventure_menu.set_script(AdventureMenuScript)
	adventure_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(adventure_menu)
	adventure_menu.bind(profession_system, player)
	adventure_menu.equipment_requested.connect(_on_adventure_equipment_requested)
	adventure_menu.closed.connect(_on_adventure_menu_closed)


func _setup_camping() -> void:
	camp_placement_system = CampPlacementSystemScript.new(_camp_definitions_from_database())
	camp_placement_system.name = "CampPlacementSystem"
	add_child(camp_placement_system)
	camp_placement_system.import_state(GameState.world_state.get("placed_camps", {}))
	camp_menu = CampMenuScript.new()
	camp_menu.name = "CampMenu"
	add_child(camp_menu)
	camp_menu.bind(camp_placement_system, GameState.inventory)
	camp_menu.preview_requested.connect(_on_camp_preview_requested)
	camp_menu.preview_cancel_requested.connect(_on_camp_preview_cancel_requested)
	camp_menu.placement_requested.connect(_on_camp_placement_requested)
	camp_menu.closed.connect(_on_camp_menu_closed)
	_reconcile_current_quest_from_state()


func _camp_definitions_from_database() -> Dictionary:
	var definitions := CampPlacementSystemScript.DEFAULT_DEFINITIONS.duplicate(true)
	if not is_instance_valid(KostkaDB):
		return definitions
	for value in KostkaDB.get_all("camping_items"):
		if not value is Dictionary:
			continue
		var entry: Dictionary = value
		if str(entry.get("enabled", "yes")) == "no":
			continue
		var camp_type := str(entry.get("camp_role", ""))
		if camp_type not in CampPlacementSystemScript.CAMP_TYPES:
			continue
		var item_id := str(entry.get("item_id", ""))
		var item: Dictionary = KostkaDB.get_entry("items", item_id)
		var fallback: Dictionary = definitions.get(camp_type, {})
		definitions[camp_type] = {
			"display_name": str(item.get("name", fallback.get("display_name", camp_type.capitalize()))),
			"description": str(item.get("description", fallback.get("description", ""))),
			"costs": {item_id: 1},
			"minimum_distance": float(fallback.get("minimum_distance", 1.25)),
			"maximum_distance": float(fallback.get("maximum_distance", 6.0)),
			"maximum_slope_degrees": float(fallback.get("maximum_slope_degrees", 15.0)),
			"rest_regen_multiplier": float(entry.get("rest_regen_multiplier", 1.0)),
			"encounter_risk_multiplier": float(entry.get("encounter_risk_multiplier", 1.0)),
			"rest_quality": int(entry.get("rest_quality", 0)),
		}
	return definitions


func _open_class_menu() -> bool:
	if get_tree().paused or not is_instance_valid(class_menu):
		return false
	if _is_crafting_menu_open() or _is_equipment_menu_open() or _is_adventure_menu_open() or _is_village_service_menu_open():
		return false
	if class_menu.has_method("is_open") and class_menu.is_open():
		return false
	if not class_menu.open_menu(GameState.player_class, GameState.specialization):
		return false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return true


func _on_class_selection_requested(class_id: String, specialization_id: String) -> void:
	if not GameState.set_player_class(class_id, specialization_id):
		GameState.message_requested.emit("This class path cannot be selected")
		_resume_after_class_menu()
		return
	var preferred_weapon := "kostur_poczatkujacego" if class_id == "shaman" else "drewniany_miecz"
	if int(GameState.inventory.get(preferred_weapon, 0)) > 0:
		GameState.equip_item(preferred_weapon, false)
	if is_instance_valid(player) and player.has_method("reconfigure_class"):
		player.reconfigure_class()
	GameState.message_requested.emit("Class selected: %s" % class_id.capitalize())
	_resume_after_class_menu()


func _on_class_menu_closed() -> void:
	_resume_after_class_menu()


func _resume_after_class_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_equipment_menu() -> bool:
	if get_tree().paused or not is_instance_valid(equipment_menu):
		return false
	if _is_crafting_menu_open() or _is_class_menu_open() or _is_equipment_menu_open() or _is_adventure_menu_open() or _is_village_service_menu_open():
		return false
	if not equipment_menu.open_menu():
		return false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return true


func _on_equipment_equip_requested(item_id: String, slot_id: String) -> void:
	GameState.equip_item_to_slot(item_id, slot_id)


func _on_equipment_unequip_requested(slot_id: String) -> void:
	GameState.unequip_slot(slot_id)


func _on_equipment_menu_closed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_adventure_menu(initial_tab: String = "professions") -> bool:
	if get_tree().paused or not is_instance_valid(adventure_menu):
		return false
	if _is_crafting_menu_open() or _is_class_menu_open() or _is_equipment_menu_open() or _is_adventure_menu_open() or _is_village_service_menu_open():
		return false
	if not adventure_menu.open_menu(initial_tab):
		return false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return true


func _on_adventure_equipment_requested() -> void:
	if not _is_adventure_menu_open():
		return
	adventure_menu.close_menu()
	_open_equipment_menu()


func _on_adventure_menu_closed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_camp_menu() -> bool:
	if get_tree().paused or _resting or not is_instance_valid(camp_menu):
		return false
	if _is_crafting_menu_open() or _is_class_menu_open() or _is_equipment_menu_open() or _is_adventure_menu_open() or _is_village_service_menu_open() or _is_camp_menu_open():
		return false
	camp_menu.bind(camp_placement_system, GameState.inventory)
	if not camp_menu.open_menu():
		return false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return true


func _on_camp_preview_requested(camp_type: String) -> void:
	var result: Dictionary = camp_placement_system.begin_preview(camp_type)
	if not bool(result.get("success", false)):
		GameState.message_requested.emit("Cannot place camp object: %s" % str(result.get("reason", "unavailable")).replace("_", " "))
		camp_menu.finish_placement(false)
		return
	camp_menu.enter_world_preview()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.message_requested.emit("Aim with movement, then press E or LMB to place. Esc cancels.")


func _on_camp_preview_cancel_requested() -> void:
	if is_instance_valid(camp_placement_system):
		camp_placement_system.cancel_preview()
	if is_instance_valid(camp_menu) and camp_menu.return_from_world_preview():
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_camp_placement_requested(_camp_type: String) -> void:
	_confirm_camp_preview()


func _confirm_camp_preview() -> void:
	if not is_instance_valid(camp_placement_system) or not camp_placement_system.is_preview_active():
		return
	var camp_type := str(camp_placement_system.get_preview_type())
	var result: Dictionary = camp_placement_system.confirm_preview(player.global_position, GameState.inventory, player.rotation.y)
	if not bool(result.get("success", false)):
		camp_menu.set_preview_feedback(result)
		GameState.message_requested.emit("Cannot place here: %s" % str(result.get("reason", "invalid ground")).replace("_", " "))
		return
	camp_menu.finish_placement(true)
	camp_menu.dismiss_after_placement()
	GameState.world_state["placed_camps"] = camp_placement_system.export_state()
	GameState.state_changed.emit()
	var quest_changed: Dictionary = quest_manager.notify_event("place_camp", camp_type, 1)
	if not quest_changed.is_empty():
		_sync_quest_state()
	_sync_runtime_state(true)
	GameState.message_requested.emit("Placed: %s" % camp_type.replace("_", " ").capitalize())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_camp_menu_closed() -> void:
	if is_instance_valid(camp_placement_system) and camp_placement_system.is_preview_active():
		camp_placement_system.cancel_preview()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _is_crafting_menu_open() -> bool:
	return is_instance_valid(crafting_menu) and crafting_menu.has_method("is_open") and crafting_menu.is_open()


func _is_class_menu_open() -> bool:
	return is_instance_valid(class_menu) and class_menu.has_method("is_open") and class_menu.is_open()


func _is_equipment_menu_open() -> bool:
	return is_instance_valid(equipment_menu) and equipment_menu.has_method("is_open") and equipment_menu.is_open()


func _is_adventure_menu_open() -> bool:
	return is_instance_valid(adventure_menu) and adventure_menu.has_method("is_open") and adventure_menu.is_open()


func _is_village_service_menu_open() -> bool:
	return is_instance_valid(village_service_menu) and village_service_menu.has_method("is_open") and village_service_menu.is_open()


func _is_camp_menu_open() -> bool:
	return is_instance_valid(camp_menu) and camp_menu.has_method("is_open") and camp_menu.is_open()


func _on_village_service_action_requested(_npc_id: String, service_id: String, offer_id: String) -> void:
	if _active_service_contract.is_empty():
		return
	var result: Dictionary = village_service_system.execute(_active_service_contract, service_id, offer_id, GameState)
	if not bool(result.get("success", false)):
		GameState.message_requested.emit("Service unavailable: %s" % str(result.get("reason", "request failed")).replace("_", " "))
		village_service_menu.refresh()
		return
	if service_id == VillageServiceSystemScript.SPECIALIZATION_RETRAINING:
		if is_instance_valid(player) and player.has_method("reconfigure_class"):
			player.reconfigure_class()
		GameState.message_requested.emit("Specialization retrained: %s" % _specialization_display_name(GameState.specialization))
	elif service_id == VillageServiceSystemScript.RECIPE_MERCHANT:
		GameState.profession_state = profession_system.export_state()
		GameState.message_requested.emit("Recipe learned: %s" % str(result.get("recipe_id", "recipe")).replace("_", " ").capitalize())
	elif service_id == VillageServiceSystemScript.GENERAL_MERCHANT:
		var item_id := str(result.get("item_id", ""))
		GameState.message_requested.emit("Purchased: %s" % _item_name(item_id))
		var quest_changed: Dictionary = quest_manager.notify_event("purchase", item_id, int(result.get("count", 1)))
		if not quest_changed.is_empty():
			_sync_quest_state()
	village_service_menu.refresh()


func _on_village_forge_requested(linked_station_id: String) -> void:
	var linked_station: Node3D
	for value in get_tree().get_nodes_in_group("crafting_stations"):
		var station := value as Node3D
		if is_instance_valid(station) and str(station.get("stable_id")) == linked_station_id:
			linked_station = station
			break
	village_service_menu.close_menu()
	if not is_instance_valid(linked_station) or not _open_crafting_station(player, linked_station):
		GameState.message_requested.emit("Move closer to the village anvil")


func _on_village_service_menu_closed() -> void:
	_active_service_contract.clear()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_craft_requested(profession_id: String, recipe_id: String, quantity: int) -> void:
	var result: Dictionary = profession_system.craft_recipe(profession_id, recipe_id, GameState.inventory, quantity)
	if not bool(result.get("success", false)):
		GameState.message_requested.emit("Cannot craft: %s" % str(result.get("reason", "recipe error")).replace("_", " "))
		crafting_menu.refresh()
		return
	var output: Dictionary = result.get("output", {})
	var output_id := str(output.get("item_id", ""))
	var output_count := int(output.get("count", 0))
	if not output_id.is_empty() and output_count > 0:
		GameState.item_added.emit(output_id, output_count)
	GameState.message_requested.emit("Crafted: %s x%d  (+%d profession XP)" % [
		_item_name(output_id),
		output_count,
		int(result.get("xp_gained", 0)),
	])
	_sync_profession_state(true)
	crafting_menu.refresh()


func _on_crafting_menu_closed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _item_name(item_id: String) -> String:
	var item: Dictionary = KostkaDB.get_entry("items", item_id) if is_instance_valid(KostkaDB) else {}
	return Text.get_text("item.%s.name" % item_id, str(item.get("name", item_id)))


func _quest_npc_names() -> Dictionary:
	var result := {"zwiadowczyni_mira": "Mira the Scout"}
	if not is_instance_valid(KostkaDB):
		return result
	for value in KostkaDB.get_all("settlement_npcs"):
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		var npc_id := str(record.get("id", ""))
		if not npc_id.is_empty():
			result[npc_id] = str(record.get("display_name", npc_id.replace("_", " ").capitalize()))
	return result


func _has_active_quest(quest_id: String) -> bool:
	return is_instance_valid(quest_manager) and quest_manager.has_method("is_quest_active") and bool(quest_manager.is_quest_active(quest_id))


func _ensure_service_quest_marker(provider: Area3D) -> Label3D:
	var existing := provider.get_node_or_null("QuestMarker") as Label3D
	if is_instance_valid(existing):
		return existing
	var marker := Label3D.new()
	marker.name = "QuestMarker"
	marker.position = Vector3(0.0, 2.75, 0.0)
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.font_size = 42
	marker.outline_size = 10
	marker.modulate = Color("#f6cf5b")
	marker.text = "!"
	marker.visible = false
	provider.add_child(marker)
	return marker


func _set_service_quest_marker(provider: Area3D, marker_state: String) -> void:
	var marker := _ensure_service_quest_marker(provider)
	marker.visible = marker_state in ["offer", "turn_in"]
	marker.text = "?" if marker_state == "turn_in" else "!"
	marker.modulate = Color("#78e36c") if marker_state == "turn_in" else Color("#f6cf5b")


func _setup_quest_chain() -> void:
	quest_manager = QuestJournalScript.new()
	quest_manager.name = "PurrianScoutQuestChain"
	add_child(quest_manager)
	quest_manager.configure(KostkaDB.get_all("quests"), _quest_npc_names())
	if not GameState.quest_state.is_empty():
		quest_manager.import_state(GameState.quest_state)
	quest_manager.quest_available.connect(_on_quest_available)
	quest_manager.quest_accepted.connect(_on_quest_accepted)
	quest_manager.quest_progressed.connect(_on_quest_progressed)
	quest_manager.quest_ready_to_turn_in.connect(_on_quest_ready)
	quest_manager.quest_turned_in.connect(_on_quest_turned_in)
	quest_manager.chapter_completed.connect(_on_quest_chapter_completed)
	quest_manager.chain_completed.connect(_on_quest_chain_completed)
	if not GameState.item_added.is_connected(_on_item_added):
		GameState.item_added.connect(_on_item_added)
	if not GameState.location_discovered.is_connected(_on_location_discovered):
		GameState.location_discovered.connect(_on_location_discovered)
	GameState.quest_state = quest_manager.export_state()
	_reconcile_current_quest_from_state()


func _on_quest_available(quest: Dictionary) -> void:
	_sync_quest_state()
	GameState.message_requested.emit("New quest from %s: %s" % [str(quest.get("giver_name", "a villager")), str(quest.name)])


func _on_quest_accepted(quest: Dictionary) -> void:
	_sync_quest_state()
	_reconcile_current_quest_from_state(quest)


func _reconcile_current_quest_from_state(quest: Dictionary = {}) -> void:
	if not is_instance_valid(quest_manager):
		return
	var active_quests: Array[Dictionary] = []
	if not quest.is_empty():
		active_quests.append(quest)
	else:
		active_quests = quest_manager.get_active_quests()
	var changed := false
	for current in active_quests:
		if current.is_empty() or str(current.get("status", "")) != "active":
			continue
		var objective: Dictionary = current.get("objective", {})
		var event_type := str(objective.get("event", ""))
		var target_id := str(objective.get("target_id", ""))
		if event_type == "explore" and GameState.has_discovered_location(target_id):
			changed = not quest_manager.notify_location_discovered(target_id).is_empty() or changed
		elif event_type == "kill" and GameState.is_boss_defeated(target_id):
			changed = not quest_manager.notify_enemy_defeated(target_id).is_empty() or changed
		elif event_type == "place_camp" and is_instance_valid(camp_placement_system) and target_id in camp_placement_system.get_active_types():
			changed = not quest_manager.notify_event("place_camp", target_id, 1).is_empty() or changed
	if changed:
		_sync_quest_state()


func _on_quest_progressed(quest: Dictionary) -> void:
	_sync_quest_state()
	GameState.message_requested.emit("%s: %d/%d" % [str(quest.name), int(quest.progress), int(quest.required)])


func _on_quest_ready(quest: Dictionary) -> void:
	_sync_quest_state()
	GameState.message_requested.emit("Return to %s: %s" % [str(quest.get("turn_in_name", "the quest giver")), str(quest.name)])


func _on_quest_turned_in(quest: Dictionary, reward: Dictionary) -> void:
	_sync_quest_state()
	GameState.autosave()
	GameState.message_requested.emit("Turned in %s: +%d XP, +%d gold" % [str(quest.name), int(reward.get("xp", 0)), int(reward.get("gold", 0))])


func _on_quest_chain_completed() -> void:
	_sync_quest_state()
	GameState.message_requested.emit("All currently available quest chapters are complete!")


func _on_quest_chapter_completed(chain_id: String) -> void:
	_sync_quest_state()
	if chain_id == "first_hearth_preparations":
		GameState.message_requested.emit("First Hearth preparations completed — the Purrian Trail is open!")
	elif chain_id == "scouts_trail":
		GameState.message_requested.emit("Scout's Trail completed!")


func _on_item_added(item_id: String, count: int) -> void:
	if is_instance_valid(quest_manager):
		var changed: Dictionary = quest_manager.notify_item_collected(item_id, count)
		if not changed.is_empty():
			_sync_quest_state()
	GameState.equip_if_slot_empty(item_id, false)


func _on_location_discovered(location_id: String) -> void:
	if not is_instance_valid(quest_manager):
		return
	var changed: Dictionary = quest_manager.notify_location_discovered(location_id)
	if not changed.is_empty():
		_sync_quest_state()


func _sync_quest_state() -> void:
	GameState.quest_state = quest_manager.export_state()
	_update_quest_marker()
	GameState.state_changed.emit()
	GameState.autosave()


func _update_quest_marker() -> void:
	if is_instance_valid(scout_npc) and is_instance_valid(quest_manager):
		ScoutBuilder.set_marker_state(scout_npc, quest_manager.get_marker_state("zwiadowczyni_mira"))
	if not is_instance_valid(quest_manager):
		return
	for value in get_tree().get_nodes_in_group("service_npc"):
		var provider := value as Area3D
		if not is_instance_valid(provider):
			continue
		var summary: Dictionary = provider.get_summary()
		_set_service_quest_marker(provider, quest_manager.get_marker_state(str(summary.get("stable_id", ""))))


func _on_slime_defeated(position: Vector3, loot_table: String, xp_reward: int) -> void:
	_handle_enemy_defeated("lesny_slime", position, loot_table, xp_reward, [{"item_id": "galaz", "count": 1}])
	var timer := get_tree().create_timer(6.0)
	timer.timeout.connect(func(): _spawn_slime(_slime_spawns[randi() % _slime_spawns.size()]))


func _on_beetle_defeated(position: Vector3, loot_table: String, xp_reward: int) -> void:
	_handle_enemy_defeated("kamienny_zuk", position, loot_table, xp_reward, [{"item_id": "ruda_zlota", "count": 1}])
	var timer := get_tree().create_timer(9.0)
	timer.timeout.connect(func(): _spawn_stone_beetle(_beetle_spawns[randi() % _beetle_spawns.size()]))


func _on_rest_slime_defeated(position: Vector3, loot_table: String, xp_reward: int) -> void:
	_handle_enemy_defeated("lesny_slime", position, loot_table, xp_reward, [{"item_id": "galaz", "count": 1}])


func _on_rest_beetle_defeated(position: Vector3, loot_table: String, xp_reward: int) -> void:
	_handle_enemy_defeated("kamienny_zuk", position, loot_table, xp_reward, [{"item_id": "ruda_zlota", "count": 1}])


func _on_rest_patrol_member_defeated(position: Vector3, loot_table: String, xp_reward: int) -> void:
	_handle_enemy_defeated("wandering_class_patrol", position, loot_table, xp_reward, [])


func _on_patrol_retreat_started(_group_id: String, _exit_position: Vector3) -> void:
	GameState.message_requested.emit("The patrol is breaking formation and retreating!")


func _on_patrol_encounter_resolved(_group_id: String, outcome: String, survivors: int) -> void:
	if outcome == "retreated":
		GameState.message_requested.emit("The surviving patrol escaped (%d)." % survivors)
	if outcome in ["defeated", "retreated"]:
		var changed: Dictionary = quest_manager.notify_event("encounter", "wandering_class_patrol", 1)
		if not changed.is_empty():
			_sync_quest_state()


func _handle_enemy_defeated(enemy_id: String, position: Vector3, loot_table: String, xp_reward: int, fallback_drops: Array[Dictionary]) -> void:
	GameState.gain_xp(xp_reward)
	quest_manager.notify_enemy_defeated(enemy_id)
	_sync_quest_state()
	var drops: Array[Dictionary] = KostkaDB.roll_loot(loot_table) if is_instance_valid(KostkaDB) else []
	if drops.is_empty():
		drops = fallback_drops
	for index in range(drops.size()):
		var pickup := Area3D.new()
		pickup.name = "LootPickup"
		pickup.set_script(LootScript)
		pickup.setup(str(drops[index].item_id), int(drops[index].count))
		add_child(pickup)
		pickup.global_position = position + Vector3(index * 0.55, 0.65, 0)
	GameState.message_requested.emit("Defeated %s: +%d XP" % [enemy_id.replace("_", " "), xp_reward])


func _on_player_died() -> void:
	GameState.message_requested.emit("You were defeated — returning to the trailhead")
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(player):
		player.respawn(spawn_point)


func _on_shrine_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if GameState.discover_location(SHRINE_ID):
		GameState.message_requested.emit("Discovered: Old Sanctuary")


func _build_environment() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.environment = AtmosphereScript.create_environment()
	add_child(world_environment)
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48, -32, 0)
	sun_light.light_energy = 0.88
	sun_light.shadow_enabled = true
	add_child(sun_light)


func _build_landmarks() -> void:
	_create_static_box("CampTable", Vector3(2.2, 0.22, 1.0), Vector3(3.5, 0.72, 4.5), Color.WHITE, "wood")
	_create_static_box("CampLegA", Vector3(0.2, 1.2, 0.2), Vector3(2.7, 0.1, 4.5), Color.WHITE, "wood")
	_create_static_box("CampLegB", Vector3(0.2, 1.2, 0.2), Vector3(4.3, 0.1, 4.5), Color.WHITE, "wood")
	var shrine_position := _grounded_position(Vector3(19.5, 0.0, -4.0))
	_create_static_box("ShrineBase", Vector3(4.5, 0.7, 3.8), shrine_position + Vector3(0, 0.15, 0), Color.WHITE, "stone")
	_create_static_box("ShrinePillarA", Vector3(0.8, 3.4, 0.8), shrine_position + Vector3(-1.45, 1.75, 0), Color.WHITE, "stone")
	_create_static_box("ShrinePillarB", Vector3(0.8, 3.4, 0.8), shrine_position + Vector3(1.45, 1.75, 0), Color.WHITE, "stone")
	_create_static_box("ShrineTop", Vector3(4.0, 0.65, 1.0), shrine_position + Vector3(0, 3.25, 0), Color.WHITE, "ore")
	var discovery := Area3D.new()
	discovery.name = "OldShrineDiscovery"
	discovery.collision_layer = 0
	discovery.collision_mask = 2
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(7.0, 3.0, 6.0)
	shape_node.shape = shape
	shape_node.position = shrine_position + Vector3(0, 1.2, 0)
	discovery.add_child(shape_node)
	add_child(discovery)
	discovery.body_entered.connect(_on_shrine_entered)


func _create_static_box(node_name: String, size: Vector3, position: Vector3, color: Color, material_kind: String = "") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = position
	add_child(body)
	var mesh_instance := _mesh_box(size, color, material_kind)
	body.add_child(mesh_instance)
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	body.add_child(shape_node)
	return body


func _mesh_box(size: Vector3, color: Color, material_kind: String = "") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D
	if material_kind.is_empty():
		material = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.92
	else:
		material = VoxelMaterials.create_material(material_kind, color, 8)
	mesh.material = material
	instance.mesh = mesh
	return instance
