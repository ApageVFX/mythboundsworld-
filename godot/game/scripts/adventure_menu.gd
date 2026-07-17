class_name AdventureMenu
extends CanvasLayer

signal closed
signal equipment_requested

const Text = preload("res://scripts/localization/game_text.gd")
const PANEL_SIZE := Vector2(1040.0, 610.0)
const PROFESSION_BADGES := {
	"mining": "MIN",
	"herbalism": "HER",
	"fishing": "FIS",
	"first_aid": "AID",
	"alchemy": "ALC",
	"blacksmithing": "BSM",
}
const CLASS_NAMES := {"warrior": "Warrior", "shaman": "Shaman"}
const SPECIALIZATION_NAMES := {
	"warrior_guardian": "Berserker",
	"warrior_blademaster": "Weapon Master",
	"shaman_spirit_caller": "Spirit Shaman",
	"shaman_storm_weaver": "Elementalist",
}

var profession_system: Node
var player: Node3D
var _screen: Control
var _panel: PanelContainer
var _character_tab: Button
var _professions_tab: Button
var _character_page: VBoxContainer
var _professions_page: HBoxContainer
var _character_summary: RichTextLabel
var _profession_buttons: Dictionary = {}
var _profession_title: Label
var _profession_role: Label
var _profession_description: Label
var _profession_progress: ProgressBar
var _profession_progress_label: Label
var _profession_details: RichTextLabel
var _selected_tab := "professions"
var _selected_profession := "first_aid"


func _ready() -> void:
	layer = 47
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_input(true)


func bind(system: Node, target_player: Node3D = null) -> void:
	profession_system = system
	player = target_player
	if is_instance_valid(profession_system):
		if profession_system.has_signal("skill_xp_gained") and not profession_system.skill_xp_gained.is_connected(_on_profession_changed):
			profession_system.skill_xp_gained.connect(_on_profession_changed)
		if profession_system.has_signal("skill_level_up") and not profession_system.skill_level_up.is_connected(_on_profession_level_changed):
			profession_system.skill_level_up.connect(_on_profession_level_changed)
	refresh()


func open_menu(initial_tab: String = "professions") -> bool:
	if not is_node_ready():
		await ready
	if is_open() or not is_instance_valid(profession_system):
		return false
	if not is_instance_valid(_screen):
		_build_ui()
	_screen.visible = true
	select_tab(initial_tab)
	refresh()
	if _selected_tab == "professions":
		var selected_button := _profession_buttons.get(_selected_profession) as Button
		if is_instance_valid(selected_button):
			selected_button.grab_focus()
	else:
		_character_tab.grab_focus()
	return true


func close_menu() -> void:
	if not is_open():
		return
	_screen.visible = false
	closed.emit()
	_screen.queue_free()
	_screen = null
	_panel = null
	_character_tab = null
	_professions_tab = null
	_character_page = null
	_professions_page = null
	_character_summary = null
	_profession_buttons.clear()
	_profession_title = null
	_profession_role = null
	_profession_description = null
	_profession_progress = null
	_profession_progress_label = null
	_profession_details = null


func is_open() -> bool:
	return is_instance_valid(_screen) and _screen.visible


func select_tab(tab_id: String) -> bool:
	if tab_id not in ["character", "professions"]:
		return false
	_selected_tab = tab_id
	if is_instance_valid(_character_page):
		_character_page.visible = tab_id == "character"
		_professions_page.visible = tab_id == "professions"
		_character_tab.disabled = tab_id == "character"
		_professions_tab.disabled = tab_id == "professions"
	refresh()
	return true


func select_profession(profession_id: String) -> bool:
	if not is_instance_valid(profession_system) or not profession_system.has_profession(profession_id):
		return false
	_selected_profession = profession_id
	_refresh_profession_buttons()
	_refresh_profession_details()
	return true


func refresh() -> void:
	if not is_open():
		return
	_refresh_character()
	_refresh_profession_buttons()
	_refresh_profession_details()


func get_selected_tab() -> String:
	return _selected_tab


func get_visible_profession_ids() -> PackedStringArray:
	if not is_instance_valid(profession_system):
		return PackedStringArray()
	return profession_system.get_profession_ids()


