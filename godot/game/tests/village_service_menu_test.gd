extends SceneTree

const ProfessionRuntime = preload("res://scripts/professions/profession_system.gd")
const ServiceRuntime = preload("res://scripts/npcs/village_service_system.gd")
const ServiceMenu = preload("res://scripts/npcs/village_service_menu.gd")
const TestState = preload("res://tests/fixtures/village_service_test_state.gd")

var failures := PackedStringArray()
var close_count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var professions := ProfessionRuntime.new({
		"blacksmithing": {
			"name": "Blacksmithing",
			"max_level": 10,
			"actions": {},
			"recipes": {
				"village_plan": {
					"name": "Village Plan",
					"learn_source": "vendor",
					"vendor_price": 12,
					"required_level": 1,
					"ingredients": [],
					"output": {"item_id": "blade", "count": 1},
				},
			},
		},
	})
	root.add_child(professions)
	var services := ServiceRuntime.new()
	services.configure(professions)
	root.add_child(services)
	var state := TestState.new()
	root.add_child(state)
	var menu := ServiceMenu.new()
	root.add_child(menu)
	menu.bind(services, state)
	var generic_requests: Array[Dictionary] = []
	var trainer_requests: Array[Dictionary] = []
	var forge_requests := PackedStringArray()
	menu.service_action_requested.connect(func(npc_id: String, service_id: String, offer_id: String) -> void:
		generic_requests.append({"npc_id": npc_id, "service_id": service_id, "offer_id": offer_id})
	)
	menu.trainer_requested.connect(func(npc_id: String, specialization_id: String) -> void:
		trainer_requests.append({"npc_id": npc_id, "specialization_id": specialization_id})
	)
	menu.forge_requested.connect(func(station_id: String) -> void: forge_requests.append(station_id))
	menu.closed.connect(func() -> void: close_count += 1)
	await process_frame

	var provider := {
		"stable_id": "smith_ada",
		"display_name": "Ada the Village Smith",
		"role_id": "blacksmith",
		"service_ids": [ServiceRuntime.SPECIALIZATION_RETRAINING, ServiceRuntime.RECIPE_MERCHANT, ServiceRuntime.BLACKSMITH_LINK],
		"linked_station_id": "village_anvil",
		"offers": [
			{"id": "guardian_path", "name": "Guardian Path", "service_id": ServiceRuntime.SPECIALIZATION_RETRAINING, "class_id": "warrior", "specialization_id": "warrior_guardian", "price": 10},
			{"id": "village_plan_offer", "name": "Village Blade Plan", "service_id": ServiceRuntime.RECIPE_MERCHANT, "profession_id": "blacksmithing", "recipe_id": "village_plan", "price": 12},
		],
	}

	_check(not menu.is_open(), "service menu starts hidden")
	_check(await menu.open_for_provider(provider), "bound menu opens for a valid provider")
	await process_frame
	_check(menu.is_open() and menu.get_entries().size() == 3, "menu exposes trainer, recipe and physical forge actions")
	var panel := menu.get_panel_rect()
	_check(panel.size.x <= 1280.0 and panel.size.y <= 720.0 and panel.position.x >= 0.0 and panel.position.y >= 0.0, "service panel fits the base 1280x720 viewport")
	_check(str(menu.get_entries()[0].display_name) == "Guardian Path" and bool(menu.get_entries()[0].available), "English trainer offer is ready and keeps authored display text")

	_check(menu.select_offer("guardian_path") and menu.request_selected_action(), "trainer action can be requested through the public menu API")
	_check(generic_requests.size() == 1 and str(generic_requests[0].service_id) == ServiceRuntime.SPECIALIZATION_RETRAINING, "trainer emits the generic integration signal")
	_check(trainer_requests.size() == 1 and str(trainer_requests[0].specialization_id) == "warrior_guardian", "trainer also emits its optional helper signal")
	_check(state.gold == 30 and state.specialization == "warrior_blademaster", "menu never mutates player state itself")

	_check(menu.select_offer("village_plan_offer") and menu.request_selected_action(), "recipe purchase emits a request while available")
	_check(generic_requests.size() == 2 and str(generic_requests[1].service_id) == ServiceRuntime.RECIPE_MERCHANT, "recipe uses the same generic integration signal")
	services.execute(provider, ServiceRuntime.RECIPE_MERCHANT, "village_plan_offer", state)
	menu.refresh()
	_check(menu.select_offer("village_plan_offer") and not menu.request_selected_action(), "refresh disables a recipe that has just been learned")
	_check(generic_requests.size() == 2, "disabled learned recipe emits no duplicate request")

	_check(menu.select_offer("use_forge") and menu.request_selected_action(), "forge link remains directly actionable")
	_check(forge_requests == PackedStringArray(["village_anvil"]), "forge helper signal carries the linked physical station ID")
	_check(generic_requests.size() == 2, "forge link does not masquerade as a purchase transaction")

	var escape := InputEventKey.new()
	escape.pressed = true
	escape.keycode = KEY_ESCAPE
	menu._unhandled_key_input(escape)
	_check(not menu.is_open() and close_count == 1, "Escape closes the service menu once")
	menu.close_menu()
	_check(close_count == 1, "closing an already hidden service menu is idempotent")

	var unbound := ServiceMenu.new()
	root.add_child(unbound)
	await process_frame
	_check(not await unbound.open_for_provider(provider), "unbound menu safely rejects opening")

	if failures.is_empty():
		print("MYTHBOUNDS_VILLAGE_SERVICE_MENU_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_VILLAGE_SERVICE_MENU_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
