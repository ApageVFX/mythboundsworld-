class_name CampMenu
extends CanvasLayer

## Compact, original voxel-adventure camp screen. It is a presentation layer:
## placement and inventory mutation stay inside CampPlacementSystem.

signal selection_changed(camp_type: String)
signal preview_requested(camp_type: String)
signal preview_cancel_requested
signal placement_requested(camp_type: String)
signal closed

const PANEL_SIZE := Vector2(700.0, 520.0)
const ITEM_NAMES := {
	"campfire_kit": "Campfire Kit",
	"travel_bedroll": "Travel Bedroll",
	"trail_tent": "Trail Tent",
}

var _placement_system: CampPlacementSystem
var _inventory: Dictionary = {}
var _entries: Array[Dictionary] = []
var _selected_index := -1
var _preview_mode := false
var _world_preview_hidden := false
var _preview_check: Dictionary = {}

var _screen: Control
var _object_list: ItemList
var _name_label: Label
var _description: RichTextLabel
var _cost_label: Label
var _status_label: Label
var _primary_button: Button
var _cancel_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 56
	set_process(false)
	_build_ui()
	_screen.visible = false
	set_process_unhandled_key_input(true)


func bind(placement_system: CampPlacementSystem, inventory: Dictionary) -> void:
	_placement_system = placement_system
	_inventory = inventory
	if is_node_ready() and is_open():
		refresh()


func set_inventory(inventory: Dictionary) -> void:
	_inventory = inventory
	if is_node_ready() and is_open():
		refresh()


func open_menu(preferred_type: String = "") -> bool:
	if _placement_system == null:
		return false
	if not is_node_ready():
		await ready
	_screen.visible = true
	_preview_mode = _placement_system.is_preview_active()
	_preview_check = _placement_system.get_preview_check()
	var initial_type := preferred_type
	if initial_type.is_empty():
		initial_type = _placement_system.get_preview_type() if _preview_mode else "campfire"
	refresh(initial_type)
	_object_list.grab_focus()
	return true


func close_menu() -> void:
	if not is_open():
		return
	if _preview_mode:
		preview_cancel_requested.emit()
		_preview_mode = false
		_preview_check.clear()
	_screen.visible = false
	_world_preview_hidden = false
	closed.emit()


func is_open() -> bool:
	return is_instance_valid(_screen) and (_screen.visible or _world_preview_hidden)


func enter_world_preview() -> bool:
	if not _preview_mode or not is_instance_valid(_screen):
		return false
	_world_preview_hidden = true
	_screen.visible = false
	return true


func return_from_world_preview() -> bool:
	if not _world_preview_hidden or not is_instance_valid(_screen):
		return false
	_world_preview_hidden = false
	_screen.visible = true
	_object_list.grab_focus()
	return true


func dismiss_after_placement() -> void:
	_preview_mode = false
	_preview_check.clear()
	_world_preview_hidden = false
	if is_instance_valid(_screen):
		_screen.visible = false
	closed.emit()


func refresh(preferred_type: String = "") -> void:
	if not is_node_ready() or _placement_system == null:
		return
	var selected_type := preferred_type if not preferred_type.is_empty() else str(get_selected_entry().get("camp_type", ""))
	_entries.clear()
	for camp_type in _placement_system.get_camp_types():
		_entries.append(_placement_system.get_type_summary(camp_type, _inventory))
	_object_list.clear()
	_selected_index = -1
	for index in range(_entries.size()):
		var entry: Dictionary = _entries[index]
		var marker := "ACTIVE" if bool(entry.active) else ("READY" if bool(entry.has_cost) else "NEEDS ITEMS")
		_object_list.add_item("%s   %s" % [marker, str(entry.display_name)])
		_object_list.set_item_metadata(index, str(entry.camp_type))
		if str(entry.camp_type) == selected_type:
			_selected_index = index
	if _selected_index < 0 and not _entries.is_empty():
		_selected_index = 0
	if _selected_index >= 0:
		_object_list.select(_selected_index)
	_refresh_details()


