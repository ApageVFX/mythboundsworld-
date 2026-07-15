extends SceneTree

const PlaygroundPanelScript = preload("res://scripts/debug/playground_panel.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var state := root.get_node("GameState")
	var previous_state: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_playground_visual_test.json"
	state.reset_progress()
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for _frame in range(8):
		await process_frame
	var panel := PlaygroundPanelScript.new()
	panel.name = "PlaygroundVisualTools"
	game.add_child(panel)
	panel.bind(game, false)
	await process_frame
	panel.open()
	for _frame in range(8):
		await process_frame
	var panel_control := panel.get_node_or_null("PlaygroundPanel") as Control
	_check(is_instance_valid(panel_control), "playground panel is visible in the live game")
	if is_instance_valid(panel_control):
		var rect := panel_control.get_global_rect()
		_check(rect.position.x >= 0.0 and rect.position.y >= 0.0 and rect.end.x <= 1280.0 and rect.end.y <= 720.0, "playground panel fits a 1280x720 viewport")
		_check(panel_control.find_children("*", "Button", true, false).size() >= 20, "all playground controls render as native buttons")
	var image := root.get_texture().get_image()
	var screenshot_path := "user://mythbounds_playground_029.png"
	_check(image.save_png(screenshot_path) == OK, "playground visual evidence saves as PNG")
	panel.close()
	game.queue_free()
	await process_frame
	state.import_state(previous_state)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_playground_visual_test.json"))
	paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_PLAYGROUND_VISUAL_OK screenshot=%s" % ProjectSettings.globalize_path(screenshot_path))
		quit(0)
	else:
		print("MYTHBOUNDS_PLAYGROUND_VISUAL_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
