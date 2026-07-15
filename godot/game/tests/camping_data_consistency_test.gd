extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node_or_null("KostkaDB")
	_check(database != null and not database.project.is_empty(), "database is available")
	if database == null:
		_finish()
		return
	var data: Dictionary = database.project.get("data", {})
	var camping_rows: Array = data.get("camping_items", [])
	_check(camping_rows.size() == 3, "authoring data exposes three camping roles")
	var expected := {
		"campfire": {"item": "campfire_kit", "recipe": "campfire_kit_recipe", "role": "fire", "sleep": "no"},
		"travel_bedroll": {"item": "travel_bedroll", "recipe": "travel_bedroll_recipe", "role": "bedroll", "sleep": "yes"},
		"trail_tent": {"item": "trail_tent", "recipe": "trail_tent_recipe", "role": "tent", "sleep": "yes"},
	}
	var roles := PackedStringArray()
	for row_value in camping_rows:
		var row: Dictionary = row_value
		var row_id := str(row.get("id", ""))
		_check(expected.has(row_id), "%s is a canonical camping definition" % row_id)
		if not expected.has(row_id):
			continue
		var contract: Dictionary = expected[row_id]
		var item_id := str(row.get("item_id", ""))
		var recipe_id := str(row.get("recipe_id", ""))
		roles.append(str(row.get("camp_role", "")))
		_check(item_id == str(contract.item) and database.has_entry("items", item_id), "%s links an existing placeable item" % row_id)
		_check(recipe_id == str(contract.recipe) and database.has_entry("recipes", recipe_id), "%s links an existing recipe" % row_id)
		var item: Dictionary = database.get_entry("items", item_id)
		var recipe: Dictionary = database.get_entry("recipes", recipe_id)
		_check(str(item.get("kind", "")) == "placeable", "%s uses the placeable item kind" % row_id)
		_check(str(recipe.get("result_item", "")) == item_id, "%s recipe produces its linked item" % row_id)
		_check(str(row.get("sleep_enabled", "")) == str(contract.sleep), "%s uses the role-appropriate sleep flag" % row_id)
		_check(str(row.get("name_key", "")).begins_with("camping.") and str(row.get("description_key", "")).begins_with("camping."), "%s provides English runtime keys" % row_id)
		_check(float(row.get("rest_regen_multiplier", 0.0)) > 0.0 and float(row.get("encounter_risk_multiplier", 0.0)) > 0.0, "%s uses positive rest multipliers" % row_id)
		_check(int(row.get("rest_quality", -1)) in range(4), "%s uses rest quality 0-3" % row_id)
	_check(roles.size() == 3 and roles.count("fire") == 1 and roles.count("bedroll") == 1 and roles.count("tent") == 1, "camping roles are unique")
	var campfire: Dictionary = _row_by_id(camping_rows, "campfire")
	var bedroll: Dictionary = _row_by_id(camping_rows, "travel_bedroll")
	var tent: Dictionary = _row_by_id(camping_rows, "trail_tent")
	_check(str(campfire.get("placement_costs", "")) == "firewood, 1", "campfire consumes one firewood when placed")
	_check(float(tent.get("rest_regen_multiplier", 0.0)) > float(bedroll.get("rest_regen_multiplier", 0.0)), "tent recovers better than the bedroll")
	_check(float(tent.get("encounter_risk_multiplier", 2.0)) < float(bedroll.get("encounter_risk_multiplier", 2.0)), "tent lowers encounter risk compared with the bedroll")
	for item_id in ["loose_stone", "firewood"]:
		var material: Dictionary = database.get_entry("items", item_id)
		_check(not material.is_empty() and str(material.get("kind", "")) == "material" and "loose_resource" in str(material.get("tags", "")), "%s is a loose material resource" % item_id)
	var merchant: Dictionary = database.get_entry("settlement_npcs", "first_hearth_general_merchant")
	var offers := str(merchant.get("offer_items", "")).split(",", false)
	for item_id in ["campfire_kit", "travel_bedroll", "trail_tent"]:
		_check(_csv_has(offers, item_id), "First Hearth merchant offers %s" % item_id)
	_finish()


func _row_by_id(rows: Array, id: String) -> Dictionary:
	for row_value in rows:
		var row: Dictionary = row_value
		if str(row.get("id", "")) == id:
			return row
	return {}


func _csv_has(values: PackedStringArray, expected: String) -> bool:
	for value in values:
		if value.strip_edges() == expected:
			return true
	return false


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_CAMPING_DATA_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_CAMPING_DATA_FAILED: ", failures)
		quit(1)
