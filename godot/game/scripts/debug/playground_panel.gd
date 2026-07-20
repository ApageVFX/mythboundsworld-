class_name MythboundsPlaygroundPanel
extends CanvasLayer

const ACTIONS := [
	["Trailhead", "teleport_trailhead"],
	["First Hearth", "teleport_village"],
	["Forgotten Grove", "teleport_dungeon"],
	["Camp test spot", "teleport_camp"],
	["Dawn 06:00", "time_dawn"],
	["Day 12:00", "time_day"],
	["Dusk 19:00", "time_dusk"],
	["Night 23:00", "time_night"],
	["Toggle distance fog", "toggle_fog"],
	["Warrior", "class_warrior"],
	["Shaman", "class_shaman"],
	["Vulpin", "class_vulpin"],
	["Full heal", "full_heal"],
	["Starter test kit", "starter_kit"],
	["Spawn Forest Slime", "spawn_slime"],
	["Spawn Stone Beetle", "spawn_beetle"],
	["Spawn class patrol", "spawn_patrol"],
	["Clear test enemies", "clear_test_enemies"],
	["Toggle invincibility", "toggle_invincibility"],
	["Capture screenshot", "capture_screenshot"],
	["Save playground", "save_playground"],
]

var _game: Node
var _panel: PanelContainer
var _chip: Button
var _status: Label
var _is_open := false


func bind(game: Node, open_on_start: bool = true) -> void:
	_game = game
	if open_on_start:
		call_deferred("open")


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_toggle_chip()
	_build_panel()
	set_process_unhandled_input(true)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F1:
		if _is_open:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F12:
		_run_action("capture_screenshot")
		get_viewport().set_input_as_handled()
	elif _is_open and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	_is_open = true
	_panel.visible = true
	_chip.visible = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	_is_open = false
	_panel.visible = false
	_chip.visible = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_open() -> bool:
	return _is_open


func get_action_ids() -> PackedStringArray:
	var result := PackedStringArray()
	for definition in ACTIONS:
		result.append(str(definition[1]))
	return result


func _build_toggle_chip() -> void:
	_chip = Button.new()
	_chip.name = "PlaygroundToggle"
	_chip.text = "F1  PLAYGROUND"
	_chip.position = Vector2(1032, 16)
	_chip.size = Vector2(228, 38)
	_chip.add_theme_font_size_override("font_size", 16)
	_chip.add_theme_color_override("font_color", Color("#13251e"))
	_chip.add_theme_stylebox_override("normal", _box(Color("#78d66d"), Color("#b6f2a7"), 2, 9))
	_chip.add_theme_stylebox_override("hover", _box(Color("#9be88e"), Color.WHITE, 2, 9))
	_chip.pressed.connect(open)
	add_child(_chip)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "PlaygroundPanel"
	_panel.position = Vector2(840, 18)
	_panel.size = Vector2(420, 684)
	_panel.add_theme_stylebox_override("panel", _box(Color(0.035, 0.07, 0.085, 0.97), Color("#78d66d"), 2, 12))
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "MYTHBOUNDS PLAYGROUND"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#dff8d9"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "Close [F1]"
	close_button.pressed.connect(close)
	header.add_child(close_button)
	var help := Label.new()
	help.text = "Separate save / safe cheats / English gameplay build"
	help.add_theme_font_size_override("font_size", 13)
	help.add_theme_color_override("font_color", Color("#9fb8b0"))
	column.add_child(help)
	var separator := HSeparator.new()
	column.add_child(separator)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 7)
	scroll.add_child(grid)
	for definition in ACTIONS:
		var button := Button.new()
		button.text = str(definition[0])
		button.custom_minimum_size = Vector2(180, 38)
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(_run_action.bind(str(definition[1])))
		grid.add_child(button)
	_status = Label.new()
	_status.text = "Choose a test action. F5/F9 use the playground save."
	_status.custom_minimum_size = Vector2(0, 46)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_color", Color("#f1d982"))
	column.add_child(_status)
	_panel.visible = false


func _run_action(action_id: String) -> void:
	if not is_instance_valid(_game) or not _game.has_method("playground_action"):
		_status.text = "Playground is not bound to a live game."
		return
	_status.text = str(_game.call("playground_action", action_id))


func _box(background: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style
