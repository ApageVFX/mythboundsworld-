class_name VillageServiceMenu
extends CanvasLayer

## Read-only presentation of a service provider. The game controller owns the
## transaction and calls refresh() after VillageServiceSystem.execute().

signal service_action_requested(npc_id: String, service_id: String, offer_id: String)
signal trainer_requested(npc_id: String, specialization_id: String)
signal forge_requested(linked_station_id: String)
signal closed

const PANEL_SIZE := Vector2(860.0, 560.0)

var _service_system: VillageServiceSystem
var _player_state: Node
var _provider: Dictionary = {}
var _entries: Array[Dictionary] = []
var _selected_index := -1

var _screen: Control
var _title: Label
var _subtitle: Label
var _gold_label: Label
var _offer_list: ItemList
var _details: RichTextLabel
var _status: Label
var _action_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 55
	_build_ui()
	_screen.visible = false
	set_process_unhandled_key_input(true)


func bind(service_system: VillageServiceSystem, player_state: Node) -> void:
	_service_system = service_system
	_player_state = player_state
	if is_node_ready() and is_open():
		refresh()


func open_for_provider(provider: Dictionary) -> bool:
	if _service_system == null or _player_state == null or str(provider.get("stable_id", "")).is_empty():
		return false
	_provider = provider.duplicate(true)
	if not is_node_ready():
		await ready
	_screen.visible = true
	refresh()
	_offer_list.grab_focus()
	return true


func close_menu() -> void:
	if not is_open():
		return
	_screen.visible = false
	closed.emit()


func is_open() -> bool:
	return is_instance_valid(_screen) and _screen.visible


func refresh() -> void:
	if not is_node_ready() or _service_system == null or _player_state == null:
		return
	var preferred_id := str(get_selected_entry().get("id", ""))
	_entries = _service_system.get_catalog(_provider, _player_state)
	_title.text = str(_provider.get("display_name", "Village Service"))
	_subtitle.text = _role_description(str(_provider.get("role_id", "merchant")))
	_gold_label.text = "Gold: %d" % _state_gold()
	_offer_list.clear()
	_selected_index = -1
	for index in range(_entries.size()):
		var entry: Dictionary = _entries[index]
		var marker := "✓" if bool(entry.get("available", false)) else "•"
		_offer_list.add_item("%s  %s" % [marker, str(entry.get("display_name", "Service"))])
		_offer_list.set_item_metadata(index, str(entry.get("id", "")))
		if str(entry.get("id", "")) == preferred_id:
			_selected_index = index
	if _selected_index < 0 and not _entries.is_empty():
		_selected_index = 0
	if _selected_index >= 0:
		_offer_list.select(_selected_index)
	_refresh_details()


func get_entries() -> Array[Dictionary]:
	return _entries.duplicate(true)


func get_selected_entry() -> Dictionary:
	if _selected_index < 0 or _selected_index >= _entries.size():
		return {}
	return _entries[_selected_index].duplicate(true)


func select_offer(offer_id: String) -> bool:
	for index in range(_entries.size()):
		if str(_entries[index].get("id", "")) != offer_id:
			continue
		_selected_index = index
		_offer_list.select(index)
		_offer_list.ensure_current_is_visible()
		_refresh_details()
		return true
	return false


func request_selected_action() -> bool:
	var entry := get_selected_entry()
	if entry.is_empty() or not bool(entry.get("available", false)):
		return false
	var npc_id := str(_provider.get("stable_id", ""))
	var service_id := str(entry.get("service_id", ""))
	var offer_id := str(entry.get("id", ""))
	if service_id == VillageServiceSystem.BLACKSMITH_LINK:
		forge_requested.emit(str(_provider.get("linked_station_id", "")))
		return true
	if service_id == VillageServiceSystem.SPECIALIZATION_RETRAINING:
		trainer_requested.emit(npc_id, str(entry.get("specialization_id", "")))
	service_action_requested.emit(npc_id, service_id, offer_id)
	return true


func get_panel_rect() -> Rect2:
	var panel := _screen.get_node_or_null("Center/Panel") as Control if is_instance_valid(_screen) else null
	return panel.get_global_rect() if panel != null else Rect2()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_open() or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		request_selected_action()
		get_viewport().set_input_as_handled()


