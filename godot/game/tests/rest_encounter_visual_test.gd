extends SceneTree

const SCREENSHOT_PATH := "user://rest_encounter_visual.png"

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var state := root.get_node("GameState")
	var previous_state: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_rest_encounter_visual_test.json"
	state.reset_progress()
	state.inventory["campfire_kit"] = 1
	state.inventory["trail_tent"] = 1

	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for _frame in range(12):
		await process_frame

	# Use the live world clock so the evidence includes the game's real night
	# lighting rather than a test-only environment replacement.
	game.world_clock.import_data({"version": 1, "day": 2, "minute_of_day": 22.0 * 60.0 + 35.0})
	game.world_clock.set_process(false)

	var center := Vector3(-14.0, 0.0, -14.0)
	game.player.global_position = center
	game.chunk_world.update_streaming(center, true)
	game.chunk_world.process_pending(9)
	for _frame in range(20):
		await process_frame
	center.y = game.chunk_world.get_terrain_height_at_world(center)
	var actor_position := center + Vector3(0.0, 0.0, 1.7)
	var campfire_position := _ground(game, center + Vector3(0.0, 0.0, -0.2))
	var tent_position := _ground(game, center + Vector3(0.0, 0.0, -3.3))
	var campfire_result: Dictionary = game.camp_placement_system.place(
		"campfire",
		_surface(campfire_position),
		actor_position,
		state.inventory
	)
	var tent_result: Dictionary = game.camp_placement_system.place(
		"tent",
		_surface(tent_position),
		actor_position,
		state.inventory,
		PI
	)
	_check(bool(campfire_result.get("success", false)), "night campsite contains the live campfire object")
	_check(bool(tent_result.get("success", false)), "night campsite contains the live tent object")

	# Existing wildlife remains part of the live scene, but is hidden from this
	# deliberate evidence frame so the three patrol silhouettes read clearly.
	for enemy in get_nodes_in_group("enemies"):
		if is_instance_valid(enemy):
			enemy.visible = false
			enemy.set_physics_process(false)
	game.player.visible = false
	if is_instance_valid(game.scout_npc):
		game.scout_npc.visible = false
	for service_npc in get_nodes_in_group("service_npc"):
		if is_instance_valid(service_npc):
			service_npc.visible = false

	var patrol_definition: Dictionary = game._rest_encounter_definition("patrol", "purrian_meadow")
	game._spawn_rest_encounter({"outcome": "patrol", "encounter_seed": 2702}, patrol_definition)
	await process_frame
	var patrol_nodes := get_nodes_in_group("class_patrol_enemy")
	_check(patrol_nodes.size() == 3, "live rest encounter creates a three-person patrol")

	var classes := PackedStringArray()
	var positions := [
		center + Vector3(-2.15, 0.0, 1.05),
		center + Vector3(0.0, 0.0, 0.55),
		center + Vector3(2.15, 0.0, 1.05),
	]
	for index in range(patrol_nodes.size()):
		var member: Node3D = patrol_nodes[index]
		classes.append(str(member.get("class_id")))
		member.visible = true
		member.set_physics_process(false)
		member.global_position = _ground(game, positions[index]) + Vector3(0.0, 0.25, 0.0)
		_add_class_label(member, str(member.get("class_id")).capitalize())
	_check(classes == PackedStringArray(["warrior", "hunter", "mage"]), "patrol visibly represents Warrior, Hunter and Mage")

	game.player.global_position = _ground(game, center + Vector3(8.0, 0.0, 8.0)) + Vector3(0.0, 0.4, 0.0)
	game.player.set_physics_process(false)
	for child in game.hud.get_children():
		if child is CanvasItem:
			child.visible = false
	var camera := _build_showcase_camera(game, center)
	for member in patrol_nodes:
		var offset: Vector3 = camera.global_position - member.global_position
		member.rotation.y = atan2(offset.x, offset.z)
	_build_campfire_light(game, campfire_position)
	_build_caption(game)

	for _frame in range(35):
		await process_frame
	var save_error := root.get_texture().get_image().save_png(SCREENSHOT_PATH)
	_check(save_error == OK, "rest encounter visual saves as PNG")

	game.queue_free()
	await process_frame
	state.import_state(previous_state)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_rest_encounter_visual_test.json"))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var absolute_path := ProjectSettings.globalize_path(SCREENSHOT_PATH)
	if failures.is_empty():
		print("MYTHBOUNDS_REST_ENCOUNTER_VISUAL_OK path=%s" % absolute_path)
		quit(0)
	else:
		push_error("MYTHBOUNDS_REST_ENCOUNTER_VISUAL_FAILED: %s" % failures)
		quit(1)


func _surface(position: Vector3) -> Dictionary:
	return {
		"valid": true,
		"position": position,
		"normal": Vector3.UP,
		"terrain_tag": "ground",
		"is_clear": true,
	}


func _ground(game: Node, position: Vector3) -> Vector3:
	position.y = game.chunk_world.get_terrain_height_at_world(position)
	return position


func _build_showcase_camera(game: Node3D, center: Vector3) -> Camera3D:
	var camera := Camera3D.new()
	camera.name = "RestEncounterReportCamera"
	camera.fov = 49.0
	game.add_child(camera)
	camera.global_position = center + Vector3(7.2, 4.3, 9.0)
	camera.look_at(center + Vector3(0.0, 1.05, -0.65), Vector3.UP)
	camera.current = true
	return camera


func _build_campfire_light(game: Node3D, position: Vector3) -> void:
	var firelight := OmniLight3D.new()
	firelight.name = "CampfireShowcaseLight"
	firelight.light_color = Color("ffb05f")
	firelight.light_energy = 4.2
	firelight.omni_range = 10.5
	firelight.shadow_enabled = false
	game.add_child(firelight)
	firelight.global_position = position + Vector3(0.0, 1.15, 0.0)


func _add_class_label(member: Node3D, title: String) -> void:
	var label := Label3D.new()
	label.name = "%sLabel" % title
	label.text = title.to_upper()
	label.position = Vector3(0.0, 2.45, 0.0)
	label.font_size = 34
	label.outline_size = 10
	label.modulate = Color("f5df9a")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	member.add_child(label)


func _build_caption(game: Node) -> void:
	var panel := ColorRect.new()
	panel.color = Color(0.025, 0.055, 0.085, 0.88)
	panel.position = Vector2(28, 25)
	panel.size = Vector2(520, 88)
	game.hud.add_child(panel)
	var title := Label.new()
	title.text = "NIGHT REST INTERRUPTED"
	title.position = Vector2(22, 12)
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("f4d67b"))
	panel.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "A wandering class patrol found your camp"
	subtitle.position = Vector2(22, 49)
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color("d6e4e8"))
	panel.add_child(subtitle)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
