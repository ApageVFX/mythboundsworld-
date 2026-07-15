class_name ProfessionCatalog
extends RefCounted

## Dane profesji sa oddzielone od runtime, aby mozna je bylo pozniej
## zastapic zasobami lub JSON-em bez zmiany logiki progresji.

const MINING := "mining"
const HERBALISM := "herbalism"
const FISHING := "fishing"
const FIRST_AID := "first_aid"
const ALCHEMY := "alchemy"
const BLACKSMITHING := "blacksmithing"

const DEFAULT_MAX_LEVEL := 100

const UI_METADATA := {
	MINING: {"name": "Mining", "name_key": "profession.mining.name", "description_key": "profession.mining.description", "category": "gathering", "activity_type": "gathering", "sort_order": 10},
	HERBALISM: {"name": "Herbalism", "name_key": "profession.herbalism.name", "description_key": "profession.herbalism.description", "category": "gathering", "activity_type": "gathering", "sort_order": 20},
	FISHING: {"name": "Fishing", "name_key": "profession.fishing.name", "description_key": "profession.fishing.description", "category": "secondary", "activity_type": "gathering", "sort_order": 30},
	FIRST_AID: {"name": "First Aid", "name_key": "profession.first_aid.name", "description_key": "profession.first_aid.description", "category": "secondary", "activity_type": "crafting", "sort_order": 40},
	ALCHEMY: {"name": "Alchemy", "name_key": "profession.alchemy.name", "description_key": "profession.alchemy.description", "category": "crafting", "activity_type": "crafting", "sort_order": 50},
	BLACKSMITHING: {"name": "Blacksmithing", "name_key": "profession.blacksmithing.name", "description_key": "profession.blacksmithing.description", "category": "crafting", "activity_type": "crafting", "sort_order": 60},
}

