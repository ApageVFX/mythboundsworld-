class_name EquipmentMenu
extends CanvasLayer

const Text = preload("res://scripts/localization/game_text.gd")

signal equip_requested(item_id: String, slot_id: String)
signal unequip_requested(slot_id: String)
signal closed

const PANEL_SIZE := Vector2(1200.0, 670.0)
const SLOT_ORDER := ["head", "amulet", "weapon", "chest", "off_hand", "hands", "legs", "ring_1", "feet", "ring_2"]
const SLOT_LABELS := {
	"weapon": "Weapon",
	"off_hand": "Off Hand",
	"head": "Head",
	"chest": "Chest",
	"hands": "Hands",
	"legs": "Legs",
	"feet": "Feet",
	"amulet": "Amulet",
	"ring_1": "Ring I",
	"ring_2": "Ring II",
}
const STAT_LABELS := {
	"damage": "Damage",
	"armor": "Armor",
	"strength": "Strength",
	"agility": "Agility",
	"intellect": "Intellect",
	"stamina": "Stamina",
	"spirit": "Spirit",
	"crit_rating": "Critical Strike",
	"haste_rating": "Haste",
	"mastery_rating": "Mastery",
	"versatility_rating": "Versatility",
}
const RARITY_COLORS := {
	"common": Color("#d7e0e5"),
	"uncommon": Color("#67d978"),
	"rare": Color("#5ba8ff"),
	"epic": Color("#c477ff"),
	"legendary": Color("#ffb34f"),
}

var player: Node3D
var _screen: Control
var _panel: PanelContainer
var _slot_buttons: Dictionary = {}
var _item_list: ItemList
var _detail_label: RichTextLabel
var _stats_label: RichTextLabel
var _equip_button: Button
var _unequip_button: Button
var _slot_title: Label
var _preview_viewport: SubViewport
var _preview_subject: Node3D
var _selected_slot := "weapon"
var _selected_item_id := ""
var _visible_item_ids := PackedStringArray()


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not GameState.state_changed.is_connected(_on_state_changed):
		GameState.state_changed.connect(_on_state_changed)
	set_process_input(true)


func bind_player(target: Node3D) -> void:
	player = target
	if is_node_ready() and is_open():
		refresh()


func open_menu() -> bool:
	if not is_node_ready():
		await ready
	if is_open():
		return false
	if not is_instance_valid(_screen):
		_build_ui()
	_screen.visible = true
	refresh()
	var selected_button := _slot_buttons.get(_selected_slot) as Button
	if is_instance_valid(selected_button):
		selected_button.grab_focus()
	return true


func close_menu() -> void:
	if not is_open():
		return
	_screen.visible = false
	closed.emit()
	_screen.queue_free()
	_screen = null
	_panel = null
	_slot_buttons.clear()
	_item_list = null
	_detail_label = null
	_stats_label = null
	_equip_button = null
	_unequip_button = null
	_slot_title = null
	_preview_viewport = null
	_preview_subject = null


func is_open() -> bool:
	return is_instance_valid(_screen) and _screen.visible


func refresh() -> void:
	if not is_node_ready() or not is_open():
		return
	_refresh_slots()
	_rebuild_item_list()
	_refresh_details()
	_refresh_runtime_stats()
	_refresh_preview()


func select_slot(slot_id: String) -> bool:
	if slot_id not in GameState.EQUIPMENT_SLOTS:
		return false
	_selected_slot = slot_id
	_selected_item_id = ""
	_refresh_slots()
	_rebuild_item_list()
	_refresh_details()
	return true


func select_item(item_id: String) -> bool:
	var index := _visible_item_ids.find(item_id)
	if index < 0:
		return false
	_selected_item_id = item_id
	_item_list.select(index)
	_item_list.ensure_current_is_visible()
	_refresh_details()
	return true


func request_selected_equip() -> bool:
	if _selected_item_id.is_empty() or not GameState.can_equip_item_in_slot(_selected_item_id, _selected_slot):
		return false
	equip_requested.emit(_selected_item_id, _selected_slot)
	return true


func request_selected_unequip() -> bool:
	if str(GameState.equipped.get(_selected_slot, "")).is_empty():
		return false
	unequip_requested.emit(_selected_slot)
	return true


func get_selected_slot() -> String:
	return _selected_slot


func get_visible_item_ids() -> PackedStringArray:
	return _visible_item_ids.duplicate()


