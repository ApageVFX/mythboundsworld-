extends SceneTree

const Catalog = preload("res://scripts/professions/profession_catalog.gd")
const ProfessionSystem = preload("res://scripts/professions/profession_system.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node("KostkaDB")
	var item_ids := [
		"totem_srebrnego_laka",
		"kaptur_zwiadowcy_miry",
		"pancerz_kamiennego_zuka",
		"karwasze_runicznego_szlaku",
		"nogawice_zielonego_szlaku",
		"buty_purrianskiego_tropiciela",
		"pierscien_kamiennego_szlaku",
	]
	for item_id in item_ids:
		_check(database.has_entry("items", item_id), "equipment expansion defines %s" % item_id)
	_check(str(database.get_entry("items", "pierscien_kamiennego_szlaku").slot) == "ring", "repeatable ring uses the shared ring slot type")
	_check(str(database.get_entry("items", "pancerz_kamiennego_zuka").armor_type) == "mail", "beetle chest respects armor-class validation")
	_check(str(database.get_entry("items", "nogawice_zielonego_szlaku").slot) == "legs", "green trail leggings fill the previously empty legs slot")
	_check(str(database.get_entry("items", "nogawice_zielonego_szlaku").model).begins_with("procedural://equipment/"), "green trail leggings expose a runtime-ready procedural model")

	var rng := RandomNumberGenerator.new()
	rng.seed = 220704
	var armor_drops := 0
	var total_rolls := 1000
	for _roll in range(total_rolls):
		var drops: Array[Dictionary] = database.roll_loot("stone_beetle_loot", rng)
		_check_silent(drops.size() == 1 and int(drops[0].count) >= 1 and int(drops[0].count) <= 2, "stone beetle roll stays within configured count bounds")
		if str(drops[0].item_id) == "pancerz_kamiennego_zuka":
			armor_drops += 1
	var armor_rate := float(armor_drops) / float(total_rolls)
	_check(armor_rate >= 0.04 and armor_rate <= 0.11, "seeded beetle simulation keeps the rare chest near its seven-percent weight")
	var leggings_drops := 0
	for _roll in range(2000):
		var drops: Array[Dictionary] = database.roll_loot("slime_loot", rng)
		_check_silent(drops.size() == 1, "slime loot remains a single weighted roll")
		if str(drops[0].item_id) == "nogawice_zielonego_szlaku":
			leggings_drops += 1
	var leggings_rate := float(leggings_drops) / 2000.0
	_check(leggings_rate >= 0.03 and leggings_rate <= 0.07, "seeded slime simulation keeps the new leggings near their five-percent weight")
	for _roll in range(25):
		var guardian_drop: Array[Dictionary] = database.roll_loot("ancient_guardian_loot", rng)
		_check_silent(guardian_drop.size() == 1 and str(guardian_drop[0].item_id) == "rdzen_straznika" and int(guardian_drop[0].count) == 1, "guardian table still guarantees one unique core")
	var professions := ProfessionSystem.new(Catalog.get_definitions_with_database(database))
	root.add_child(professions)
	for recipe_id in ["totem_srebrnego_laka_kowalstwo", "karwasze_runicznego_szlaku_kowalstwo", "pierscien_kamiennego_szlaku_kowalstwo"]:
		var definition: Dictionary = professions.get_definition(Catalog.BLACKSMITHING)
		var recipes: Dictionary = definition.recipes
		_check(recipes.has(recipe_id) and int((recipes[recipe_id] as Dictionary).required_level) == 1 and str((recipes[recipe_id] as Dictionary).station) == "workbench", "%s is a level-one renewable workbench recipe" % recipe_id)

	var totem_inventory := {"galaz": 4, "srebrnik_lakowy": 3, "ruda_zlota": 3, "material_lniany": 6, "rdzen_straznika": 1}
	var totem_result: Dictionary = professions.craft_recipe(Catalog.BLACKSMITHING, "totem_srebrnego_laka_kowalstwo", totem_inventory)
	_check(bool(totem_result.success) and int(totem_inventory.get("totem_srebrnego_laka", 0)) == 1 and not totem_inventory.has("galaz") and not totem_inventory.has("srebrnik_lakowy"), "totem crafting consumes only its renewable ingredients")
	_check(int(totem_inventory.get("ruda_zlota", 0)) == 3 and int(totem_inventory.get("material_lniany", 0)) == 6 and int(totem_inventory.get("rdzen_straznika", 0)) == 1, "new crafting leaves the guardian amulet material set untouched")

	var ring_inventory := {"galaz": 6, "srebrnik_lakowy": 8}
	var xp_before := professions.get_xp(Catalog.BLACKSMITHING)
	var ring_result: Dictionary = professions.craft_recipe(Catalog.BLACKSMITHING, "pierscien_kamiennego_szlaku_kowalstwo", ring_inventory, 2)
	_check(bool(ring_result.success) and int(ring_inventory.get("pierscien_kamiennego_szlaku", 0)) == 2 and ring_inventory.size() == 1, "ring recipe supports a transactional batch of two copies")
	_check(professions.get_xp(Catalog.BLACKSMITHING) == xp_before + 60, "two crafted rings grant exactly sixty profession XP")
	var missing_inventory := {"galaz": 2, "srebrnik_lakowy": 1}
	var before_missing := missing_inventory.duplicate(true)
	var missing_result: Dictionary = professions.craft_recipe(Catalog.BLACKSMITHING, "karwasze_runicznego_szlaku_kowalstwo", missing_inventory)
	_check(str(missing_result.reason) == "missing_ingredients" and missing_inventory == before_missing, "failed wearable craft preserves every ingredient")

	professions.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_EQUIPMENT_CONTENT_OK checks=21 rolls=3025 armor_rate=%.4f leggings_rate=%.4f" % [armor_rate, leggings_rate])
		quit(0)
	else:
		print("MYTHBOUNDS_EQUIPMENT_CONTENT_FAILED: ", failures)
		quit(1)


func _check_silent(condition: bool, label: String) -> void:
	if not condition and label not in failures:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
