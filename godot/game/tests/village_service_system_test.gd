extends SceneTree

const ProfessionRuntime = preload("res://scripts/professions/profession_system.gd")
const ServiceRuntime = preload("res://scripts/npcs/village_service_system.gd")
const TestState = preload("res://tests/fixtures/village_service_test_state.gd")

var failures := PackedStringArray()
var completed := 0
var failed := 0
var class_events := 0
var item_events := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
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
					"ingredients": [{"item_id": "ore", "count": 1}],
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
	services.service_completed.connect(func(_npc_id: String, _service_id: String, _result: Dictionary) -> void: completed += 1)
	services.service_failed.connect(func(_npc_id: String, _service_id: String, _reason: String) -> void: failed += 1)
	state.player_class_changed.connect(func(_class_id: String, _specialization_id: String) -> void: class_events += 1)
	state.item_added.connect(func(_item_id: String, _count: int) -> void: item_events += 1)

	var provider := {
		"stable_id": "purrian_village_blacksmith",
		"role_id": "blacksmith",
		"enabled": true,
		"service_ids": [
			ServiceRuntime.SPECIALIZATION_RETRAINING,
			ServiceRuntime.RECIPE_MERCHANT,
			ServiceRuntime.GENERAL_MERCHANT,
			ServiceRuntime.BLACKSMITH_LINK,
		],
		"linked_station_id": "purrian_village_anvil",
		"offers": [
			{"id": "guardian_path", "service_id": ServiceRuntime.SPECIALIZATION_RETRAINING, "class_id": "warrior", "specialization_id": "warrior_guardian", "price": 10},
			{"id": "village_plan_offer", "service_id": ServiceRuntime.RECIPE_MERCHANT, "profession_id": "blacksmithing", "recipe_id": "village_plan", "price": 12},
			{"id": "water_bundle", "service_id": ServiceRuntime.GENERAL_MERCHANT, "item_id": "water_flask", "count": 2, "price": 5},
			{"id": "expensive_bundle", "service_id": ServiceRuntime.GENERAL_MERCHANT, "item_id": "tent", "count": 1, "price": 10},
		],
	}

	var catalog := services.get_catalog(provider, state)
	_check(catalog.size() == 5, "catalog contains four offers and one physical forge link")
	_check(catalog.any(func(entry: Dictionary) -> bool: return str(entry.id) == "use_forge" and bool(entry.available)), "blacksmith exposes a ready linked-anvil instruction")

	var retrain_check := services.get_action_check(provider, ServiceRuntime.SPECIALIZATION_RETRAINING, "guardian_path", state)
	_check(bool(retrain_check.success) and int(retrain_check.price) == 10, "trainer quote validates class-local specialization and price")
	var retrained := services.execute(provider, ServiceRuntime.SPECIALIZATION_RETRAINING, "guardian_path", state)
	_check(bool(retrained.success) and state.specialization == "warrior_guardian" and state.player_class == "warrior", "trainer changes only the specialization within the current class")
	_check(state.gold == 20 and state.autosave_count == 1 and class_events == 1, "trainer deducts gold and commits one autosave and class event")
	var duplicate_retrain := services.execute(provider, ServiceRuntime.SPECIALIZATION_RETRAINING, "guardian_path", state)
	_check(str(duplicate_retrain.reason) == "already_selected" and state.gold == 20 and state.autosave_count == 1, "selecting the active specialization is free and non-mutating")

	var recipe_result := services.execute(provider, ServiceRuntime.RECIPE_MERCHANT, "village_plan_offer", state)
	_check(bool(recipe_result.success) and professions.knows_recipe("blacksmithing", "village_plan"), "recipe merchant grants permanent profession knowledge")
	_check(state.gold == 8 and state.autosave_count == 2 and int(state.profession_state.version) == 2, "recipe purchase atomically updates gold, profession save state and one autosave")
	var duplicate_recipe := services.execute(provider, ServiceRuntime.RECIPE_MERCHANT, "village_plan_offer", state)
	_check(str(duplicate_recipe.reason) == "already_known" and state.gold == 8 and state.autosave_count == 2, "known plan cannot be purchased twice")

	var item_result := services.execute(provider, ServiceRuntime.GENERAL_MERCHANT, "water_bundle", state)
	_check(bool(item_result.success) and int(state.inventory.get("water_flask", 0)) == 2, "general merchant delivers the configured item count")
	_check(state.gold == 3 and state.autosave_count == 3 and item_events == 1, "item purchase charges once, emits once and saves once")
	var inventory_before_failure := state.inventory.duplicate(true)
	var failed_item := services.execute(provider, ServiceRuntime.GENERAL_MERCHANT, "expensive_bundle", state)
	_check(str(failed_item.reason) == "insufficient_gold" and state.gold == 3 and state.inventory == inventory_before_failure and state.autosave_count == 3, "failed purchase has no partial state mutation")

	var forge_result := services.execute(provider, ServiceRuntime.BLACKSMITH_LINK, "use_forge", state)
	_check(bool(forge_result.success) and str(forge_result.reason) == "linked_station" and str(forge_result.linked_station_id) == "purrian_village_anvil", "blacksmith points to the physical station without crafting")
	_check(state.autosave_count == 3, "following the forge link does not mutate or save player state")
	_check(completed == 4 and failed == 3, "service signals distinguish four successes from three rejected repeat or unaffordable actions")

	var wrong_class_provider := provider.duplicate(true)
	wrong_class_provider.offers = [{"id": "storm_path", "service_id": ServiceRuntime.SPECIALIZATION_RETRAINING, "class_id": "shaman", "specialization_id": "shaman_storm_weaver", "price": 1}]
	var wrong_class := services.get_action_check(wrong_class_provider, ServiceRuntime.SPECIALIZATION_RETRAINING, "storm_path", state)
	_check(str(wrong_class.reason) == "invalid_specialization", "trainer rejects cross-class retraining")
	var disabled_provider := provider.duplicate(true)
	disabled_provider.enabled = false
	_check(str(services.get_action_check(disabled_provider, ServiceRuntime.BLACKSMITH_LINK, "use_forge", state).reason) == "provider_disabled", "disabled provider rejects every service")

	if failures.is_empty():
		print("MYTHBOUNDS_VILLAGE_SERVICE_SYSTEM_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_VILLAGE_SERVICE_SYSTEM_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
