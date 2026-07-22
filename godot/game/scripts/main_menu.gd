extends Node3D

const GAME_SCENE := "res://scenes/main.tscn"
const SETTINGS_PATH := "user://mythbounds_settings.cfg"

var _world_art: Node3D
var _menu_panel: PanelContainer
var _settings_panel: PanelContainer
var _continue_button: Button
var _status_label: Label
var _master_slider: HSlider
var _window_mode: OptionButton
var _vsync_mode: OptionButton
var _settings := {
	"master_volume": 80.0,
	"window_mode": 0,
	"vsync": 1,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.initialize(KostkaDB)
	_load_settings()
	_apply_settings()
	if _should_bypass_menu():
		call_deferred("_launch_world", "command_line", false)
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_background()
	_build_interface()


func _process(delta: float) -> void:
	if is_instance_valid(_world_art):
		_world_art.rotation.y += delta * 0.035


func _should_bypass_menu() -> bool:
	var args := OS.get_cmdline_user_args()
	if "--coop-host" in args or "--test-build" in args or "--playground" in args:
		return true
	for argument in args:
		if argument.begins_with("--coop-join=") or argument.begins_with("--coop-capture="):
			return true
	return false


func _build_background() -> void:
	var environment_node := WorldEnvironment.new()
	environment_node.name = "MenuEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#335d72")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a9d8df")
	environment.ambient_light_energy = 0.72
	environment.fog_enabled = true
	environment.fog_light_color = Color("#86b7bd")
	environment.fog_density = 0.018
	environment.fog_sky_affect = 0.45
	environment_node.environment = environment
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.name = "MenuSun"
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color("#ffe3ae")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	var camera := Camera3D.new()
	camera.name = "MenuCamera"
	add_child(camera)
	camera.position = Vector3(11.0, 8.0, 15.0)
	camera.look_at(Vector3(0.0, 2.1, 0.0))
	camera.fov = 48.0

	_world_art = Node3D.new()
	_world_art.name = "VoxelMenuWorld"
	add_child(_world_art)
	_build_island(Vector3(0.0, 0.0, 0.0), Vector3(10.0, 1.2, 8.0), Color("#69c65e"), true)
	_build_island(Vector3(-8.0, -1.6, -5.0), Vector3(5.5, 0.8, 4.0), Color("#62b65a"), false)
	_build_island(Vector3(8.0, -2.0, -7.0), Vector3(6.0, 0.9, 4.5), Color("#7ac765"), false)
	_box(_world_art, Vector3(2.0, 0.5, 1.4), Vector3(1.6, 1.0, -0.8), Color("#9b7048"), "WaystoneBase")
	_box(_world_art, Vector3(0.65, 2.4, 0.65), Vector3(1.6, 2.35, -0.8), Color("#7596a1"), "Waystone")
	_box(_world_art, Vector3(0.32, 0.9, 0.72), Vector3(1.6, 2.55, -1.12), Color("#82f4d0"), "WaystoneRune", true)


func _build_island(origin: Vector3, size: Vector3, grass_color: Color, with_trees: bool) -> void:
	_box(_world_art, Vector3(size.x, size.y, size.z), origin + Vector3(0.0, -0.35, 0.0), Color("#6f533d"), "VoxelSoil")
	_box(_world_art, Vector3(size.x, 0.38, size.z), origin + Vector3(0.0, size.y * 0.5 - 0.2, 0.0), grass_color, "VoxelGrass")
	if not with_trees:
		return
	_build_tree(origin + Vector3(-2.8, 1.25, -1.6), 1.0)
	_build_tree(origin + Vector3(3.1, 1.15, 1.7), 0.82)
	_build_tree(origin + Vector3(-0.5, 1.2, 2.2), 0.7)


func _build_tree(origin: Vector3, scale_value: float) -> void:
	_box(_world_art, Vector3(0.7, 3.0, 0.7) * scale_value, origin + Vector3.UP * 1.1 * scale_value, Color("#6c4632"), "TreeTrunk")
	_box(_world_art, Vector3(2.5, 1.4, 2.2) * scale_value, origin + Vector3.UP * 3.0 * scale_value, Color("#318f54"), "TreeCrown")
	_box(_world_art, Vector3(1.7, 1.2, 2.8) * scale_value, origin + Vector3.UP * 3.65 * scale_value, Color("#45ad5a"), "TreeCrownTop")


func _box(parent: Node3D, size: Vector3, position: Vector3, color: Color, node_name: String, emissive := false) -> MeshInstance3D:
	var box := MeshInstance3D.new()
	box.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	box.position = position
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	if emissive:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 2.2
	box.material_override = material
	parent.add_child(box)
	return box


