class_name CraftingMenu
extends CanvasLayer

const Text = preload("res://scripts/localization/game_text.gd")

## Samodzielne menu stacji rzemieslniczej. Nie wykonuje receptur bezposrednio:
## kontroler gry odbiera craft_requested, wywoluje ProfessionSystem.craft_recipe
## i po zmianie ekwipunku wywoluje refresh().

signal craft_requested(profession_id: String, recipe_id: String, quantity: int)
signal closed

const PANEL_SIZE := Vector2(1080.0, 620.0)
const MAX_QUANTITY := 99

var _profession_system: ProfessionSystem
var _inventory: Dictionary = {}
var _station: Dictionary = {}
var _recipes: Array[Dictionary] = []
var _selected_index := -1

var _screen: Control
var _station_label: Label
var _profession_label: Label
var _recipe_list: ItemList
var _recipe_name: Label
var _recipe_meta: Label
var _ingredients: RichTextLabel
var _output_label: Label
var _status_label: Label
var _quantity: SpinBox
var _craft_button: Button


func _ready() -> void:
	layer = 40
	_build_ui()
	_screen.visible = false
	set_process_unhandled_key_input(true)


func bind(profession_system: ProfessionSystem, inventory: Dictionary) -> void:
	_profession_system = profession_system
	_inventory = inventory
	if is_node_ready() and is_open():
		refresh()


func open_for_station(station: Dictionary) -> bool:
	if _profession_system == null:
		return false
	_station = station.duplicate(true)
	if not is_node_ready():
		await ready
	_screen.visible = true
	_station_label.text = str(_station.get("name", _station.get("display_name", "Crafting Station")))
	_collect_recipes()
	_rebuild_recipe_list()
	_recipe_list.grab_focus()
	return true


func close_menu() -> void:
	if not is_open():
		return
	_screen.visible = false
	closed.emit()


func is_open() -> bool:
	return is_instance_valid(_screen) and _screen.visible


func refresh() -> void:
	if not is_node_ready():
		return
	var selected_id := str(get_selected_recipe().get("recipe_id", ""))
	_collect_recipes()
	_rebuild_recipe_list(selected_id)


func set_inventory(inventory: Dictionary) -> void:
	_inventory = inventory
	refresh()


func set_quantity(value: int) -> void:
	if not is_node_ready():
		return
	_quantity.value = clampi(value, 1, MAX_QUANTITY)
	_refresh_details()


func get_quantity() -> int:
	return int(_quantity.value) if is_instance_valid(_quantity) else 1


func get_station() -> Dictionary:
	return _station.duplicate(true)


func get_visible_recipe_ids() -> PackedStringArray:
	var result := PackedStringArray()
	for entry in _recipes:
		result.append(str(entry.recipe_id))
	return result


func get_selected_recipe() -> Dictionary:
	if _selected_index < 0 or _selected_index >= _recipes.size():
		return {}
	return _recipes[_selected_index].duplicate(true)


func get_selected_snapshot() -> Dictionary:
	var entry := get_selected_recipe()
	if entry.is_empty() or _profession_system == null:
		return {}
	var quantity := get_quantity()
	var check := _profession_system.get_craft_check(str(entry.profession_id), str(entry.recipe_id), _inventory, quantity)
	return {
		"profession_id": str(entry.profession_id),
		"recipe_id": str(entry.recipe_id),
		"quantity": quantity,
		"available": str(check.get("reason", "")) == "ready",
		"reason": str(check.get("reason", "")),
		"check": check.duplicate(true),
	}


func select_recipe(recipe_id: String) -> bool:
	for index in _recipes.size():
		if str(_recipes[index].recipe_id) != recipe_id:
			continue
		_selected_index = index
		_recipe_list.select(index)
		_recipe_list.ensure_current_is_visible()
		_refresh_details()
		return true
	return false


func request_selected_craft() -> bool:
	var snapshot := get_selected_snapshot()
	if snapshot.is_empty() or not bool(snapshot.available):
		return false
	craft_requested.emit(str(snapshot.profession_id), str(snapshot.recipe_id), int(snapshot.quantity))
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
		request_selected_craft()
		get_viewport().set_input_as_handled()


