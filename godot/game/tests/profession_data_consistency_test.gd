extends SceneTree

const Catalog = preload("res://scripts/professions/profession_catalog.gd")
const System = preload("res://scripts/professions/profession_system.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node_or_null("KostkaDB")
	_check(database != null and not database.project.is_empty(), "database is available")
	if database == null:
		_finish()
		return
	var rows: Array = database.project.get("data", {}).get("professions", [])
	var row_ids := PackedStringArray()
	for row_value in rows:
		var row: Dictionary = row_value
		row_ids.append(str(row.get("id", "")))
	_check(rows.size() == 6 and row_ids.size() == 6, "authoring data contains exactly six profession rows")
	_check(row_ids == PackedStringArray(["mining", "herbalism", "fishing", "first_aid", "alchemy", "blacksmithing"]), "authoring and runtime use the same canonical IDs and order")
	_check(not "tailoring" in row_ids and "herbalism" in row_ids, "unfinished Tailoring is hidden while Herbalism is canonical")
	var definitions: Dictionary = Catalog.get_definitions_with_database(database)
	var professions := System.new(definitions)
	root.add_child(professions)
	_check(professions.get_profession_ids() == row_ids, "database-backed runtime preserves the canonical profession list")
	var expected_categories := {
		"mining": "gathering",
		"herbalism": "gathering",
		"fishing": "secondary",
		"first_aid": "secondary",
		"alchemy": "crafting",
		"blacksmithing": "crafting",
	}
	for profession_id in row_ids:
		var snapshot: Dictionary = professions.get_profession(profession_id)
		_check(int(snapshot.max_level) == 100, "%s uses the shared skill cap of 100" % profession_id)
		_check(str(snapshot.category) == str(expected_categories[profession_id]), "%s uses the canonical UI category" % profession_id)
		_check(not str(snapshot.name_key).is_empty() and not str(snapshot.description_key).is_empty(), "%s provides localization keys" % profession_id)
	var recipes: Array = database.project.get("data", {}).get("recipes", [])
	_check(recipes.size() >= 10, "database exposes the verified recipes plus a merchant-only plan")
	_check(database.has_entry("recipes", "eliksir_pospiechu_plan"), "First Hearth recipe merchant plan is available in game data")
	var recipe_ids := PackedStringArray()
	for recipe_value in recipes:
		var recipe: Dictionary = recipe_value
		var recipe_id := str(recipe.get("id", ""))
		recipe_ids.append(recipe_id)
		var profession_id := str(recipe.get("profession", ""))
		_check(professions.has_profession(profession_id), "%s references a canonical profession" % recipe_id)
		var output_id := str(recipe.get("result_item", ""))
		_check(database.has_entry("items", output_id), "%s output item exists" % recipe_id)
		for ingredient in database.recipe_ingredients(recipe_id):
			_check(database.has_entry("items", str(ingredient.item_id)), "%s ingredient %s exists" % [recipe_id, str(ingredient.item_id)])
	_check(recipe_ids.count("bandaz_z_lnu") == 1, "First Aid has one verified Linen Bandage recipe")
	var first_aid: Dictionary = professions.get_definition("first_aid")
	var aid_recipe: Dictionary = (first_aid.recipes as Dictionary).get("bandaz_z_lnu", {})
	_check(str(aid_recipe.get("catalog_source", "")) == "database" and str(aid_recipe.get("name_key", "")) == "recipe.bandaz_z_lnu.name", "verified First Aid recipe carries its source and localization key")
	professions.queue_free()
	_finish()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_PROFESSION_DATA_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_PROFESSION_DATA_FAILED: ", failures)
		quit(1)
