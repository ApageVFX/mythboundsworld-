extends RefCounted

## Builds service offer contracts for village NPC providers (trainer,
## recipe merchant, blacksmith, general merchant). Extracted from game.gd.

const VillageServiceSystem = preload("res://scripts/npcs/village_service_system.gd")


static func build(provider: Area3D, profession_system: Node) -> Dictionary:
	var summary: Dictionary = provider.get_summary()
	var record: Dictionary = provider.get_meta("settlement_record", {})
	var role_id := str(summary.get("role_id", "general_merchant"))
	var service_ids: Array[String] = []
	var offers: Array[Dictionary] = []
	match role_id:
		"trainer":
			service_ids.append(VillageServiceSystem.SPECIALIZATION_RETRAINING)
			var class_specializations: Array = GameState.CLASS_SPECIALIZATIONS.get(GameState.player_class, [])
			for specialization_id_value in class_specializations:
				var specialization_id := str(specialization_id_value)
				offers.append({
					"id": "retrain_%s" % specialization_id,
					"service_id": VillageServiceSystem.SPECIALIZATION_RETRAINING,
					"name": "Retrain: %s" % specialization_display_name(specialization_id),
					"class_id": GameState.player_class,
					"specialization_id": specialization_id,
					"price": maxi(0, int(record.get("respec_cost", 10))),
				})
		"recipe_merchant":
			service_ids.append(VillageServiceSystem.RECIPE_MERCHANT)
			for recipe_id in csv_ids(record.get("offer_recipes", "")):
				var profession_id := _profession_for_recipe(profession_system, recipe_id)
				if profession_id.is_empty():
					continue
				var recipe: Dictionary = (profession_system.get_definition(profession_id).get("recipes", {}) as Dictionary).get(recipe_id, {})
				offers.append({
					"id": "learn_%s" % recipe_id,
					"service_id": VillageServiceSystem.RECIPE_MERCHANT,
					"name": "Learn: %s" % str(recipe.get("name", recipe_id.replace("_", " ").capitalize())),
					"profession_id": profession_id,
					"recipe_id": recipe_id,
					"price": maxi(0, int(recipe.get("vendor_price", 10))),
				})
		"blacksmith":
			service_ids.append(VillageServiceSystem.BLACKSMITH_LINK)
		"general_merchant":
			service_ids.append(VillageServiceSystem.GENERAL_MERCHANT)
			var multiplier := maxf(0.1, float(record.get("price_multiplier", 1.0)))
			for item_id in csv_ids(record.get("offer_items", "")):
				var item: Dictionary = KostkaDB.get_entry("items", item_id)
				if item.is_empty():
					continue
				offers.append({
					"id": "buy_%s" % item_id,
					"service_id": VillageServiceSystem.GENERAL_MERCHANT,
					"name": "Buy: %s" % str(item.get("name", item_id.replace("_", " ").capitalize())),
					"item_id": item_id,
					"count": 1,
					"price": maxi(1, roundi(float(item.get("value", 1)) * multiplier)),
				})
	return {
		"stable_id": str(summary.get("stable_id", "")),
		"role_id": role_id,
		"display_name": str(summary.get("display_name", "Village Service")),
		"linked_station_id": str(summary.get("linked_station_id", "")),
		"enabled": true,
		"service_ids": service_ids,
		"offers": offers,
	}


static func _profession_for_recipe(profession_system: Node, recipe_id: String) -> String:
	for profession_id in profession_system.get_profession_ids():
		var recipes: Dictionary = profession_system.get_definition(profession_id).get("recipes", {})
		if recipes.has(recipe_id):
			return str(profession_id)
	return ""


static func csv_ids(value: Variant) -> Array[String]:
	var result: Array[String] = []
	for part in str(value).replace("\n", ",").split(",", false):
		var clean := part.strip_edges()
		if not clean.is_empty() and clean not in result:
			result.append(clean)
	return result


static func specialization_display_name(specialization_id: String) -> String:
	match specialization_id:
		"warrior_guardian": return "Berserker"
		"warrior_blademaster": return "Weapon Master"
		"shaman_spirit_caller": return "Spirit Shaman"
		"shaman_storm_weaver": return "Elementalist"
	return specialization_id.replace("_", " ").capitalize()