func _collect_recipes() -> void:
	_recipes.clear()
	if _profession_system == null:
		return
	var allowed_professions := _station_professions()
	var recipe_filter := _station_recipe_filter()
	var station_filter := _station_tag_filter()
	for profession_id in allowed_professions:
		if not _profession_system.has_profession(profession_id):
			continue
		var definition := _profession_system.get_definition(profession_id)
		var profession := _profession_system.get_profession(profession_id)
		var recipes: Dictionary = definition.get("recipes", {})
		for recipe_key in recipes:
			var recipe_id := str(recipe_key)
			if not recipe_filter.is_empty() and not recipe_filter.has(recipe_id):
				continue
			var recipe: Dictionary = recipes[recipe_key]
			if not station_filter.is_empty() and not station_filter.has(str(recipe.get("station", ""))):
				continue
			_recipes.append({
				"profession_id": profession_id,
				"profession_name": str(profession.get("name", profession_id)),
				"profession_level": int(profession.get("level", 0)),
				"recipe_id": recipe_id,
				"recipe": recipe.duplicate(true),
			})
	_recipes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_level := int((a.recipe as Dictionary).get("required_level", 1))
		var b_level := int((b.recipe as Dictionary).get("required_level", 1))
		if a_level != b_level:
			return a_level < b_level
		if str(a.profession_name) != str(b.profession_name):
			return str(a.profession_name) < str(b.profession_name)
		return str((a.recipe as Dictionary).get("name", a.recipe_id)) < str((b.recipe as Dictionary).get("name", b.recipe_id))
	)


func _station_professions() -> PackedStringArray:
	var source: Variant = _station.get("profession_ids", _station.get("supported_professions", _station.get("professions", [])))
	if _station.has("profession_id"):
		source = [_station.profession_id]
	var result := PackedStringArray()
	if source is String:
		result.append(str(source))
	elif source is Array or source is PackedStringArray:
		for value in source:
			var profession_id := str(value.get("id", "")) if value is Dictionary else str(value)
			if not profession_id.is_empty() and profession_id not in result:
				result.append(profession_id)
	if result.is_empty():
		for profession_id in _profession_system.get_profession_ids():
			var definition := _profession_system.get_definition(profession_id)
			if not (definition.get("recipes", {}) as Dictionary).is_empty():
				result.append(profession_id)
	return result


func _station_recipe_filter() -> Dictionary:
	var source: Variant = _station.get("recipe_ids", _station.get("supported_recipes", _station.get("recipes", [])))
	var result := {}
	if source is String:
		result[str(source)] = true
	elif source is Array or source is PackedStringArray:
		for value in source:
			var recipe_id := str(value.get("id", "")) if value is Dictionary else str(value)
			if not recipe_id.is_empty():
				result[recipe_id] = true
	elif source is Dictionary:
		for key in source:
			var value: Variant = source[key]
			if value is Array or value is PackedStringArray:
				for nested_id in value:
					result[str(nested_id)] = true
			elif bool(value):
				result[str(key)] = true
	return result


func _station_tag_filter() -> Dictionary:
	var source: Variant = _station.get("recipe_station_ids", _station.get("station_ids", []))
	var result := {}
	if source is String:
		result[str(source)] = true
	elif source is Array or source is PackedStringArray:
		for value in source:
			var station_id := str(value)
			if not station_id.is_empty():
				result[station_id] = true
	return result


func _rebuild_recipe_list(preferred_recipe_id: String = "") -> void:
	_recipe_list.clear()
	_selected_index = -1
	for index in _recipes.size():
		var entry := _recipes[index]
		var recipe: Dictionary = entry.recipe
		var required_level := int(recipe.get("required_level", 1))
		var check := _profession_system.get_craft_check(str(entry.profession_id), str(entry.recipe_id), _inventory, get_quantity())
		var reason := str(check.get("reason", ""))
		var marker := "[READY]" if reason == "ready" else ("[SKILL %d]" % required_level if reason == "level_too_low" else ("[PLAN]" if reason == "recipe_not_learned" else "[MISSING]"))
		_recipe_list.add_item("%s  %s" % [marker, _recipe_display_name(recipe, str(entry.recipe_id))])
		_recipe_list.set_item_metadata(index, str(entry.recipe_id))
		if str(entry.recipe_id) == preferred_recipe_id:
			_selected_index = index
	if _selected_index < 0 and not _recipes.is_empty():
		_selected_index = 0
	if _selected_index >= 0:
		_recipe_list.select(_selected_index)
	_refresh_details()