const DEFINITIONS := {
	MINING: {
		"name": "Gornictwo",
		"category": "gathering",
		"max_level": DEFAULT_MAX_LEVEL,
		"actions": {
			"wydobadz_miedz": {"name": "Zloze miedzi", "required_level": 1, "xp": 28, "base_chance": 0.92, "output": {"item_id": "ruda_miedzi", "count": 2}},
			"wydobadz_zelazo": {"name": "Zloze zelaza", "required_level": 15, "xp": 42, "base_chance": 0.86, "output": {"item_id": "ruda_zelaza", "count": 2}},
			"wydobadz_zloto": {"name": "Zyla zlota", "required_level": 30, "xp": 58, "base_chance": 0.80, "output": {"item_id": "ruda_zlota", "count": 1}},
			"wydobadz_krysztal": {"name": "Krysztal many", "required_level": 50, "xp": 82, "base_chance": 0.74, "output": {"item_id": "krysztal_many", "count": 1}},
		},
		"recipes": {},
	},
	HERBALISM: {
		"name": "Zielarstwo",
		"category": "gathering",
		"max_level": DEFAULT_MAX_LEVEL,
		"actions": {
			"zbierz_srebrnik": {"name": "Srebrnik lakowy", "required_level": 1, "xp": 24, "base_chance": 0.95, "output": {"item_id": "srebrnik_lakowy", "count": 2}},
			"zbierz_ognisty_kwiat": {"name": "Ognisty kwiat", "required_level": 15, "xp": 38, "base_chance": 0.88, "output": {"item_id": "ognisty_kwiat", "count": 1}},
			"zbierz_nocny_lisc": {"name": "Nocny lisc", "required_level": 30, "xp": 54, "base_chance": 0.82, "output": {"item_id": "nocny_lisc", "count": 1}},
			"zbierz_serce_puszczy": {"name": "Serce puszczy", "required_level": 50, "xp": 78, "base_chance": 0.76, "output": {"item_id": "serce_puszczy", "count": 1}},
		},
		"recipes": {},
	},
	FISHING: {
		"name": "Wedkarstwo",
		"category": "gathering",
		"max_level": DEFAULT_MAX_LEVEL,
		"actions": {
			"low_lakowy": {"name": "Lowisko lakowe", "required_level": 1, "xp": 22, "base_chance": 0.90, "output": {"item_id": "mala_ryba", "count": 1}},
			"low_rzeczny": {"name": "Lowisko rzeczne", "required_level": 12, "xp": 36, "base_chance": 0.84, "output": {"item_id": "pstrag_purrianski", "count": 1}},
			"low_gleboki": {"name": "Glebokie lowisko", "required_level": 28, "xp": 52, "base_chance": 0.78, "output": {"item_id": "srebrna_ryba", "count": 1}},
			"low_magiczny": {"name": "Magiczne lowisko", "required_level": 48, "xp": 76, "base_chance": 0.72, "output": {"item_id": "ryba_many", "count": 1}},
		},
		"recipes": {},
	},
	FIRST_AID: {
		"name": "First Aid",
		"category": "crafting",
		"max_level": DEFAULT_MAX_LEVEL,
		"actions": {
			"opatrz_rany": {"name": "Opatrzenie ran", "required_level": 1, "xp": 12, "base_chance": 0.98, "output": {"item_id": "efekt_pierwszej_pomocy", "count": 1}},
		},
		"recipes": {
			"bandaz_z_lnu": {"name": "Bandaz z lnu", "required_level": 1, "xp": 28, "station": "first_aid", "ingredients": [{"item_id": "material_lniany", "count": 2}], "output": {"item_id": "bandaz_lniany", "count": 1}},
			"prosty_bandaz": {"name": "Prosty bandaz", "required_level": 1, "xp": 30, "station": "first_aid", "ingredients": [{"item_id": "material_lniany", "count": 2}], "output": {"item_id": "bandaz_lniany", "count": 1}},
			"mocny_bandaz": {"name": "Mocny bandaz", "required_level": 20, "xp": 48, "station": "first_aid", "ingredients": [{"item_id": "material_lniany", "count": 3}, {"item_id": "srebrnik_lakowy", "count": 1}], "output": {"item_id": "mocny_bandaz", "count": 1}},
			"opatrunek_polowy": {"name": "Opatrunek polowy", "required_level": 45, "xp": 70, "station": "first_aid", "ingredients": [{"item_id": "material_lniany", "count": 5}, {"item_id": "nocny_lisc", "count": 1}], "output": {"item_id": "opatrunek_polowy", "count": 1}},
		},
	},
	ALCHEMY: {
		"name": "Alchemia",
		"category": "crafting",
		"max_level": DEFAULT_MAX_LEVEL,
		"actions": {},
		"recipes": {
			"mikstura_z_srebrnika": {"name": "Mikstura ze srebrnika", "required_level": 1, "xp": 32, "station": "alchemy_table", "ingredients": [{"item_id": "srebrnik_lakowy", "count": 2}, {"item_id": "fiolka_wody", "count": 1}], "output": {"item_id": "mikstura_leczenia", "count": 1}},
			"mala_mikstura_leczenia": {"name": "Mala mikstura leczenia", "required_level": 1, "xp": 34, "station": "alchemy_table", "ingredients": [{"item_id": "srebrnik_lakowy", "count": 2}, {"item_id": "fiolka_wody", "count": 1}], "output": {"item_id": "mikstura_leczenia", "count": 1}},
			"eliksir_pospiechu": {"name": "Eliksir pospiechu", "required_level": 18, "xp": 50, "station": "alchemy_table", "ingredients": [{"item_id": "ognisty_kwiat", "count": 2}, {"item_id": "fiolka_wody", "count": 1}], "output": {"item_id": "eliksir_pospiechu", "count": 1}},
			"eliksir_many": {"name": "Eliksir many", "required_level": 35, "xp": 66, "station": "alchemy_table", "ingredients": [{"item_id": "nocny_lisc", "count": 2}, {"item_id": "krysztal_many", "count": 1}], "output": {"item_id": "eliksir_many", "count": 1}},
		},
	},
	BLACKSMITHING: {
		"name": "Kowalstwo",
		"category": "crafting",
		"max_level": DEFAULT_MAX_LEVEL,
		"actions": {},
		"recipes": {
			"miecz_z_galezi": {"name": "Miecz z galezi", "required_level": 1, "xp": 34, "station": "workbench", "ingredients": [{"item_id": "galaz", "count": 5}], "output": {"item_id": "drewniany_miecz", "count": 1}},
			"miedziany_sztylet": {"name": "Miedziany sztylet", "required_level": 1, "xp": 36, "station": "forge", "ingredients": [{"item_id": "ruda_miedzi", "count": 3}, {"item_id": "galaz", "count": 1}], "output": {"item_id": "miedziany_sztylet", "count": 1}},
			"zelazny_miecz": {"name": "Zelazny miecz", "required_level": 20, "xp": 56, "station": "forge", "ingredients": [{"item_id": "ruda_zelaza", "count": 5}, {"item_id": "material_lniany", "count": 1}], "output": {"item_id": "zelazny_miecz", "count": 1}},
			"zloty_mlot": {"name": "Zloty mlot", "required_level": 40, "xp": 74, "station": "anvil", "ingredients": [{"item_id": "ruda_zlota", "count": 4}, {"item_id": "ruda_zelaza", "count": 3}], "output": {"item_id": "zloty_mlot", "count": 1}},
		},
	},
}


static func get_default_definitions() -> Dictionary:
	var definitions: Dictionary = DEFINITIONS.duplicate(true)
	_apply_ui_metadata(definitions)
	for profession_id in definitions:
		definitions[profession_id]["unlocks"] = _build_unlocks(definitions[profession_id])
	return definitions