func get_entries() -> Array[Dictionary]:
	return _entries.duplicate(true)


func get_selected_entry() -> Dictionary:
	if _selected_index < 0 or _selected_index >= _entries.size():
		return {}
	return _entries[_selected_index].duplicate(true)


func get_selected_type() -> String:
	return str(get_selected_entry().get("camp_type", ""))


func select_type(camp_type: String) -> bool:
	if _preview_mode and camp_type != get_selected_type():
		return false
	for index in range(_entries.size()):
		if str(_entries[index].camp_type) != camp_type:
			continue
		_selected_index = index
		_object_list.select(index)
		_object_list.ensure_current_is_visible()
		_refresh_details()
		selection_changed.emit(camp_type)
		return true
	return false


func request_primary_action() -> bool:
	var entry := get_selected_entry()
	if entry.is_empty():
		return false
	var camp_type := str(entry.camp_type)
	if _preview_mode:
		if not bool(_preview_check.get("success", false)):
			return false
		placement_requested.emit(camp_type)
		return true
	if bool(entry.active) or not bool(entry.has_cost):
		return false
	_preview_mode = true
	_preview_check = {"success": false, "reason": "preview_waiting", "camp_type": camp_type}
	preview_requested.emit(camp_type)
	_refresh_details()
	return true


func cancel_preview() -> bool:
	if not _preview_mode:
		return false
	_preview_mode = false
	_preview_check.clear()
	preview_cancel_requested.emit()
	_refresh_details()
	return true


func set_preview_feedback(check: Dictionary) -> void:
	if not _preview_mode:
		return
	_preview_check = check.duplicate(true)
	_refresh_details()


func finish_placement(success: bool) -> void:
	if success:
		_preview_mode = false
		_preview_check.clear()
	refresh()


func is_preview_mode() -> bool:
	return _preview_mode


func get_panel_rect() -> Rect2:
	var panel := _screen.get_node_or_null("Center/Panel") as Control if is_instance_valid(_screen) else null
	return panel.get_global_rect() if panel != null else Rect2()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_open() or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("camp_menu"):
		if not cancel_preview():
			close_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		if not cancel_preview():
			close_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		request_primary_action()
		get_viewport().set_input_as_handled()


func _refresh_details() -> void:
	var entry := get_selected_entry()
	if entry.is_empty():
		_name_label.text = "No camp objects"
		_description.text = ""
		_cost_label.text = ""
		_status_label.text = ""
		_primary_button.disabled = true
		_cancel_button.visible = false
		return
	_name_label.text = str(entry.display_name).to_upper()
	_description.text = "[color=#b9d4d0]%s[/color]" % str(entry.description)
	_cost_label.text = "Cost: %s" % _cost_text(entry.costs)
	_cancel_button.visible = _preview_mode
	if _preview_mode:
		var reason := str(_preview_check.get("reason", "preview_waiting"))
		var ready := bool(_preview_check.get("success", false))
		_status_label.text = "Valid ground — ready to place" if ready else _reason_text(reason)
		_status_label.add_theme_color_override("font_color", Color("75d0a5") if ready else Color("e49b7d"))
		_primary_button.text = "PLACE HERE"
		_primary_button.disabled = not ready
	elif bool(entry.active):
		_status_label.text = "One %s is already active." % str(entry.display_name).to_lower()
		_status_label.add_theme_color_override("font_color", Color("8eb4ba"))
		_primary_button.text = "ALREADY ACTIVE"
		_primary_button.disabled = true
	elif not bool(entry.has_cost):
		_status_label.text = _missing_text(entry.missing)
		_status_label.add_theme_color_override("font_color", Color("e49b7d"))
		_primary_button.text = "MISSING ITEMS"
		_primary_button.disabled = true
	else:
		_status_label.text = "Choose a nearby patch of clear, level ground."
		_status_label.add_theme_color_override("font_color", Color("8eb4ba"))
		_primary_button.text = "START PLACEMENT"
		_primary_button.disabled = false