func _build_interface() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "MainMenuUI"
	canvas.layer = 100
	add_child(canvas)

	var shade := ColorRect.new()
	shade.name = "ScreenShade"
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025, 0.055, 0.065, 0.28)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(shade)

	var title := Label.new()
	title.name = "GameTitle"
	title.text = "MYTHBOUNDS"
	title.position = Vector2(72, 30)
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color("#f4f0d4"))
	title.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.05, 0.9))
	title.add_theme_constant_override("shadow_offset_x", 4)
	title.add_theme_constant_override("shadow_offset_y", 4)
	canvas.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "A VOXEL JOURNEY BEYOND THE HEARTH"
	subtitle.position = Vector2(77, 88)
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color("#b9d8d2"))
	canvas.add_child(subtitle)

	_menu_panel = _panel(Vector2(72, 126), Vector2(390, 525))
	_menu_panel.name = "MainMenuPanel"
	canvas.add_child(_menu_panel)
	var column := _panel_column(_menu_panel)
	var journey := _section_label("JOURNEY")
	column.add_child(journey)
	_continue_button = _menu_button("CONTINUE", "ContinueButton", _continue_journey)
	_continue_button.disabled = not has_save_game()
	column.add_child(_continue_button)
	column.add_child(_menu_button("NEW JOURNEY", "NewJourneyButton", _new_journey))
	column.add_child(_menu_button("CO-OP", "CoopButton", _open_coop))
	column.add_child(_separator())
	column.add_child(_section_label("DEVELOPMENT"))
	column.add_child(_menu_button("TESTING GROUNDS", "TestingButton", _open_testing_grounds))
	column.add_child(_menu_button("PLAYGROUND", "PlaygroundButton", _open_playground))
	column.add_child(_separator())
	column.add_child(_menu_button("SETTINGS", "SettingsButton", _open_settings))
	column.add_child(_menu_button("QUIT", "QuitButton", _quit_game))
	_status_label = Label.new()
	_status_label.name = "MenuStatus"
	_status_label.text = "Select a journey"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color("#9ec9bd"))
	column.add_child(_status_label)

	_settings_panel = _panel(Vector2(72, 126), Vector2(390, 525))
	_settings_panel.name = "SettingsPanel"
	_settings_panel.visible = false
	canvas.add_child(_settings_panel)
	_build_settings_content()

	var build_label := Label.new()
	build_label.text = "ALPHA 0.38  -  LOCAL DEVELOPMENT BUILD"
	build_label.position = Vector2(78, 676)
	build_label.add_theme_font_size_override("font_size", 12)
	build_label.add_theme_color_override("font_color", Color("#afc7c5"))
	canvas.add_child(build_label)

	var hint := Label.new()
	hint.text = "Explore freely  -  Grow through use  -  Shape your own build"
	hint.position = Vector2(785, 650)
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color("#e8e5ca"))
	hint.add_theme_color_override("font_shadow_color", Color.BLACK)
	hint.add_theme_constant_override("shadow_offset_x", 2)
	hint.add_theme_constant_override("shadow_offset_y", 2)
	canvas.add_child(hint)
	_focus_first_available()


func _panel(position: Vector2, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = position
	panel.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.075, 0.08, 0.91)
	style.border_color = Color("#6c9f8d")
	style.set_border_width_all(2)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _panel_column(panel: PanelContainer) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	return column


func _section_label(text_value: String) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("#86d0b0"))
	return label


func _menu_button(text_value: String, node_name: String, callback: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 42)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_constant_override("outline_size", 1)
	button.pressed.connect(callback)
	return button


func _separator() -> HSeparator:
	var separator := HSeparator.new()
	separator.custom_minimum_size.y = 6
	return separator


func _build_settings_content() -> void:
	var column := _panel_column(_settings_panel)
	column.add_child(_section_label("SETTINGS"))
	column.add_child(_field_label("Master volume"))
	_master_slider = HSlider.new()
	_master_slider.name = "MasterVolumeSlider"
	_master_slider.min_value = 0.0
	_master_slider.max_value = 100.0
	_master_slider.step = 1.0
	_master_slider.value = float(_settings.master_volume)
	_master_slider.value_changed.connect(_on_master_volume_changed)
	column.add_child(_master_slider)
	column.add_child(_field_label("Window mode"))
	_window_mode = OptionButton.new()
	_window_mode.name = "WindowModeOption"
	_window_mode.add_item("Windowed", 0)
	_window_mode.add_item("Fullscreen", 1)
	_window_mode.select(int(_settings.window_mode))
	_window_mode.item_selected.connect(_on_window_mode_selected)
	column.add_child(_window_mode)
	column.add_child(_field_label("Vertical synchronization"))
	_vsync_mode = OptionButton.new()
	_vsync_mode.name = "VSyncOption"
	_vsync_mode.add_item("Off", 0)
	_vsync_mode.add_item("On", 1)
	_vsync_mode.select(int(_settings.vsync))
	_vsync_mode.item_selected.connect(_on_vsync_selected)
	column.add_child(_vsync_mode)
	var note := Label.new()
	note.text = "The Compatibility renderer and lightweight voxel effects remain enabled for Intel UHD graphics."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.y = 84
	note.add_theme_color_override("font_color", Color("#b9cbc5"))
	column.add_child(note)
	column.add_spacer(false)
	column.add_child(_menu_button("BACK", "SettingsBackButton", _close_settings))