func _refresh_details() -> void:
	var entry := get_selected_recipe()
	if entry.is_empty():
		_profession_label.text = "No recipes for this station"
		_recipe_name.text = "Try another crafting station"
		_recipe_meta.text = ""
		_ingredients.text = "[color=#9fb0b5]This station does not support any verified recipe yet.[/color]"
		_output_label.text = ""
		_status_label.text = ""
		_craft_button.disabled = true
		return
	var recipe: Dictionary = entry.recipe
	var quantity := get_quantity()
	_profession_label.text = "%s  |  skill %d" % [entry.profession_name, int(entry.profession_level)]
	_recipe_name.text = _recipe_display_name(recipe, str(entry.recipe_id))
	_recipe_meta.text = "Required skill: %d   •   XP: %d per item" % [int(recipe.get("required_level", 1)), int(recipe.get("xp", 0))]
	var ingredient_lines := PackedStringArray()
	for value in recipe.get("ingredients", []):
		var ingredient: Dictionary = value
		var item_id := str(ingredient.get("item_id", ""))
		var required := int(ingredient.get("count", 0)) * quantity
		var available := int(_inventory.get(item_id, 0))
		var color := "#9fe6ad" if available >= required else "#ff9b91"
		ingredient_lines.append("[color=%s]• %s: %d / %d[/color]" % [color, _pretty_id(item_id), available, required])
	_ingredients.text = "\n".join(ingredient_lines)
	var output: Dictionary = recipe.get("output", {})
	_output_label.text = "Output: %d × %s" % [int(output.get("count", 0)) * quantity, _pretty_id(str(output.get("item_id", "")))]
	var check := _profession_system.get_craft_check(str(entry.profession_id), str(entry.recipe_id), _inventory, quantity)
	var reason := str(check.get("reason", ""))
	_craft_button.disabled = reason != "ready"
	_craft_button.text = "Craft ×%d" % quantity
	match reason:
		"ready":
			_status_label.text = "Ready to craft"
			_status_label.modulate = Color("9fe6ad")
		"level_too_low":
			_status_label.text = "Required profession skill: %d" % int(check.get("required_level", 1))
			_status_label.modulate = Color("ffcc73")
		"missing_ingredients":
			_status_label.text = "Missing materials"
			_status_label.modulate = Color("ff9b91")
		"recipe_not_learned":
			_status_label.text = "Learn this plan from a recipe merchant"
			_status_label.modulate = Color("75c7b2")
		_:
			_status_label.text = "Recipe unavailable"
			_status_label.modulate = Color("ff9b91")
	_rebuild_list_markers()


func _rebuild_list_markers() -> void:
	for index in _recipes.size():
		var entry := _recipes[index]
		var recipe: Dictionary = entry.recipe
		var check := _profession_system.get_craft_check(str(entry.profession_id), str(entry.recipe_id), _inventory, get_quantity())
		var reason := str(check.get("reason", ""))
		var marker := "[READY]" if reason == "ready" else ("[SKILL %d]" % int(recipe.get("required_level", 1)) if reason == "level_too_low" else ("[PLAN]" if reason == "recipe_not_learned" else "[MISSING]"))
		_recipe_list.set_item_text(index, "%s  %s" % [marker, _recipe_display_name(recipe, str(entry.recipe_id))])