func _build_ui() -> void:
	_screen = Control.new()
	_screen.name = "CampMenuScreen"
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)

	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.045, 0.052, 0.84)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_screen.add_child(shade)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = PANEL_SIZE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("10252a")
	style.border_color = Color("6aa092")
	style.set_border_width_all(2)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 12)
	panel.add_child(main)
	var title := Label.new()
	title.text = "CAMP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("f2d487"))
	main.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Build a temporary home on safe ground"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color("92b5b8"))
	main.add_child(subtitle)
	main.add_child(HSeparator.new())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	main.add_child(body)
	_object_list = ItemList.new()
	_object_list.custom_minimum_size = Vector2(275, 340)
	_object_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_object_list.add_theme_font_size_override("font_size", 16)
	_object_list.item_selected.connect(func(index: int) -> void:
		if _preview_mode:
			_object_list.select(_selected_index)
			return
		_selected_index = index
		_refresh_details()
		selection_changed.emit(get_selected_type())
	)
	_object_list.item_activated.connect(func(_index: int) -> void: request_primary_action())
	body.add_child(_object_list)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 10)
	body.add_child(details)
	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 23)
	_name_label.add_theme_color_override("font_color", Color("f2d487"))
	details.add_child(_name_label)
	_description = RichTextLabel.new()
	_description.bbcode_enabled = true
	_description.fit_content = false
	_description.custom_minimum_size = Vector2(0, 105)
	_description.add_theme_font_size_override("normal_font_size", 16)
	details.add_child(_description)
	_cost_label = Label.new()
	_cost_label.add_theme_font_size_override("font_size", 17)
	_cost_label.add_theme_color_override("font_color", Color("d8c586"))
	details.add_child(_cost_label)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size = Vector2(0, 54)
	details.add_child(_status_label)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(spacer)
	_primary_button = Button.new()
	_primary_button.custom_minimum_size = Vector2(0, 46)
	_primary_button.add_theme_font_size_override("font_size", 17)
	_primary_button.pressed.connect(request_primary_action)
	details.add_child(_primary_button)
	_cancel_button = Button.new()
	_cancel_button.text = "CANCEL PREVIEW"
	_cancel_button.custom_minimum_size = Vector2(0, 38)
	_cancel_button.pressed.connect(cancel_preview)
	details.add_child(_cancel_button)

	var hint := Label.new()
	hint.text = "Arrows / mouse: choose   •   Enter: place   •   Esc: cancel or close"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color("78989d"))
	main.add_child(hint)


func _cost_text(costs: Dictionary) -> String:
	if costs.is_empty():
		return "Free"
	var parts := PackedStringArray()
	var ids: Array = costs.keys()
	ids.sort()
	for value in ids:
		var item_id := str(value)
		parts.append("%s ×%d" % [str(ITEM_NAMES.get(item_id, item_id.replace("_", " ").capitalize())), int(costs[item_id])])
	return ", ".join(parts)


func _missing_text(missing: Array) -> String:
	var parts := PackedStringArray()
	for value in missing:
		if not value is Dictionary:
			continue
		var item_id := str(value.get("item_id", "item"))
		parts.append("%s %d/%d" % [str(ITEM_NAMES.get(item_id, item_id.capitalize())), int(value.get("available", 0)), int(value.get("required", 0))])
	return "Missing: %s" % ", ".join(parts)


func _reason_text(reason: String) -> String:
	match reason:
		"preview_waiting": return "Aim at nearby ground to preview placement."
		"invalid_surface": return "Aim at solid terrain."
		"invalid_terrain": return "This terrain cannot support a camp."
		"space_blocked": return "Clear the space before placing this object."
		"too_close": return "Move the preview farther from your character."
		"too_far": return "The preview is too far away."
		"slope_too_steep": return "Find flatter ground."
		"missing_items": return "Required camp items are missing."
		"type_already_active": return "Only one object of this type can be active."
	return reason.replace("_", " ").capitalize()