func _field_label(text_value: String) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_color_override("font_color", Color("#d8dfcf"))
	return label


func has_save_game() -> bool:
	return FileAccess.file_exists(GameState.save_path)


func get_menu_snapshot() -> Dictionary:
	return {
		"menu_visible": is_instance_valid(_menu_panel) and _menu_panel.visible,
		"settings_visible": is_instance_valid(_settings_panel) and _settings_panel.visible,
		"continue_available": has_save_game(),
		"buttons": ["continue", "new_journey", "coop", "testing_grounds", "playground", "settings", "quit"],
		"settings": _settings.duplicate(true),
	}


func get_menu_panel_rect() -> Rect2:
	return Rect2(_menu_panel.position, _menu_panel.size) if is_instance_valid(_menu_panel) else Rect2()


func _continue_journey() -> void:
	if not GameState.load_game():
		_status_label.text = "No valid save was found"
		_continue_button.disabled = true
		return
	_launch_world("continue", false)


func _new_journey() -> void:
	GameState.reset_progress()
	_launch_world("new_journey", false)


func _open_coop() -> void:
	if has_save_game():
		GameState.load_game()
	else:
		GameState.reset_progress()
	_launch_world("coop_menu", false)


func _open_testing_grounds() -> void:
	GameState.reset_progress()
	_launch_world("test", false)


func _open_playground() -> void:
	GameState.reset_progress()
	_launch_world("playground", false)


func _launch_world(mode: String, _from_command_line: bool) -> void:
	get_tree().root.set_meta("mythbounds_launch_mode", mode)
	var error := get_tree().change_scene_to_file(GAME_SCENE)
	if error != OK and is_instance_valid(_status_label):
		_status_label.text = "Unable to load the world (%d)" % error


func _open_settings() -> void:
	_menu_panel.visible = false
	_settings_panel.visible = true
	_master_slider.grab_focus()


func _close_settings() -> void:
	_save_settings()
	_settings_panel.visible = false
	_menu_panel.visible = true
	_focus_first_available()


func _focus_first_available() -> void:
	if is_instance_valid(_continue_button) and not _continue_button.disabled:
		_continue_button.grab_focus()
	elif is_instance_valid(_menu_panel):
		var new_button := _menu_panel.find_child("NewJourneyButton", true, false) as Button
		if is_instance_valid(new_button):
			new_button.grab_focus()


func _on_master_volume_changed(value: float) -> void:
	_settings.master_volume = value
	var linear := clampf(value / 100.0, 0.0, 1.0)
	AudioServer.set_bus_mute(0, linear <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(linear, 0.001)))


func _on_window_mode_selected(index: int) -> void:
	_settings.window_mode = index
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if index == 1 else DisplayServer.WINDOW_MODE_WINDOWED)


func _on_vsync_selected(index: int) -> void:
	_settings.vsync = index
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if index == 1 else DisplayServer.VSYNC_DISABLED)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	_settings.master_volume = clampf(float(config.get_value("audio", "master_volume", _settings.master_volume)), 0.0, 100.0)
	_settings.window_mode = clampi(int(config.get_value("display", "window_mode", _settings.window_mode)), 0, 1)
	_settings.vsync = clampi(int(config.get_value("display", "vsync", _settings.vsync)), 0, 1)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", float(_settings.master_volume))
	config.set_value("display", "window_mode", int(_settings.window_mode))
	config.set_value("display", "vsync", int(_settings.vsync))
	config.save(SETTINGS_PATH)


func _apply_settings() -> void:
	_on_master_volume_changed(float(_settings.master_volume))
	if DisplayServer.get_name() != "headless":
		_on_window_mode_selected(int(_settings.window_mode))
		_on_vsync_selected(int(_settings.vsync))


func _quit_game() -> void:
	_save_settings()
	get_tree().quit()
