extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main_menu.tscn")
	_check(packed != null, "Main Menu visual scene loads")
	if packed == null:
		_finish("")
		return
	var menu := packed.instantiate()
	root.add_child(menu)
	current_scene = menu
	for _frame in range(12):
		await process_frame
	var path := "user://mythbounds_main_menu_038.png"
	_check(root.get_texture().get_image().save_png(path) == OK, "Main Menu screenshot saves")
	var rect: Rect2 = menu.get_menu_panel_rect()
	_check(rect.end.x <= 1280.0 and rect.end.y <= 720.0, "Main Menu remains inside the visual baseline")
	_finish(ProjectSettings.globalize_path(path))


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish(path: String) -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_MAIN_MENU_VISUAL_OK path=%s" % path)
		quit(0)
	else:
		print("MYTHBOUNDS_MAIN_MENU_VISUAL_FAILED: ", failures)
		quit(1)