func get_selected_comparison() -> Dictionary:
	var candidate: Dictionary = KostkaDB.get_entry("items", _selected_item_id) if not _selected_item_id.is_empty() else {}
	var current_id := str(GameState.equipped.get(_selected_slot, ""))
	var current: Dictionary = KostkaDB.get_entry("items", current_id) if not current_id.is_empty() else {}
	var deltas := {}
	for stat_id in STAT_LABELS:
		var delta := float(candidate.get(stat_id, 0.0)) - float(current.get(stat_id, 0.0))
		if not is_zero_approx(delta):
			deltas[stat_id] = delta
	return {
		"slot_id": _selected_slot,
		"candidate_id": _selected_item_id,
		"current_id": current_id,
		"deltas": deltas,
	}


func get_panel_rect() -> Rect2:
	return _panel.get_global_rect() if is_instance_valid(_panel) else Rect2()


func get_preview_node_count() -> int:
	return _count_descendants(_preview_subject) if is_instance_valid(_preview_subject) else 0


func rotate_preview(direction: float) -> void:
	if is_instance_valid(_preview_subject):
		_preview_subject.rotation.y += deg_to_rad(18.0) * direction


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var is_tab: bool = event.keycode == KEY_TAB or event.physical_keycode == KEY_TAB
	if event.is_action_pressed("ui_cancel") or (event.is_action_pressed("inventory") and not is_tab):
		close_menu()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_DELETE or event.keycode == KEY_BACKSPACE:
		request_selected_unequip()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_screen = Control.new()
	_screen.name = "EquipmentScreen"
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_screen)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.035, 0.05, 0.9)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)
	_panel = PanelContainer.new()
	_panel.name = "EquipmentPanel"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.position = -PANEL_SIZE * 0.5
	_panel.size = PANEL_SIZE
	_panel.custom_minimum_size = PANEL_SIZE
	_screen.add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_panel.add_child(margin)
	var main_column := VBoxContainer.new()
	main_column.add_theme_constant_override("separation", 10)
	margin.add_child(main_column)
	var header := HBoxContainer.new()
	main_column.add_child(header)
	var title := Label.new()
	title.text = "CHARACTER EQUIPMENT"
	title.add_theme_font_size_override("font_size", 25)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var hint := Label.new()
	hint.text = "I / Esc: close   ·   Tab: focus   ·   Enter: equip   ·   Delete: unequip"
	hint.add_theme_color_override("font_color", Color("#9eb7c2"))
	header.add_child(hint)
	main_column.add_child(HSeparator.new())
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	main_column.add_child(content)
	_build_slots_column(content)
	_build_preview_column(content)
	_build_inventory_column(content)


func _build_slots_column(parent: HBoxContainer) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(315, 0)
	column.add_theme_constant_override("separation", 8)
	parent.add_child(column)
	var title := Label.new()
	title.text = "10 EQUIPMENT SLOTS"
	title.add_theme_font_size_override("font_size", 18)
	column.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for slot_id in SLOT_ORDER:
		var button := Button.new()
		button.name = "Slot_%s" % slot_id
		button.custom_minimum_size = Vector2(150, 72)
		button.clip_text = false
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 12)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_on_slot_pressed.bind(slot_id))
		grid.add_child(button)
		_slot_buttons[slot_id] = button
	var note := Label.new()
	note.text = "Items remain in your backpack. Equipment slots only store active references, so changing gear never destroys an item."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color("#91a8b2"))
	column.add_child(note)


func _build_preview_column(parent: HBoxContainer) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(310, 0)
	column.add_theme_constant_override("separation", 7)
	parent.add_child(column)
	var title := Label.new()
	title.text = "CHARACTER PREVIEW"
	title.add_theme_font_size_override("font_size", 18)
	column.add_child(title)
	var viewport_container := SubViewportContainer.new()
	viewport_container.name = "CharacterPreview"
	viewport_container.custom_minimum_size = Vector2(310, 330)
	viewport_container.stretch = true
	viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
	column.add_child(viewport_container)
	_preview_viewport = SubViewport.new()
	_preview_viewport.size = Vector2i(310, 330)
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_preview_viewport.msaa_3d = Viewport.MSAA_2X
	viewport_container.add_child(_preview_viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#162a32")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#c6e5e8")
	environment.ambient_light_energy = 1.15
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_preview_viewport.add_child(world_environment)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.25, 4.4)
	camera.fov = 38.0
	_preview_viewport.add_child(camera)
	camera.look_at(Vector3(0.0, 1.1, 0.0))
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-32, -28, 0)
	light.light_energy = 1.25
	light.shadow_enabled = false
	_preview_viewport.add_child(light)
	var rotate_row := HBoxContainer.new()
	rotate_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(rotate_row)
	var rotate_left := Button.new()
	rotate_left.text = "◀ Rotate"
	rotate_left.pressed.connect(rotate_preview.bind(-1.0))
	rotate_row.add_child(rotate_left)
	var rotate_right := Button.new()
	rotate_right.text = "Rotate ▶"
	rotate_right.pressed.connect(rotate_preview.bind(1.0))
	rotate_row.add_child(rotate_right)
	_stats_label = RichTextLabel.new()
	_stats_label.bbcode_enabled = true
	_stats_label.fit_content = true
	_stats_label.custom_minimum_size = Vector2(310, 142)
	column.add_child(_stats_label)