func get_selected_profession_snapshot() -> Dictionary:
	if not is_instance_valid(profession_system):
		return {}
	var snapshot: Dictionary = profession_system.get_profession(_selected_profession)
	if snapshot.is_empty():
		return {}
	snapshot["display_name"] = Text.get_text(str(snapshot.get("name_key", "")), str(snapshot.get("name", _selected_profession.capitalize())))
	snapshot["display_role"] = Text.get_text("profession.category.%s" % str(snapshot.get("category", "gathering")), str(snapshot.get("category", "Profession")).capitalize())
	snapshot["description"] = Text.get_text(str(snapshot.get("description_key", "")))
	snapshot["future_unlocks"] = profession_system.get_unlocks(_selected_profession, true)
	return snapshot


func get_panel_rect() -> Rect2:
	return _panel.get_global_rect() if is_instance_valid(_panel) else Rect2()


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("professions_menu"):
		close_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		equipment_requested.emit()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_screen = Control.new()
	_screen.name = "AdventureScreen"
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_screen)
	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.028, 0.038, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)
	_panel = PanelContainer.new()
	_panel.name = "AdventurePanel"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.position = -PANEL_SIZE * 0.5
	_panel.size = PANEL_SIZE
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.add_theme_stylebox_override("panel", _panel_style(Color("#182d30"), Color("#e1c064"), 3, 4))
	_screen.add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 20)
	_panel.add_child(margin)
	var root_column := VBoxContainer.new()
	root_column.add_theme_constant_override("separation", 12)
	margin.add_child(root_column)
	_build_header(root_column)
	root_column.add_child(HSeparator.new())
	_build_character_page(root_column)
	_build_professions_page(root_column)


func _build_header(parent: VBoxContainer) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	parent.add_child(top)
	var brand := VBoxContainer.new()
	brand.custom_minimum_size = Vector2(275, 0)
	top.add_child(brand)
	var title := Label.new()
	title.text = Text.get_text("ui.brand")
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color("#f4d67b"))
	brand.add_child(title)
	var subtitle := Label.new()
	subtitle.text = Text.get_text("ui.journal.title")
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color("#8db4b9"))
	brand.add_child(subtitle)
	var tabs := HBoxContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	top.add_child(tabs)
	_character_tab = _tab_button(Text.get_text("ui.tab.character"))
	_character_tab.pressed.connect(select_tab.bind("character"))
	tabs.add_child(_character_tab)
	var equipment_tab := _tab_button(Text.get_text("ui.tab.equipment"))
	equipment_tab.pressed.connect(func() -> void: equipment_requested.emit())
	tabs.add_child(equipment_tab)
	_professions_tab = _tab_button(Text.get_text("ui.tab.professions"))
	_professions_tab.pressed.connect(select_tab.bind("professions"))
	tabs.add_child(_professions_tab)
	var close_button := Button.new()
	close_button.text = Text.get_text("ui.close")
	close_button.custom_minimum_size = Vector2(108, 40)
	close_button.pressed.connect(close_menu)
	top.add_child(close_button)


func _build_character_page(parent: VBoxContainer) -> void:
	_character_page = VBoxContainer.new()
	_character_page.name = "CharacterPage"
	_character_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_character_page.add_theme_constant_override("separation", 16)
	parent.add_child(_character_page)
	var heading := Label.new()
	heading.text = Text.get_text("ui.character.overview")
	heading.add_theme_font_size_override("font_size", 22)
	_character_page.add_child(heading)
	_character_summary = RichTextLabel.new()
	_character_summary.bbcode_enabled = true
	_character_summary.fit_content = false
	_character_summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_character_summary.add_theme_font_size_override("normal_font_size", 17)
	_character_page.add_child(_character_summary)


