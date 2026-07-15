extends SceneTree

const Catalog = preload("res://scripts/professions/profession_catalog.gd")
const System = preload("res://scripts/professions/profession_system.gd")
const Menu = preload("res://scripts/crafting/crafting_menu.gd")

var failures := PackedStringArray()
var craft_events: Array[Dictionary] = []
var close_events := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var professions := System.new()
	root.add_child(professions)
	var inventory := {"srebrnik_lakowy": 4, "fiolka_wody": 2, "ruda_miedzi": 99, "galaz": 99}
	var menu := Menu.new()
	root.add_child(menu)
	menu.bind(professions, inventory)
	menu.craft_requested.connect(func(profession_id: String, recipe_id: String, quantity: int) -> void:
		craft_events.append({"profession_id": profession_id, "recipe_id": recipe_id, "quantity": quantity})
	)
	menu.closed.connect(func() -> void: close_events += 1)
	await process_frame

	_check(not menu.is_open(), "menu starts hidden")
	_check(await menu.open_for_station({"id": "alchemy_table", "name": "Stol alchemiczny", "profession_ids": [Catalog.ALCHEMY]}), "bound menu opens for a station")
	await process_frame
	_check(menu.is_open() and str(menu.get_station().id) == "alchemy_table", "open menu retains station context")
	var recipe_ids := menu.get_visible_recipe_ids()
	var alchemy_recipe_count := (professions.get_definition(Catalog.ALCHEMY).get("recipes", {}) as Dictionary).size()
	_check(recipe_ids.size() == alchemy_recipe_count and "mala_mikstura_leczenia" in recipe_ids, "alchemy station lists every recipe in its supported profession")
	_check("miedziany_sztylet" not in recipe_ids, "station excludes recipes from unsupported professions")
	_check(str(menu.get_selected_recipe().recipe_id) == "mala_mikstura_leczenia", "first eligible-level recipe is selected deterministically")
	var panel_rect := menu.get_panel_rect()
	_check(panel_rect.size.x <= 1280.0 and panel_rect.size.y <= 720.0 and panel_rect.position.x >= 0.0 and panel_rect.position.y >= 0.0, "crafting panel fits a 1280x720 viewport")

	menu.set_quantity(2)
	var ready := menu.get_selected_snapshot()
	_check(bool(ready.available) and int(ready.quantity) == 2, "availability accounts for batch quantity and current inventory")
	_check(menu.request_selected_craft(), "ready recipe emits a craft request")
	_check(craft_events.size() == 1 and str(craft_events[0].profession_id) == Catalog.ALCHEMY and int(craft_events[0].quantity) == 2, "craft signal carries profession, recipe and quantity")
	_check(inventory == {"srebrnik_lakowy": 4, "fiolka_wody": 2, "ruda_miedzi": 99, "galaz": 99}, "menu never mutates inventory by itself")

	menu.set_quantity(3)
	var missing := menu.get_selected_snapshot()
	_check(not bool(missing.available) and str(missing.reason) == "missing_ingredients", "missing ingredients disable an oversized batch")
	_check(not menu.request_selected_craft() and craft_events.size() == 1, "unavailable recipe does not emit a craft request")
	_check(menu.select_recipe("eliksir_pospiechu"), "recipe can be selected through the public controller API")
	var locked := menu.get_selected_snapshot()
	_check(not bool(locked.available) and str(locked.reason) == "level_too_low", "detail state distinguishes a profession level lock")

	_check(await menu.open_for_station({"name": "Polowy zestaw", "supported_professions": [Catalog.FIRST_AID, Catalog.ALCHEMY], "recipe_ids": ["prosty_bandaz", "mala_mikstura_leczenia"]}), "menu can switch station without recreation")
	_check(menu.get_visible_recipe_ids().size() == 2 and "prosty_bandaz" in menu.get_visible_recipe_ids(), "explicit station recipe filter is honored")
	_check(await menu.open_for_station({"display_name": "Stol z kontraktu stacji", "supported_professions": [Catalog.ALCHEMY], "recipe_station_ids": ["alchemy_table"]}), "menu accepts the runtime station summary contract")
	var alchemy_station_recipes := menu.get_visible_recipe_ids()
	_check(alchemy_station_recipes.size() == 4 and "mikstura_z_srebrnika" in alchemy_station_recipes and "eliksir_pospiechu" in alchemy_station_recipes, "recipe station tags expose every recipe supported by that physical station")
	menu.close_menu()
	_check(not menu.is_open() and close_events == 1, "close hides the menu and emits exactly one event")
	menu.close_menu()
	_check(close_events == 1, "closing an already hidden menu is idempotent")

	_check(await menu.open_for_station({"name": "Pusta stacja", "profession_ids": [Catalog.MINING]}), "station with no recipes still opens safely")
	_check(menu.get_visible_recipe_ids().is_empty() and menu.get_selected_snapshot().is_empty(), "empty station exposes a stable empty state")
	var escape := InputEventKey.new()
	escape.pressed = true
	escape.keycode = KEY_ESCAPE
	menu._unhandled_key_input(escape)
	_check(not menu.is_open() and close_events == 2, "Escape closes an open crafting menu")

	var unbound := Menu.new()
	root.add_child(unbound)
	await process_frame
	_check(not await unbound.open_for_station({"name": "Niepodpieta"}), "unbound menu rejects station opening")

	if failures.is_empty():
		print("CUBEFORGE_CRAFTING_MENU_OK")
		quit(0)
	else:
		print("CUBEFORGE_CRAFTING_MENU_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