func _build_ui() -> void:
	_screen = Control.new()
	_screen.name = "CraftingMenuScreen"
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_screen)

	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.025, 0.035, 0.84)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = PANEL_SIZE
	panel.add_theme_stylebox_override("panel", _style_box(Color("18252c"), Color("54707b"), 2, 14))
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 14)
	margin.add_child(main)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	main.add_child(header)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_box)
	var title := Label.new()
	title.text = "CRAFTING"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("f2d487"))
	title_box.add_child(title)
	_station_label = Label.new()
	_station_label.text = "Crafting Station"
	_station_label.add_theme_font_size_override("font_size", 17)
	_station_label.add_theme_color_override("font_color", Color("a8c6ce"))
	title_box.add_child(_station_label)
	var close_button := Button.new()
	close_button.text = "Close  [Esc]"
	close_button.custom_minimum_size = Vector2(150, 44)
	close_button.pressed.connect(close_menu)
	header.add_child(close_button)

	var divider := HSeparator.new()
	main.add_child(divider)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 20)
	main.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(400, 0)
	left.add_theme_constant_override("separation", 8)
	columns.add_child(left)
	var recipes_header := Label.new()
	recipes_header.text = "RECIPES"
	recipes_header.add_theme_font_size_override("font_size", 18)
	recipes_header.add_theme_color_override("font_color", Color("f2d487"))
	left.add_child(recipes_header)
	_recipe_list = ItemList.new()
	_recipe_list.name = "RecipeList"
	_recipe_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_recipe_list.add_theme_font_size_override("font_size", 16)
	_recipe_list.item_selected.connect(func(index: int) -> void:
		_selected_index = index
		_refresh_details()
	)
	_recipe_list.item_activated.connect(func(_index: int) -> void: request_selected_craft())
	left.add_child(_recipe_list)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", _style_box(Color("101a20"), Color("314850"), 1, 10))
	columns.add_child(right_panel)
	var details_margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		details_margin.add_theme_constant_override(side, 18)
	right_panel.add_child(details_margin)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 11)
	details_margin.add_child(details)
	_profession_label = Label.new()
	_profession_label.add_theme_color_override("font_color", Color("89cbd3"))
	_profession_label.add_theme_font_size_override("font_size", 16)
	details.add_child(_profession_label)
	_recipe_name = Label.new()
	_recipe_name.add_theme_font_size_override("font_size", 25)
	_recipe_name.add_theme_color_override("font_color", Color("f6eee0"))
	details.add_child(_recipe_name)
	_recipe_meta = Label.new()
	_recipe_meta.add_theme_color_override("font_color", Color("9fb0b5"))
	details.add_child(_recipe_meta)
	var ingredients_header := Label.new()
	ingredients_header.text = "INGREDIENTS"
	ingredients_header.add_theme_font_size_override("font_size", 16)
	ingredients_header.add_theme_color_override("font_color", Color("f2d487"))
	details.add_child(ingredients_header)
	_ingredients = RichTextLabel.new()
	_ingredients.bbcode_enabled = true
	_ingredients.fit_content = true
	_ingredients.custom_minimum_size = Vector2(0, 94)
	_ingredients.add_theme_font_size_override("normal_font_size", 16)
	details.add_child(_ingredients)
	_output_label = Label.new()
	_output_label.add_theme_font_size_override("font_size", 17)
	_output_label.add_theme_color_override("font_color", Color("d8ecce"))
	details.add_child(_output_label)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(spacer)
	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 16)
	details.add_child(_status_label)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	details.add_child(action_row)
	var quantity_label := Label.new()
	quantity_label.text = "Quantity:"
	quantity_label.add_theme_font_size_override("font_size", 16)
	action_row.add_child(quantity_label)
	_quantity = SpinBox.new()
	_quantity.name = "Quantity"
	_quantity.min_value = 1
	_quantity.max_value = MAX_QUANTITY
	_quantity.step = 1
	_quantity.value = 1
	_quantity.custom_minimum_size = Vector2(100, 46)
	_quantity.value_changed.connect(func(_value: float) -> void: _refresh_details())
	action_row.add_child(_quantity)
	_craft_button = Button.new()
	_craft_button.name = "CraftButton"
	_craft_button.text = "Craft ×1"
	_craft_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft_button.custom_minimum_size = Vector2(0, 48)
	_craft_button.add_theme_font_size_override("font_size", 17)
	_craft_button.pressed.connect(request_selected_craft)
	action_row.add_child(_craft_button)

	var hint := Label.new()
	hint.text = "Mouse / arrows: select   •   Enter: craft   •   Esc: close"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color("84969c"))
	main.add_child(hint)


func _style_box(background: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	return box


func _pretty_id(value: String) -> String:
	return Text.get_text("item.%s.name" % value, value.replace("_", " ").capitalize())


func _recipe_display_name(recipe: Dictionary, recipe_id: String) -> String:
	return Text.get_text(str(recipe.get("name_key", "recipe.%s.name" % recipe_id)), recipe_id.replace("_", " ").capitalize())