func _build_professions_page(parent: VBoxContainer) -> void:
	_professions_page = HBoxContainer.new()
	_professions_page.name = "ProfessionsPage"
	_professions_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_professions_page.add_theme_constant_override("separation", 18)
	parent.add_child(_professions_page)
	var list_column := VBoxContainer.new()
	list_column.custom_minimum_size = Vector2(286, 0)
	list_column.add_theme_constant_override("separation", 8)
	_professions_page.add_child(list_column)
	var list_title := Label.new()
	list_title.text = Text.get_text("ui.professions.all")
	list_title.add_theme_font_size_override("font_size", 18)
	list_column.add_child(list_title)
	for profession_id in profession_system.get_profession_ids():
		var button := Button.new()
		button.name = "Profession_%s" % profession_id
		button.custom_minimum_size = Vector2(280, 54)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_stylebox_override("normal", _panel_style(Color("#213b3d"), Color("#49686a"), 1, 2))
		button.add_theme_stylebox_override("hover", _panel_style(Color("#2e4b4c"), Color("#d2b45d"), 2, 2))
		button.add_theme_stylebox_override("pressed", _panel_style(Color("#172a2c"), Color("#f4d67b"), 2, 2))
		button.add_theme_stylebox_override("disabled", _panel_style(Color("#41504a"), Color("#f4d67b"), 2, 2))
		button.pressed.connect(select_profession.bind(profession_id))
		list_column.add_child(button)
		_profession_buttons[profession_id] = button
	var note := Label.new()
	note.text = Text.get_text("ui.professions.shared_note")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color("#8db4b9"))
	list_column.add_child(note)
	var details_panel := PanelContainer.new()
	details_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_panel.add_theme_stylebox_override("panel", _panel_style(Color("#0b2229"), Color("#35646a"), 2, 6))
	_professions_page.add_child(details_panel)
	var details_margin := MarginContainer.new()
	details_margin.add_theme_constant_override("margin_left", 22)
	details_margin.add_theme_constant_override("margin_right", 22)
	details_margin.add_theme_constant_override("margin_top", 18)
	details_margin.add_theme_constant_override("margin_bottom", 18)
	details_panel.add_child(details_margin)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 10)
	details_margin.add_child(details)
	_profession_title = Label.new()
	_profession_title.add_theme_font_size_override("font_size", 25)
	_profession_title.add_theme_color_override("font_color", Color("#f4d67b"))
	details.add_child(_profession_title)
	_profession_role = Label.new()
	_profession_role.add_theme_font_size_override("font_size", 13)
	_profession_role.add_theme_color_override("font_color", Color("#75c7b2"))
	details.add_child(_profession_role)
	_profession_description = Label.new()
	_profession_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_profession_description.custom_minimum_size = Vector2(0, 48)
	details.add_child(_profession_description)
	_profession_progress = ProgressBar.new()
	_profession_progress.custom_minimum_size = Vector2(0, 25)
	_profession_progress.show_percentage = false
	details.add_child(_profession_progress)
	_profession_progress_label = Label.new()
	_profession_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_profession_progress_label.add_theme_color_override("font_color", Color("#b8d0d2"))
	details.add_child(_profession_progress_label)
	details.add_child(HSeparator.new())
	_profession_details = RichTextLabel.new()
	_profession_details.bbcode_enabled = true
	_profession_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_profession_details.add_theme_font_size_override("normal_font_size", 14)
	details.add_child(_profession_details)


func _refresh_character() -> void:
	if not is_instance_valid(_character_summary):
		return
	var display_class := str(CLASS_NAMES.get(GameState.player_class, GameState.player_class.capitalize()))
	var specialization_name := str(SPECIALIZATION_NAMES.get(GameState.specialization, GameState.specialization.capitalize()))
	var lines := PackedStringArray([
		"[font_size=26][color=#f4d67b]Purrian %s[/color][/font_size]" % display_class,
		"[color=#75c7b2]%s[/color]" % specialization_name,
		"",
		"[b]Level[/b]  %d     [b]Experience[/b]  %d / %d     [b]Gold[/b]  %d" % [GameState.level, GameState.xp, GameState.xp_required(), GameState.gold],
	])
	if is_instance_valid(player) and player.has_method("get_runtime_stat_snapshot"):
		var runtime: Dictionary = player.call("get_runtime_stat_snapshot")
		lines.append("[b]Damage[/b]  %.1f     [b]Armor[/b]  %.1f     [b]Move Speed[/b]  %.2f" % [
			float(runtime.get("effective_damage", runtime.get("damage", 0.0))),
			float(runtime.get("armor", 0.0)),
			float(runtime.get("move_speed", 0.0)),
		])
		lines.append("[b]Class Power[/b]  %.1f     [b]Weapon Mastery[/b]  +%.2f%% damage" % [
			float(runtime.get("class_power", 0.0)),
			float(runtime.get("weapon_mastery_damage_percent", 0.0)),
		])
	lines.append("")
	lines.append("[color=#8db4b9]Use equipment to shape your combat stats. Agility still improves movement even when it is not your class's primary attribute.[/color]")
	_character_summary.text = "\n".join(lines)


