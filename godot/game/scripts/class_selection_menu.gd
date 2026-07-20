extends CanvasLayer

signal selection_requested(class_id: String, specialization_id: String)
signal closed

const CLASS_ORDER: PackedStringArray = ["warrior", "shaman", "vulpin"]
const CLASSES := {
	"warrior": {
		"name": "Warrior",
		"resource": "Stamina",
		"description": "A durable melee fighter who relies on swords, momentum and stamina.",
		"specializations": [
			{"id": "warrior_blademaster", "name": "Weapon Master", "description": "Weapon styles, guard breaks and adaptable close combat."},
			{"id": "warrior_guardian", "name": "Berserker", "description": "Aggression, Rage and health costs that can never kill the user."},
		],
	},
	"vulpin": {
		"name": "Vulpin",
		"resource": "Cunning",
		"description": "A cunning fox skirmisher. Ranged shots build Cunning only from 6 m or farther.",
		"specializations": [
			{"id": "vulpin_trickster", "name": "Trickster", "description": "Traps, decoys and control (prototype)."},
			{"id": "vulpin_longshot", "name": "Longshot", "description": "Long range and executions (prototype)."},
		],
	},
	"shaman": {
		"name": "Shaman",
		"resource": "Spirit",
		"description": "A magical wanderer who combines ranged attacks, healing and storms.",
		"specializations": [
			{"id": "shaman_spirit_caller", "name": "Spirit Shaman", "description": "Offensive spirit magic, totems and large recovery pulses."},
			{"id": "shaman_storm_weaver", "name": "Elementalist", "description": "Fire, water, earth and lightning reactions."},
		],
	},
}

var _class_id := "warrior"
var _specialization_id := "warrior_blademaster"
var _root: Control
var _panel: PanelContainer
var _class_select: OptionButton
var _specialization_select: OptionButton
var _description: Label
var _specialization_description: Label
var _confirm_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	hide_menu()


func open_menu(current_class: String, current_specialization: String) -> bool:
	if not CLASSES.has(current_class):
		return false
	_class_id = current_class
	_specialization_id = current_specialization
	_sync_controls()
	_root.visible = true
	_confirm_button.grab_focus()
	return true


func hide_menu(emit_signal := false) -> void:
	if is_instance_valid(_root):
		_root.visible = false
	if emit_signal:
		closed.emit()


func is_open() -> bool:
	return is_instance_valid(_root) and _root.visible


func select_class(class_id: String) -> bool:
	if not CLASSES.has(class_id):
		return false
	_class_id = class_id
	var specializations: Array = CLASSES[class_id].specializations
	if not specializations.any(func(entry: Dictionary) -> bool: return str(entry.id) == _specialization_id):
		_specialization_id = str(specializations[0].id)
	_sync_controls()
	return true


func select_specialization(specialization_id: String) -> bool:
	for entry in CLASSES[_class_id].specializations:
		if str(entry.id) == specialization_id:
			_specialization_id = specialization_id
			_sync_controls()
			return true
	return false


func confirm_selection() -> bool:
	if not CLASSES.has(_class_id) or not select_specialization(_specialization_id):
		return false
	selection_requested.emit(_class_id, _specialization_id)
	hide_menu()
	return true


func get_selection() -> Dictionary:
	return {
		"class_id": _class_id,
		"class_name": str(CLASSES[_class_id].name),
		"resource_name": str(CLASSES[_class_id].resource),
		"specialization_id": _specialization_id,
		"specialization_name": _specialization_name(_specialization_id),
	}


func get_panel_rect() -> Rect2:
	return _panel.get_global_rect() if is_instance_valid(_panel) else Rect2()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		hide_menu(true)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		confirm_selection()
		get_viewport().set_input_as_handled()


func _sync_controls() -> void:
	if not is_instance_valid(_class_select):
		return
	_class_select.select(CLASS_ORDER.find(_class_id))
	_specialization_select.clear()
	var selected_index := 0
	var entries: Array = CLASSES[_class_id].specializations
	for index in range(entries.size()):
		var entry: Dictionary = entries[index]
		_specialization_select.add_item(str(entry.name))
		_specialization_select.set_item_metadata(index, str(entry.id))
		if str(entry.id) == _specialization_id:
			selected_index = index
	_specialization_select.select(selected_index)
	_specialization_id = str(_specialization_select.get_item_metadata(selected_index))
	_description.text = "%s\nResource: %s" % [str(CLASSES[_class_id].description), str(CLASSES[_class_id].resource)]
	_specialization_description.text = _specialization_description_for(_specialization_id)


func _specialization_name(specialization_id: String) -> String:
	for entry in CLASSES[_class_id].specializations:
		if str(entry.id) == specialization_id:
			return str(entry.name)
	return specialization_id


func _specialization_description_for(specialization_id: String) -> String:
	for entry in CLASSES[_class_id].specializations:
		if str(entry.id) == specialization_id:
			return str(entry.description)
	return ""


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "ClassSelectionRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.07, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	_panel = PanelContainer.new()
	_panel.name = "ClassSelectionPanel"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.position = Vector2(-390, -255)
	_panel.size = Vector2(780, 510)
	_panel.custom_minimum_size = Vector2(780, 510)
	_root.add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var title := Label.new()
	title.text = "CHARACTER PATH"
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	var hint := Label.new()
	hint.text = "Your choice is saved. Press C to revisit this prototype screen."
	hint.add_theme_color_override("font_color", Color("#9fb7bf"))
	column.add_child(hint)
	column.add_child(HSeparator.new())
	var class_label := Label.new()
	class_label.text = "Class"
	class_label.add_theme_font_size_override("font_size", 18)
	column.add_child(class_label)
	_class_select = OptionButton.new()
	for class_id in CLASS_ORDER:
		_class_select.add_item(str(CLASSES[class_id].name))
		_class_select.set_item_metadata(_class_select.item_count - 1, class_id)
	_class_select.item_selected.connect(_on_class_selected)
	column.add_child(_class_select)
	_description = Label.new()
	_description.custom_minimum_size = Vector2(700, 74)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.add_theme_font_size_override("font_size", 16)
	column.add_child(_description)
	var specialization_label := Label.new()
	specialization_label.text = "Specialization"
	specialization_label.add_theme_font_size_override("font_size", 18)
	column.add_child(specialization_label)
	_specialization_select = OptionButton.new()
	_specialization_select.item_selected.connect(_on_specialization_selected)
	column.add_child(_specialization_select)
	_specialization_description = Label.new()
	_specialization_description.custom_minimum_size = Vector2(700, 52)
	_specialization_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_specialization_description.add_theme_color_override("font_color", Color("#b8f0d0"))
	column.add_child(_specialization_description)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	var close_button := Button.new()
	close_button.text = "Cancel [Esc]"
	close_button.pressed.connect(func() -> void: hide_menu(true))
	buttons.add_child(close_button)
	_confirm_button = Button.new()
	_confirm_button.text = "Choose Path [Enter]"
	_confirm_button.custom_minimum_size = Vector2(235, 48)
	_confirm_button.pressed.connect(confirm_selection)
	buttons.add_child(_confirm_button)
	_sync_controls()


func _on_class_selected(index: int) -> void:
	select_class(str(_class_select.get_item_metadata(index)))


func _on_specialization_selected(index: int) -> void:
	_specialization_id = str(_specialization_select.get_item_metadata(index))
	_specialization_description.text = _specialization_description_for(_specialization_id)