func _refresh_details() -> void:
	var entry := get_selected_entry()
	if entry.is_empty():
		_details.text = "[color=#9fb0b5]This villager has no services available right now.[/color]"
		_status.text = ""
		_action_button.disabled = true
		_action_button.text = "Unavailable"
		return
	var service_id := str(entry.get("service_id", ""))
	var lines := PackedStringArray()
	lines.append("[font_size=24][color=#f4d67b]%s[/color][/font_size]" % str(entry.get("display_name", "Service")))
	var description := str(entry.get("description", ""))
	if description.is_empty():
		description = _service_description(service_id)
	lines.append(description)
	var price := int(entry.get("price", 0))
	if price > 0:
		lines.append("[color=#f0ca72]Price: %d gold[/color]" % price)
	if service_id == VillageServiceSystem.BLACKSMITH_LINK:
		lines.append("[color=#75c7b2]The blacksmith does not craft remotely. Walk to the linked anvil to use your known plans.[/color]")
	_details.text = "\n\n".join(lines)
	var reason := str(entry.get("reason", "invalid_offer"))
	var available := bool(entry.get("available", false))
	_status.text = "Ready" if available else _reason_text(reason)
	_status.add_theme_color_override("font_color", Color("75c7b2") if available else Color("dc8c78"))
	_action_button.disabled = not available
	match service_id:
		VillageServiceSystem.SPECIALIZATION_RETRAINING: _action_button.text = "Retrain Specialization"
		VillageServiceSystem.RECIPE_MERCHANT: _action_button.text = "Learn Recipe"
		VillageServiceSystem.GENERAL_MERCHANT: _action_button.text = "Buy Item"
		VillageServiceSystem.BLACKSMITH_LINK: _action_button.text = "Use Nearby Anvil"
		_: _action_button.text = "Confirm"


func _build_ui() -> void:
	_screen = Control.new()
	_screen.name = "VillageServiceScreen"
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)

	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.045, 0.052, 0.88)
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
	style.border_color = Color("5f9b91")
	style.set_border_width_all(2)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 12)
	panel.add_child(main)

	var header := HBoxContainer.new()
	main.add_child(header)
	var headings := VBoxContainer.new()
	headings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(headings)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 29)
	_title.add_theme_color_override("font_color", Color("f4d67b"))
	headings.add_child(_title)
	_subtitle = Label.new()
	_subtitle.add_theme_color_override("font_color", Color("9fbcc1"))
	headings.add_child(_subtitle)
	_gold_label = Label.new()
	_gold_label.add_theme_font_size_override("font_size", 19)
	_gold_label.add_theme_color_override("font_color", Color("f0ca72"))
	header.add_child(_gold_label)

	var separator := HSeparator.new()
	main.add_child(separator)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	main.add_child(body)
	_offer_list = ItemList.new()
	_offer_list.custom_minimum_size = Vector2(330, 360)
	_offer_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_offer_list.add_theme_font_size_override("font_size", 16)
	_offer_list.item_selected.connect(func(index: int) -> void:
		_selected_index = index
		_refresh_details()
	)
	_offer_list.item_activated.connect(func(_index: int) -> void: request_selected_action())
	body.add_child(_offer_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	_details = RichTextLabel.new()
	_details.bbcode_enabled = true
	_details.fit_content = false
	_details.scroll_active = true
	_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details.add_theme_font_size_override("normal_font_size", 17)
	right.add_child(_details)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 16)
	right.add_child(_status)
	_action_button = Button.new()
	_action_button.custom_minimum_size = Vector2(0, 48)
	_action_button.add_theme_font_size_override("font_size", 17)
	_action_button.pressed.connect(request_selected_action)
	right.add_child(_action_button)

	var hint := Label.new()
	hint.text = "Mouse / arrows: select   •   Enter: confirm   •   Esc: close"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color("809ca2"))
	main.add_child(hint)


func _role_description(role_id: String) -> String:
	match role_id:
		"trainer": return "Specialization Trainer — retraining stays within your current class."
		"blacksmith": return "Blacksmith — buy plans here, then craft at the nearby anvil."
		"recipe_merchant": return "Recipe Merchant — learn permanent crafting knowledge."
		_: return "Village Merchant — supplies for the road ahead."


func _service_description(service_id: String) -> String:
	match service_id:
		VillageServiceSystem.SPECIALIZATION_RETRAINING: return "Change specialization within your current class. This does not pretend to reset talent points."
		VillageServiceSystem.RECIPE_MERCHANT: return "Learn this recipe permanently. You still need its profession, ingredients and matching station."
		VillageServiceSystem.GENERAL_MERCHANT: return "Purchase this item directly into your inventory."
		VillageServiceSystem.BLACKSMITH_LINK: return "The linked anvil opens the existing Blacksmithing crafting screen."
	return "Village service."


func _reason_text(reason: String) -> String:
	match reason:
		"already_selected": return "This specialization is already active."
		"already_known": return "This recipe is already known."
		"insufficient_gold": return "Not enough gold."
		"player_level_too_low": return "Your character level is too low."
		"profession_level_too_low": return "Your profession level is too low."
		"provider_disabled": return "This service is currently unavailable."
		"missing_linked_station": return "No anvil is linked to this blacksmith."
		"recipe_not_learned": return "This recipe has not been learned."
	return reason.replace("_", " ").capitalize()


func _state_gold() -> int:
	if _player_state == null:
		return 0
	for property in _player_state.get_property_list():
		if str(property.get("name", "")) == "gold":
			return int(_player_state.get("gold"))
	return 0