func _build_inventory_column(parent: HBoxContainer) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(500, 0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 7)
	parent.add_child(column)
	_slot_title = Label.new()
	_slot_title.add_theme_font_size_override("font_size", 18)
	column.add_child(_slot_title)
	_item_list = ItemList.new()
	_item_list.name = "CompatibleItems"
	_item_list.custom_minimum_size = Vector2(500, 235)
	_item_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_item_list.item_selected.connect(_on_item_selected)
	_item_list.item_activated.connect(func(_index: int) -> void: request_selected_equip())
	column.add_child(_item_list)
	_detail_label = RichTextLabel.new()
	_detail_label.name = "ItemComparison"
	_detail_label.bbcode_enabled = true
	_detail_label.custom_minimum_size = Vector2(500, 205)
	_detail_label.fit_content = false
	column.add_child(_detail_label)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 10)
	column.add_child(actions)
	_unequip_button = Button.new()
	_unequip_button.text = "Unequip [Delete]"
	_unequip_button.custom_minimum_size = Vector2(150, 44)
	_unequip_button.pressed.connect(request_selected_unequip)
	actions.add_child(_unequip_button)
	_equip_button = Button.new()
	_equip_button.text = "Equip [Enter]"
	_equip_button.custom_minimum_size = Vector2(150, 44)
	_equip_button.pressed.connect(request_selected_equip)
	actions.add_child(_equip_button)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(120, 44)
	close_button.pressed.connect(close_menu)
	actions.add_child(close_button)


func _refresh_slots() -> void:
	for slot_id in GameState.EQUIPMENT_SLOTS:
		var button := _slot_buttons.get(slot_id) as Button
		if not is_instance_valid(button):
			continue
		var item_id := str(GameState.equipped.get(slot_id, ""))
		var item_name := "— empty —" if item_id.is_empty() else _item_display_name(item_id)
		button.text = "%s\n%s" % [str(SLOT_LABELS.get(slot_id, slot_id)), item_name]
		button.tooltip_text = "%s: %s" % [str(SLOT_LABELS.get(slot_id, slot_id)), item_name]
		button.modulate = Color("#b9f2d0") if slot_id == _selected_slot else (Color("#ffffff") if item_id.is_empty() else Color("#d5e9ff"))
	_slot_title.text = "%s — compatible backpack items" % str(SLOT_LABELS.get(_selected_slot, _selected_slot))


func _rebuild_item_list() -> void:
	var previous_id := _selected_item_id
	_visible_item_ids.clear()
	_item_list.clear()
	var entries: Array[Dictionary] = []
	for raw_item_id in GameState.inventory.keys():
		var item_id := str(raw_item_id)
		var item: Dictionary = KostkaDB.get_entry("items", item_id)
		if item.is_empty() or not GameState.can_equip_item_in_slot(item_id, _selected_slot):
			continue
		entries.append({"item_id": item_id, "item": item})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _item_display_name(str(a.item_id)) < _item_display_name(str(b.item_id))
	)
	for entry in entries:
		var item_id := str(entry.item_id)
		var item: Dictionary = entry.item
		var count := int(GameState.inventory.get(item_id, 0))
		var equipped_suffix := "  [EQUIPPED]" if str(GameState.equipped.get(_selected_slot, "")) == item_id else ""
		_item_list.add_item("%s ×%d%s" % [_item_display_name(item_id), count, equipped_suffix])
		_item_list.set_item_custom_fg_color(_item_list.item_count - 1, RARITY_COLORS.get(str(item.get("rarity", "common")), Color.WHITE))
		_visible_item_ids.append(item_id)
	if previous_id in _visible_item_ids:
		select_item(previous_id)
	elif not _visible_item_ids.is_empty():
		_selected_item_id = str(_visible_item_ids[0])
		_item_list.select(0)
	else:
		_selected_item_id = ""


