extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var state := root.get_node_or_null("GameState")
	state.save_path = "user://first_hearth_quest_visual_test.json"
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
	_check(game.try_interact(player), "Mira starts the visual quest chain")
	journal.notify_event("purchase", "pusta_fiolka", 1)
	_check(str(journal.get_quest("hearth_vessel_for_road").get("status", "")) == "ready_to_turn_in", "visual quest is ready for Sela")

	var encoded: Array = game.settlement_instance_data.get("world_position", [])
	var village_position := Vector3(float(encoded[0]), float(encoded[1]), float(encoded[2]))
	player.global_position = village_position + Vector3(0, 0.4, 8.0)
	game.chunk_world.update_streaming(player.global_position, true)
	game.chunk_world.process_pending(13)
	await process_frame
	await physics_frame
	var merchant := _provider_for_role("general_merchant")
	_check(is_instance_valid(merchant), "Sela streams into First Hearth")
	if is_instance_valid(merchant):
		player.global_position = merchant.global_position + Vector3(-2.2, 0.2, 2.4)
		var marker := merchant.get_node_or_null("QuestMarker") as Label3D
		_check(is_instance_valid(marker) and marker.visible and marker.text == "?", "Sela shows the turn-in marker")
		var report_camera := Camera3D.new()
		report_camera.name = "FirstHearthQuestReportCamera"
		game.add_child(report_camera)
		report_camera.global_position = merchant.global_position + Vector3(7.2, 4.2, 8.5)
		report_camera.look_at(merchant.global_position + Vector3(0.0, 1.15, 0.0), Vector3.UP)
		report_camera.fov = 58.0
		report_camera.current = true
	game.hud.dialogue_panel.visible = false
	game.hud.message_label.text = ""
	game.hud.fps_label.visible = false

	var route := Label.new()
	route.text = "FIRST HEARTH 0.35  ·  MIRA → SELA → NIM → CAMP → COORDINATED PATROL\nPurchase · water · regional herb · bedroll · night watch"
	route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	route.add_theme_font_size_override("font_size", 14)
	route.add_theme_color_override("font_color", Color("#eff8e9"))
	route.add_theme_color_override("font_outline_color", Color("#15262a"))
	route.add_theme_constant_override("outline_size", 5)
	route.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	route.position.y = -112
	root.add_child(route)

	for _frame in range(28):
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "user://mythbounds_first_hearth_quest_chain_035.png"
	_check(root.get_texture().get_image().save_png(path) == OK, "First Hearth quest report screenshot saves")
	_check("Sela" in str(game.hud.quest_label.text), "HUD routes the ready quest to Sela")
	_check(str(journal.get_current_quest().get("id", "")) == "hearth_vessel_for_road", "journal keeps the first chapter quest tracked")

	game.queue_free()
	route.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_FIRST_HEARTH_QUEST_VISUAL_OK path=%s" % ProjectSettings.globalize_path(path))
		quit(0)
	else:
		quit(1)


func _provider_for_role(role_id: String) -> Area3D:
	for value in get_nodes_in_group("service_npc"):
		if str(value.get("role_id")) == role_id:
			return value as Area3D
	return null


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error(label)
