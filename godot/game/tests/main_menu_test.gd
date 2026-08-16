extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("MAIN_MENU_TEST: setup")
	var state := root.get_node("GameState")
	var previous_path: String = state.save_path
	var test_save := "user://mythbounds_main_menu_test_save.json"
	var settings_path := "user://mythbounds_settings.cfg"
	state.save_path = test_save
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))

	_check(str(ProjectSettings.get_setting("application/run/main_scene", "")) == "res://scenes/main_menu.tscn", "project boots into the Main Menu scene")
	var packed: PackedScene = load("res://scenes/main_menu.tscn")
	_check(packed != null, "Main Menu scene loads")
	if packed == null:
		_restore(state, previous_path, test_save, settings_path)
		_finish()
		return
	var menu := packed.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	print("MAIN_MENU_TEST: scene ready")

	var snapshot: Dictionary = menu.get_menu_snapshot()
	_check(snapshot.menu_visible and not snapshot.settings_visible, "Main Menu opens its journey panel")
	_check(snapshot.buttons.size() == 7, "Main Menu exposes seven focused actions")
	_check(not snapshot.continue_available, "Continue is unavailable without a save")
	_check(menu.get_node_or_null("MainMenuUI/MainMenuPanel") != null, "journey panel has a stable UI node")
	_check(menu.get_node_or_null("MainMenuUI/SettingsPanel") != null, "settings panel has a stable UI node")
	_check(menu.find_child("MusicVolumeSlider", true, false) != null, "settings exposes a real music volume slider")
	_check(menu.find_child("SFXVolumeSlider", true, false) != null, "settings exposes a real SFX volume slider")
	_check(menu.find_child("ResolutionOption", true, false) != null, "settings exposes a resolution selector")
	_check(menu.get_node_or_null("MenuSky") != null, "menu builds the lightweight animated sky background")
	var panel_rect: Rect2 = menu.get_menu_panel_rect()
	_check(panel_rect.position.x >= 0.0 and panel_rect.position.y >= 0.0 and panel_rect.end.x <= 1280.0 and panel_rect.end.y <= 720.0, "Main Menu fits the base 1280x720 viewport")

	menu.call("_open_settings")
	snapshot = menu.get_menu_snapshot()
	_check(not snapshot.menu_visible and snapshot.settings_visible, "Settings replaces the journey panel without loading the world")
	menu.call("_on_master_volume_changed", 42.0)
	_check(is_equal_approx(float(menu.get_menu_snapshot().settings.master_volume), 42.0), "master volume updates live")
	menu.call("_on_music_volume_changed", 35.0)
	_check(is_equal_approx(float(menu.get_menu_snapshot().settings.music_volume), 35.0), "music volume updates live")
	menu.call("_on_sfx_volume_changed", 55.0)
	_check(is_equal_approx(float(menu.get_menu_snapshot().settings.sfx_volume), 55.0), "SFX volume updates live")
	menu.call("_on_resolution_selected", 1)
	_check(int(menu.get_menu_snapshot().settings.resolution_index) == 1, "resolution option updates live")
	menu.call("_close_settings")
	_check(menu.get_menu_snapshot().menu_visible and FileAccess.file_exists(settings_path), "Back saves settings and restores the Main Menu")
	print("MAIN_MENU_TEST: assertions complete")

	menu.queue_free()
	await process_frame
	_restore(state, previous_path, test_save, settings_path)
	_finish()


func _restore(state: Node, previous_path: String, test_save: String, settings_path: String) -> void:
	current_scene = null
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_MAIN_MENU_OK checks=19")
		quit(0)
	else:
		print("MYTHBOUNDS_MAIN_MENU_FAILED: ", failures)
		quit(1)