func _refresh_details() -> void:
	var current_id := str(GameState.equipped.get(_selected_slot, ""))
	var current: Dictionary = KostkaDB.get_entry("items", current_id) if not current_id.is_empty() else {}
	var lines := PackedStringArray()
	if _selected_item_id.is_empty():
		lines.append("[color=#9eb7c2]No compatible item for this slot.[/color]")
	else:
		var candidate: Dictionary = KostkaDB.get_entry("items", _selected_item_id)
		var color := (RARITY_COLORS.get(str(candidate.get("rarity", "common")), Color.WHITE) as Color).to_html(false)
		lines.append("[font_size=20][color=#%s]%s[/color][/font_size]" % [color, _item_display_name(_selected_item_id)])
		lines.append("[color=#9eb7c2]%s · item level %d[/color]" % [str(candidate.get("rarity", "common")).capitalize(), int(candidate.get("item_level", 1))])
		var description := str(candidate.get("description", ""))
		if not description.is_empty():
			lines.append(description)
		lines.append("")
		lines.append("[b]Compared with: %s[/b]" % (_item_display_name(current_id) if not current.is_empty() else "empty slot"))
		var comparison := get_selected_comparison()
		var deltas: Dictionary = comparison.deltas
		var any_stats := false
		for stat_id in STAT_LABELS:
			var value := float(candidate.get(stat_id, 0.0))
			var delta := float(deltas.get(stat_id, 0.0))
			if is_zero_approx(value) and is_zero_approx(delta):
				continue
			any_stats = true
			var delta_text := ""
			if not is_zero_approx(delta):
				var delta_color := "#70df8b" if delta > 0.0 else "#ff7f7f"
				delta_text = "  [color=%s]%+.1f[/color]" % [delta_color, delta]
			lines.append("%s: %.1f%s" % [str(STAT_LABELS[stat_id]), value, delta_text])
		if not any_stats:
			lines.append("No direct stats.")
	_detail_label.text = "\n".join(lines)
	_equip_button.disabled = _selected_item_id.is_empty() or not GameState.can_equip_item_in_slot(_selected_item_id, _selected_slot) or current_id == _selected_item_id
	_unequip_button.disabled = current_id.is_empty()


func _refresh_runtime_stats() -> void:
	if not is_instance_valid(player) or not player.has_method("get_runtime_stat_snapshot"):
		_stats_label.text = "[color=#9eb7c2]Character data unavailable.[/color]"
		return
	var runtime: Dictionary = player.call("get_runtime_stat_snapshot")
	var weapon_skill: Dictionary = runtime.get("weapon_skill", {})
	var defense_skill: Dictionary = runtime.get("defense_skill", GameState.get_defense_snapshot())
	var skill_name := str(weapon_skill.get("skill_id", "none")).replace("kostury", "staves").replace("miecze", "swords").capitalize()
	_stats_label.text = "[b]ACTIVE STATS[/b]\nHealth: %.0f\nDamage: %.1f\nArmor: %.1f\nMove Speed: %.2f\nClass Power: %.1f\nWeapon Skill: %s %d (+%.2f%%)\nDefense: %d (-%.2f%% taken)" % [
		float(runtime.get("max_health", 0.0)),
		float(runtime.get("effective_damage", runtime.get("damage", 0.0))),
		float(runtime.get("armor", 0.0)),
		float(runtime.get("move_speed", 0.0)),
		float(runtime.get("class_power", 0.0)),
		skill_name,
		int(weapon_skill.get("points", 0)),
		float(weapon_skill.get("damage_percent", 0.0)),
		int(defense_skill.get("points", 1)),
		float(defense_skill.get("reduction_percent", 0.0)),
	]


func _refresh_preview() -> void:
	if is_instance_valid(_preview_subject):
		_preview_subject.get_parent().remove_child(_preview_subject)
		_preview_subject.queue_free()
		_preview_subject = null
	if not is_instance_valid(player):
		return
	_preview_subject = Node3D.new()
	_preview_subject.name = "EquipmentPreviewSubject"
	_preview_subject.position = Vector3(0.0, -0.05, 0.0)
	_preview_viewport.add_child(_preview_subject)
	for node_name in ["PurrianAvatar", "PublishedPurrianModel", "ShamanStaff", "GuardianAmulet", "EquipmentWearables"]:
		var source := player.get_node_or_null(node_name) as Node3D
		if not is_instance_valid(source) or not source.visible:
			continue
		var duplicate := source.duplicate() as Node3D
		if is_instance_valid(duplicate):
			_preview_subject.add_child(duplicate)


func _item_display_name(item_id: String) -> String:
	var item: Dictionary = KostkaDB.get_entry("items", item_id) if is_instance_valid(KostkaDB) else {}
	return Text.get_text("item.%s.name" % item_id, str(item.get("name", item_id)))


func _count_descendants(node: Node) -> int:
	if not is_instance_valid(node):
		return 0
	var result := 1
	for child in node.get_children():
		result += _count_descendants(child)
	return result


func _on_slot_pressed(slot_id: String) -> void:
	select_slot(slot_id)


func _on_item_selected(index: int) -> void:
	if index < 0 or index >= _visible_item_ids.size():
		return
	_selected_item_id = str(_visible_item_ids[index])
	_refresh_details()


func _on_state_changed() -> void:
	if is_open():
		call_deferred("refresh")
