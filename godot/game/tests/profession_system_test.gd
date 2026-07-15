extends SceneTree

const Catalog = preload("res://scripts/professions/profession_catalog.gd")
const System = preload("res://scripts/professions/profession_system.gd")

var failures := PackedStringArray()
var level_up_events: Array[Dictionary] = []
var unlock_events: Array[Dictionary] = []
var crafted_events := 0
var imported_events := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var professions := System.new()
	root.add_child(professions)
	professions.skill_level_up.connect(func(profession_id: String, old_level: int, new_level: int) -> void:
		level_up_events.append({"id": profession_id, "old": old_level, "new": new_level})
	)
	professions.unlock_granted.connect(func(profession_id: String, unlock: Dictionary) -> void:
		unlock_events.append({"id": profession_id, "unlock": unlock})
	)
	professions.recipe_crafted.connect(func(_profession_id: String, _recipe_id: String, _count: int, _result: Dictionary) -> void:
		crafted_events += 1
	)
	professions.state_imported.connect(func(_state: Dictionary) -> void:
		imported_events += 1
	)

	var ids := professions.get_profession_ids()
	_check(ids.size() == 6, "catalog exposes six professions")
	_check(ids == PackedStringArray([Catalog.MINING, Catalog.HERBALISM, Catalog.FISHING, Catalog.FIRST_AID, Catalog.ALCHEMY, Catalog.BLACKSMITHING]), "profession sort order is stable and data driven")
	for expected_id in [Catalog.MINING, Catalog.HERBALISM, Catalog.FISHING, Catalog.FIRST_AID, Catalog.ALCHEMY, Catalog.BLACKSMITHING]:
		_check(expected_id in ids, "catalog contains %s" % expected_id)
	_check(professions.is_available_to_class(Catalog.MINING, "mage") and professions.is_available_to_class(Catalog.ALCHEMY, "warrior"), "professions are shared by every class")
	_check(str(professions.get_profession(Catalog.FIRST_AID).category) == "secondary" and str(professions.get_profession(Catalog.FISHING).category) == "secondary", "Fishing and First Aid share the secondary category")
	_check(str(professions.get_profession(Catalog.HERBALISM).name_key) == "profession.herbalism.name", "profession snapshot exposes a stable localization key")
	_check(str(System.rank_for_level(1).id) == "apprentice" and str(System.rank_for_level(25).id) == "journeyman", "rank curve covers Apprentice and Journeyman boundaries")
	_check(str(System.rank_for_level(50).id) == "expert" and str(System.rank_for_level(75).id) == "artisan" and str(System.rank_for_level(100).id) == "master", "rank curve covers Expert, Artisan and Master boundaries")
	_check(professions.get_level(Catalog.MINING) == 1 and professions.get_xp(Catalog.MINING) == 0, "new profession starts at level one with zero XP")
	_check(professions.xp_required_for_next(1) == 100, "XP curve has a deterministic first threshold")

	var locked := professions.perform_action(Catalog.MINING, "wydobadz_zelazo", 0.0)
	_check(not bool(locked.success) and str(locked.reason) == "level_too_low", "action level threshold blocks early gathering")
	var failed_roll := professions.perform_action(Catalog.MINING, "wydobadz_miedz", 0.99)
	_check(not bool(failed_roll.success) and str(failed_roll.reason) == "skill_check_failed", "eligible action can fail its skill check")
	var gathered := professions.perform_action(Catalog.MINING, "wydobadz_miedz", 0.0)
	_check(bool(gathered.success) and str(gathered.output.item_id) == "ruda_miedzi" and int(gathered.output.count) == 2, "successful gathering returns data-driven loot")
	_check(professions.get_xp(Catalog.MINING) == 28, "successful gathering grants configured skill XP")

	var level_state := professions.gain_skill_xp(Catalog.MINING, 72)
	_check(int(level_state.level) == 2 and int(level_state.xp) == 0, "skill XP advances a profession level")
	_check(level_up_events.size() == 1 and int(level_up_events[0].old) == 1 and int(level_up_events[0].new) == 2, "level-up signal describes the transition")
	professions.gain_skill_xp(Catalog.MINING, 3575)
	_check(professions.get_level(Catalog.MINING) == 15, "a large XP award can cross several thresholds")
	_check(professions.can_use(Catalog.MINING, "wydobadz_zelazo"), "level fifteen unlocks iron mining")
	_check(unlock_events.any(func(event: Dictionary) -> bool: return str(event.unlock.id) == "wydobadz_zelazo"), "crossed unlock threshold emits a signal")
	_check(bool(professions.perform_action(Catalog.MINING, "wydobadz_zelazo", 0.0).success), "newly unlocked mining action is usable")

	var inventory := {"material_lniany": 6, "srebrnik_lakowy": 1}
	_check(professions.can_craft(Catalog.FIRST_AID, "prosty_bandaz", inventory, 3), "craft check accepts enough ingredients for a batch")
	var crafted := professions.craft_recipe(Catalog.FIRST_AID, "prosty_bandaz", inventory, 3)
	_check(bool(crafted.success) and int(crafted.output.count) == 3 and int(inventory.get("bandaz_lniany", 0)) == 3, "batch crafting creates the multiplied canonical output")
	_check(not inventory.has("material_lniany") and professions.get_xp(Catalog.FIRST_AID) == 90, "crafting consumes ingredients and grants multiplied XP")
	_check(crafted_events == 1, "successful craft emits exactly one recipe signal")
	var before_failed_inventory := inventory.duplicate(true)
	var missing := professions.craft_recipe(Catalog.FIRST_AID, "prosty_bandaz", inventory)
	_check(str(missing.reason) == "missing_ingredients" and inventory == before_failed_inventory, "failed craft is transactional and preserves inventory")

	var alchemy_inventory := {"srebrnik_lakowy": 2, "fiolka_wody": 1}
	var potion := professions.craft_recipe(Catalog.ALCHEMY, "mala_mikstura_leczenia", alchemy_inventory)
	_check(bool(potion.success) and int(alchemy_inventory.get("mikstura_leczenia", 0)) == 1, "alchemy recipe is available to a fresh character and creates a usable potion")
	var smith_inventory := {"ruda_miedzi": 3, "galaz": 1}
	_check(bool(professions.craft_recipe(Catalog.BLACKSMITHING, "miedziany_sztylet", smith_inventory).success), "blacksmithing has a level-one starter recipe")
	_check(not professions.can_craft(Catalog.ALCHEMY, "eliksir_pospiechu", {"ognisty_kwiat": 2, "fiolka_wody": 1}), "recipe unlock threshold is independent from ingredients")

	professions.gain_skill_xp(Catalog.FISHING, 137)
	professions.gain_skill_xp(Catalog.HERBALISM, 51)
	var saved := professions.export_state()
	var restored := System.new()
	root.add_child(restored)
	restored.state_imported.connect(func(_state: Dictionary) -> void: imported_events += 1)
	restored.import_state(saved)
	_check(restored.export_state() == saved, "all profession progress survives dictionary export and import")
	_check(imported_events == 1, "import emits one synchronization signal")
	var corrupted := {"professions": {Catalog.FISHING: {"level": 999, "xp": 999999, "total_xp": -5}, "removed_profession": {"level": 20}}}
	restored.import_state(corrupted)
	_check(restored.get_level(Catalog.FISHING) == 100 and restored.get_xp(Catalog.FISHING) == 0, "import clamps corrupted level and max-level XP")
	_check(not restored.has_profession("removed_profession") and restored.get_level(Catalog.MINING) == 1, "import ignores unknown entries and resets omitted professions")

	var custom_definitions := {
		"cartography": {
			"name": "Kartografia",
			"category": "crafting",
			"max_level": 10,
			"actions": {"szkicuj_mape": {"required_level": 1, "xp": 10, "base_chance": 1.0, "output": {"item_id": "mapa", "count": 1}}},
			"recipes": {},
		}
	}
	var custom := System.new(custom_definitions)
	root.add_child(custom)
	_check(custom.get_profession_ids() == PackedStringArray(["cartography"]), "runtime accepts a custom data catalog")
	_check(bool(custom.perform_action("cartography", "szkicuj_mape", 0.0).success), "custom profession uses the same progression API")

	if failures.is_empty():
		print("CUBEFORGE_PROFESSION_SYSTEM_OK")
		quit(0)
	else:
		print("CUBEFORGE_PROFESSION_SYSTEM_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