static func get_definitions_with_database(database: Node) -> Dictionary:
	var definitions: Dictionary = DEFINITIONS.duplicate(true)
	_apply_ui_metadata(definitions)
	if database != null and "project" in database:
		var raw_professions: Variant = database.project.get("data", {}).get("professions", [])
		if raw_professions is Array:
			for raw_profession in raw_professions:
				if not raw_profession is Dictionary:
					continue
				var profession_row: Dictionary = raw_profession
				var profession_row_id := str(profession_row.get("id", ""))
				if not definitions.has(profession_row_id) or not bool(profession_row.get("enabled", true)):
					continue
				var definition: Dictionary = definitions[profession_row_id]
				definition["name_key"] = str(profession_row.get("name_key", definition.get("name_key", "profession.%s.name" % profession_row_id)))
				definition["description_key"] = str(profession_row.get("description_key", definition.get("description_key", "profession.%s.description" % profession_row_id)))
				definition["category"] = str(profession_row.get("category", definition.get("category", "gathering")))
				definition["activity_type"] = str(profession_row.get("activity_type", definition.get("activity_type", definition.category)))
				definition["max_level"] = maxi(1, int(profession_row.get("max_skill", definition.get("max_level", DEFAULT_MAX_LEVEL))))
				definition["sort_order"] = int(profession_row.get("sort_order", definition.get("sort_order", 100)))
				definition["stations"] = str(profession_row.get("stations", ""))
				definition["resource_tags"] = str(profession_row.get("resource_tags", ""))
				definitions[profession_row_id] = definition
		var raw_recipes: Variant = database.project.get("data", {}).get("recipes", [])
		if raw_recipes is Array:
			for raw_recipe in raw_recipes:
				if not raw_recipe is Dictionary:
					continue
				var recipe: Dictionary = raw_recipe
				var profession_id := str(recipe.get("profession", ""))
				var recipe_id := str(recipe.get("id", ""))
				if profession_id.is_empty() or recipe_id.is_empty() or not definitions.has(profession_id):
					continue
				var profession_recipes: Dictionary = definitions[profession_id].get("recipes", {})
				var runtime_recipe: Dictionary = (profession_recipes.get(recipe_id, {}) as Dictionary).duplicate(true)
				runtime_recipe["name"] = str(recipe.get("name", recipe_id))
				runtime_recipe["name_key"] = str(recipe.get("name_key", "recipe.%s.name" % recipe_id))
				runtime_recipe["catalog_source"] = "database"
				runtime_recipe["learn_source"] = str(recipe.get("learn_source", runtime_recipe.get("learn_source", "default"))).strip_edges().to_lower()
				if str(runtime_recipe.learn_source) not in ["default", "vendor", "quest", "drop"]:
					runtime_recipe["learn_source"] = "default"
				runtime_recipe["vendor_price"] = maxi(0, int(recipe.get("vendor_price", runtime_recipe.get("vendor_price", 0))))
				runtime_recipe["required_level"] = maxi(1, int(recipe.get("required_skill", 1)))
				runtime_recipe["xp"] = maxi(1, int(runtime_recipe.get("xp", 30)))
				runtime_recipe["station"] = str(recipe.get("station", "none"))
				runtime_recipe["ingredients"] = database.recipe_ingredients(recipe_id) if database.has_method("recipe_ingredients") else []
				runtime_recipe["output"] = {
					"item_id": str(recipe.get("result_item", "")),
					"count": maxi(1, int(recipe.get("result_count", 1))),
				}
				profession_recipes[recipe_id] = runtime_recipe
				definitions[profession_id]["recipes"] = profession_recipes
	for profession_id in definitions:
		definitions[profession_id]["unlocks"] = _build_unlocks(definitions[profession_id])
	return definitions


static func _apply_ui_metadata(definitions: Dictionary) -> void:
	for profession_id in definitions:
		var metadata: Dictionary = UI_METADATA.get(profession_id, {})
		for key in metadata:
			definitions[profession_id][key] = metadata[key]


static func _build_unlocks(definition: Dictionary) -> Array[Dictionary]:
	var unlocks: Array[Dictionary] = []
	for action_id in (definition.get("actions", {}) as Dictionary):
		var action: Dictionary = definition.actions[action_id]
		unlocks.append({
			"id": str(action_id),
			"kind": "action",
			"name": str(action.get("name", action_id)),
			"name_key": str(action.get("name_key", "action.%s.name" % action_id)),
			"catalog_source": str(action.get("catalog_source", "runtime")),
			"required_level": int(action.get("required_level", 1)),
		})
	for recipe_id in (definition.get("recipes", {}) as Dictionary):
		var recipe: Dictionary = definition.recipes[recipe_id]
		unlocks.append({
			"id": str(recipe_id),
			"kind": "recipe",
			"name": str(recipe.get("name", recipe_id)),
			"name_key": str(recipe.get("name_key", "recipe.%s.name" % recipe_id)),
			"catalog_source": str(recipe.get("catalog_source", "prototype")),
			"required_level": int(recipe.get("required_level", 1)),
		})
	unlocks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.required_level) == int(b.required_level):
			return str(a.id) < str(b.id)
		return int(a.required_level) < int(b.required_level)
	)
	return unlocks
