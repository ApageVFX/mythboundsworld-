extends SceneTree

const System = preload("res://scripts/professions/profession_system.gd")
const Catalog = preload("res://scripts/professions/profession_catalog.gd")

var failures := PackedStringArray()
var learned_events := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var definitions := {
		"blacksmithing": {
			"name": "Blacksmithing",
			"max_level": 10,
			"actions": {},
			"recipes": {
				"starter_blade": {
					"name": "Starter Blade",
					"learn_source": "default",
					"required_level": 1,
					"ingredients": [{"item_id": "ore", "count": 1}],
					"output": {"item_id": "blade", "count": 1},
				},
				"village_blade": {
					"name": "Village Blade",
					"learn_source": "vendor",
					"vendor_price": 12,
					"required_level": 1,
					"ingredients": [{"item_id": "ore", "count": 2}],
					"output": {"item_id": "village_blade", "count": 1},
				},
			},
		},
	}
	var professions := System.new(definitions)
	root.add_child(professions)
	professions.recipe_learned.connect(func(_profession_id: String, _recipe_id: String, _recipe: Dictionary) -> void: learned_events += 1)

	_check(System.SAVE_VERSION == 2, "profession state uses save version two")
	_check(professions.knows_recipe("blacksmithing", "starter_blade"), "default recipe is known by a new character")
	_check(not professions.knows_recipe("blacksmithing", "village_blade"), "vendor recipe starts unknown")
	_check(professions.get_known_recipe_ids("blacksmithing") == PackedStringArray(["starter_blade"]), "known recipe IDs are stable and sorted")
	var blocked := professions.get_craft_check("blacksmithing", "village_blade", {"ore": 2})
	_check(str(blocked.reason) == "recipe_not_learned", "unknown recipe is blocked before ingredient mutation")
	var before_inventory := {"ore": 2}
	var craft_blocked := professions.craft_recipe("blacksmithing", "village_blade", before_inventory)
	_check(str(craft_blocked.reason) == "recipe_not_learned" and before_inventory == {"ore": 2}, "blocked craft preserves inventory")

	var learned := professions.learn_recipe("blacksmithing", "village_blade")
	_check(bool(learned.success) and str(learned.reason) == "learned", "vendor recipe can be learned explicitly")
	_check(learned_events == 1 and professions.knows_recipe("blacksmithing", "village_blade"), "learning emits once and updates knowledge")
	var duplicate := professions.learn_recipe("blacksmithing", "village_blade")
	_check(not bool(duplicate.success) and str(duplicate.reason) == "already_known" and learned_events == 1, "learning is idempotent")
	var inventory := {"ore": 2}
	var crafted := professions.craft_recipe("blacksmithing", "village_blade", inventory)
	_check(bool(crafted.success) and int(inventory.get("village_blade", 0)) == 1 and not inventory.has("ore"), "learned recipe uses normal transactional crafting")

	var saved := professions.export_state()
	_check(int(saved.version) == 2, "export declares version two")
	var restored := System.new(definitions)
	root.add_child(restored)
	restored.import_state(saved)
	_check(restored.knows_recipe("blacksmithing", "village_blade") and restored.export_state() == saved, "learned recipe survives exact export and import")

	var legacy := {"version": 1, "professions": {"blacksmithing": {"level": 3, "xp": 4, "total_xp": 500}}}
	restored.import_state(legacy)
	_check(restored.knows_recipe("blacksmithing", "starter_blade") and not restored.knows_recipe("blacksmithing", "village_blade"), "version-one migration grants defaults but not vendor recipes")
	var corrupted := {"version": 2, "professions": {"blacksmithing": {"known_recipes": ["village_blade", "village_blade", "missing_recipe"]}}}
	restored.import_state(corrupted)
	_check(restored.get_known_recipe_ids("blacksmithing") == PackedStringArray(["starter_blade", "village_blade"]), "import removes duplicate and unknown recipe IDs while retaining defaults")
	_check(str(restored.get_definition("blacksmithing").recipes.village_blade.learn_source) == "vendor" and int(restored.get_definition("blacksmithing").recipes.village_blade.vendor_price) == 12, "runtime preserves recipe learning metadata")

	var database := root.get_node_or_null("KostkaDB")
	var database_definitions := Catalog.get_definitions_with_database(database)
	var database_plan: Dictionary = (database_definitions.alchemy.recipes as Dictionary).get("eliksir_pospiechu_plan", {})
	_check(str(database_plan.get("learn_source", "")) == "vendor" and int(database_plan.get("vendor_price", 0)) == 15 and int(database_plan.get("required_level", 0)) == 1, "database catalog loads authoring learn source, vendor price and skill gate")
	var database_professions := System.new(database_definitions)
	root.add_child(database_professions)
	_check(not database_professions.knows_recipe("alchemy", "eliksir_pospiechu_plan"), "database vendor plan remains unknown for a new character")

	if failures.is_empty():
		print("MYTHBOUNDS_RECIPE_LEARNING_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_RECIPE_LEARNING_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