func _refresh_profession_buttons() -> void:
	if not is_instance_valid(profession_system):
		return
	for profession_id in profession_system.get_profession_ids():
		var button := _profession_buttons.get(profession_id) as Button
		if not is_instance_valid(button):
			continue
		var snapshot: Dictionary = profession_system.get_profession(profession_id)
		var level: int = int(profession_system.get_level(profession_id))
		button.text = "[%s]  %s\n        %s  ·  Skill %d / %d" % [
			str(PROFESSION_BADGES.get(profession_id, "PRO")),
			Text.get_text(str(snapshot.get("name_key", "")), profession_id.capitalize()),
			Text.get_text("profession.category.%s" % str(snapshot.get("category", "gathering"))),
			level,
			int(snapshot.get("max_level", 100)),
		]
		button.disabled = profession_id == _selected_profession


func _refresh_profession_details() -> void:
	if not is_instance_valid(_profession_details) or not is_instance_valid(profession_system):
		return
	var snapshot: Dictionary = get_selected_profession_snapshot()
	if snapshot.is_empty():
		return
	_profession_title.text = str(snapshot.display_name).to_upper()
	var rank: Dictionary = snapshot.get("rank", {})
	_profession_role.text = "%s  -  %s  -  %s" % [
		str(snapshot.display_role).to_upper(),
		Text.get_text(str(rank.get("name_key", ""))).to_upper(),
		Text.get_text("ui.professions.available"),
	]
	_profession_description.text = str(snapshot.description)
	var level := int(snapshot.level)
	var xp := int(snapshot.xp)
	var xp_to_next := int(snapshot.xp_to_next)
	_profession_progress.max_value = maxf(1.0, float(xp_to_next))
	_profession_progress.value = minf(float(xp), _profession_progress.max_value)
	_profession_progress_label.text = "Skill %d / %d   -   %s" % [
		level,
		int(snapshot.max_level),
		"MAXIMUM RANK" if xp_to_next <= 0 else "%d / %d XP" % [xp, xp_to_next],
	]
	var known_actions := PackedStringArray()
	var known_recipes := PackedStringArray()
	var upcoming := PackedStringArray()
	for unlock_value in snapshot.future_unlocks:
		var unlock: Dictionary = unlock_value
		var line := "%s  (skill %d)" % [Text.get_text(str(unlock.get("name_key", "")), str(unlock.get("id", "Unknown")).replace("_", " ").capitalize()), int(unlock.get("required_level", 1))]
		if int(unlock.get("required_level", 1)) <= level:
			if str(unlock.get("kind", "")) == "action":
				known_actions.append(line)
			elif str(unlock.get("catalog_source", "prototype")) == "database" and profession_system.knows_recipe(_selected_profession, str(unlock.get("id", ""))):
				known_recipes.append(line)
			elif upcoming.size() < 4:
				upcoming.append("%s  (recipe plan)" % line)
		elif upcoming.size() < 4:
			upcoming.append(line)
	var lines := PackedStringArray(["[b][color=#f4d67b]%s[/color][/b]" % Text.get_text("ui.professions.known_actions")])
	lines.append("\n".join(known_actions) if not known_actions.is_empty() else Text.get_text("ui.professions.none_actions"))
	lines.append("")
	lines.append("[b][color=#f4d67b]%s[/color][/b]" % Text.get_text("ui.professions.known_recipes"))
	lines.append("\n".join(known_recipes) if not known_recipes.is_empty() else Text.get_text("ui.professions.none_recipes"))
	lines.append("[color=#8db4b9]%s[/color]" % Text.get_text("ui.professions.station_note"))
	lines.append("")
	lines.append("[b][color=#75c7b2]%s[/color][/b]" % Text.get_text("ui.professions.next_unlocks"))
	lines.append("\n".join(upcoming) if not upcoming.is_empty() else Text.get_text("ui.professions.none_future"))
	_profession_details.text = "\n".join(lines)


func _tab_button(label: String) -> Button:
	var button := Button.new()
	button.text = label.to_upper()
	button.custom_minimum_size = Vector2(132, 40)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_stylebox_override("normal", _panel_style(Color("#213b3d"), Color("#49686a"), 1, 2))
	button.add_theme_stylebox_override("hover", _panel_style(Color("#2e4b4c"), Color("#d2b45d"), 2, 2))
	button.add_theme_stylebox_override("disabled", _panel_style(Color("#41504a"), Color("#f4d67b"), 2, 2))
	return button


func _panel_style(background: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style


func _on_profession_changed(_profession_id: String, _amount: int, _state: Dictionary) -> void:
	refresh()


func _on_profession_level_changed(_profession_id: String, _old_level: int, _new_level: int) -> void:
	refresh()
