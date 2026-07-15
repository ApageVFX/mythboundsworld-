extends SceneTree

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		push_error("CUBEFORGE_CRAFTING_VISUAL_FAILED: main scene")
		quit(1)
		return
	var game := scene.instantiate()
	root.add_child(game)
	for _frame in range(8):
		await process_frame
	var player := get_first_node_in_group("player") as Node3D
	var menu := game.get_node_or_null("CraftingMenu")
	var station: Node3D
	for candidate in get_nodes_in_group("crafting_stations"):
		if str(candidate.station_type) == "campfire_workbench":
			station = candidate
			break
	if player == null or menu == null or station == null:
		push_error("CUBEFORGE_CRAFTING_VISUAL_FAILED: runtime nodes")
		quit(1)
		return
	game.get_node("/root/GameState").inventory["galaz"] = 5
	player.global_position = station.global_position
	game.try_interact(player)
	for _frame in range(12):
		await process_frame
	var panel_rect: Rect2 = menu.get_panel_rect()
	var viewport_size := root.get_viewport().get_visible_rect().size
	var fits := panel_rect.position.x >= 0.0 and panel_rect.position.y >= 0.0 and panel_rect.end.x <= viewport_size.x and panel_rect.end.y <= viewport_size.y
	var image := root.get_viewport().get_texture().get_image()
	var screenshot_path := "user://cubeforge_crafting_menu_018.png"
	var saved := image.save_png(screenshot_path) == OK
	menu.close_menu()
	if fits and saved:
		print("CUBEFORGE_CRAFTING_VISUAL_OK path=", ProjectSettings.globalize_path(screenshot_path), " panel=", panel_rect)
		quit(0)
	else:
		push_error("CUBEFORGE_CRAFTING_VISUAL_FAILED fits=%s saved=%s" % [fits, saved])
		quit(1)
