class_name ProfessionSystem
extends Node

## Wspolny dla wszystkich klas system profesji. Nie przechowuje ekwipunku gracza:
## akcje zwracaja lup, a craft_recipe operuje na przekazanym Dictionary.

signal skill_xp_gained(profession_id: String, amount: int, state: Dictionary)
signal skill_level_up(profession_id: String, old_level: int, new_level: int)
signal unlock_granted(profession_id: String, unlock: Dictionary)
signal action_succeeded(profession_id: String, action_id: String, result: Dictionary)
signal action_failed(profession_id: String, action_id: String, reason: String)
signal recipe_crafted(profession_id: String, recipe_id: String, count: int, result: Dictionary)
signal recipe_learned(profession_id: String, recipe_id: String, recipe: Dictionary)
signal state_imported(state: Dictionary)

const SAVE_VERSION := 2
const MIN_LEVEL := 1

var _definitions: Dictionary = {}
var _states: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init(definitions: Dictionary = {}) -> void:
	configure(definitions if not definitions.is_empty() else ProfessionCatalog.get_default_definitions())


func configure(definitions: Dictionary) -> void:
	_definitions.clear()
	for profession_key in definitions:
		var profession_id := str(profession_key)
		var source = definitions[profession_key]
		if profession_id.is_empty() or not source is Dictionary:
			continue
		var definition: Dictionary = (source as Dictionary).duplicate(true)
		definition["name"] = str(definition.get("name", profession_id))
		definition["name_key"] = str(definition.get("name_key", "profession.%s.name" % profession_id))
		definition["description_key"] = str(definition.get("description_key", "profession.%s.description" % profession_id))
		definition["category"] = str(definition.get("category", "gathering"))
		definition["activity_type"] = str(definition.get("activity_type", definition.category))
		definition["sort_order"] = int(definition.get("sort_order", 100))
		definition["max_level"] = maxi(MIN_LEVEL, int(definition.get("max_level", ProfessionCatalog.DEFAULT_MAX_LEVEL)))
		definition["actions"] = (definition.get("actions", {}) as Dictionary).duplicate(true)
		definition["recipes"] = (definition.get("recipes", {}) as Dictionary).duplicate(true)
		for recipe_key in definition.recipes:
			var recipe: Dictionary = (definition.recipes[recipe_key] as Dictionary).duplicate(true)
			var learn_source := str(recipe.get("learn_source", "default")).strip_edges().to_lower()
			if learn_source not in ["default", "vendor", "quest", "drop"]:
				learn_source = "default"
			recipe["learn_source"] = learn_source
			recipe["vendor_price"] = maxi(0, int(recipe.get("vendor_price", 0)))
			definition.recipes[recipe_key] = recipe
		if not definition.has("unlocks"):
			definition["unlocks"] = _build_unlocks(definition)
		_definitions[profession_id] = definition
	reset()


func reset() -> void:
	_states.clear()
	for profession_id in _definitions:
		_states[profession_id] = {
			"level": MIN_LEVEL,
			"xp": 0,
			"total_xp": 0,
			"known_recipes": Array(_default_recipe_ids(str(profession_id))),
		}


func set_random_seed(value: int) -> void:
	_rng.seed = value


func get_profession_ids() -> PackedStringArray:
	var ordered: Array[String] = []
	for profession_id in _definitions:
		ordered.append(str(profession_id))
	ordered.sort_custom(func(a: String, b: String) -> bool:
		var order_a := int((_definitions[a] as Dictionary).get("sort_order", 100))
		var order_b := int((_definitions[b] as Dictionary).get("sort_order", 100))
		return a < b if order_a == order_b else order_a < order_b
	)
	var ids := PackedStringArray()
	for profession_id in ordered:
		ids.append(profession_id)
	return ids


func has_profession(profession_id: String) -> bool:
	return _definitions.has(profession_id)


func is_available_to_class(profession_id: String, _class_id: String) -> bool:
	return has_profession(profession_id)


func get_definition(profession_id: String) -> Dictionary:
	return (_definitions.get(profession_id, {}) as Dictionary).duplicate(true)


func get_profession(profession_id: String) -> Dictionary:
	if not has_profession(profession_id):
		return {}
	var definition: Dictionary = _definitions[profession_id]
	var state: Dictionary = _states[profession_id]
	return {
		"id": profession_id,
		"name": str(definition.name),
		"name_key": str(definition.name_key),
		"description_key": str(definition.description_key),
		"category": str(definition.category),
		"activity_type": str(definition.activity_type),
		"sort_order": int(definition.sort_order),
		"level": int(state.level),
		"xp": int(state.xp),
		"xp_to_next": xp_required_for_next(int(state.level), int(definition.max_level)),
		"total_xp": int(state.total_xp),
		"max_level": int(definition.max_level),
		"rank": rank_for_level(int(state.level), int(definition.max_level)),
		"known_recipes": Array(get_known_recipe_ids(profession_id)),
		"unlocks": get_unlocks(profession_id, false),
	}


func knows_recipe(profession_id: String, recipe_id: String) -> bool:
	if not has_profession(profession_id) or recipe_id.is_empty():
		return false
	var recipes: Dictionary = _definitions[profession_id].recipes
	if not recipes.has(recipe_id):
		return false
	return get_known_recipe_ids(profession_id).has(recipe_id)


func get_known_recipe_ids(profession_id: String) -> PackedStringArray:
	var result := PackedStringArray()
	if not has_profession(profession_id):
		return result
	var recipes: Dictionary = _definitions[profession_id].recipes
	var state: Dictionary = _states.get(profession_id, {})
	var source: Variant = state.get("known_recipes", [])
	if source is Array or source is PackedStringArray:
		for value in source:
			var recipe_id := str(value)
			if recipes.has(recipe_id) and not result.has(recipe_id):
				result.append(recipe_id)
	result.sort()
	return result


func learn_recipe(profession_id: String, recipe_id: String) -> Dictionary:
	if not has_profession(profession_id):
		return {"success": false, "reason": "unknown_profession", "profession_id": profession_id, "recipe_id": recipe_id}
	var recipes: Dictionary = _definitions[profession_id].recipes
	if not recipes.has(recipe_id):
		return {"success": false, "reason": "unknown_recipe", "profession_id": profession_id, "recipe_id": recipe_id}
	if knows_recipe(profession_id, recipe_id):
		return {"success": false, "reason": "already_known", "profession_id": profession_id, "recipe_id": recipe_id}
	var state: Dictionary = _states[profession_id].duplicate(true)
	var known := get_known_recipe_ids(profession_id)
	known.append(recipe_id)
	known.sort()
	state["known_recipes"] = Array(known)
	_states[profession_id] = state
	var recipe: Dictionary = (recipes[recipe_id] as Dictionary).duplicate(true)
	var result := {
		"success": true,
		"reason": "learned",
		"profession_id": profession_id,
		"recipe_id": recipe_id,
		"recipe": recipe,
	}
	recipe_learned.emit(profession_id, recipe_id, recipe.duplicate(true))
	return result


static func rank_for_level(level: int, max_level: int = ProfessionCatalog.DEFAULT_MAX_LEVEL) -> Dictionary:
	var safe_max := maxi(1, max_level)
	var safe_level := clampi(level, 1, safe_max)
	var thresholds := [
		{"id": "apprentice", "name_key": "profession.rank.apprentice", "minimum": 1},
		{"id": "journeyman", "name_key": "profession.rank.journeyman", "minimum": maxi(2, ceili(safe_max * 0.25))},
		{"id": "expert", "name_key": "profession.rank.expert", "minimum": maxi(2, ceili(safe_max * 0.50))},
		{"id": "artisan", "name_key": "profession.rank.artisan", "minimum": maxi(2, ceili(safe_max * 0.75))},
		{"id": "master", "name_key": "profession.rank.master", "minimum": safe_max},
	]
	var selected: Dictionary = thresholds[0]
	var selected_index := 0
	for index in range(thresholds.size()):
		if safe_level >= int(thresholds[index].minimum):
			selected = thresholds[index]
			selected_index = index
	var next_minimum := safe_max
	if selected_index + 1 < thresholds.size():
		next_minimum = int(thresholds[selected_index + 1].minimum)
	var span := maxi(1, next_minimum - int(selected.minimum))
	var progress := 1.0 if safe_level >= safe_max else clampf(float(safe_level - int(selected.minimum)) / float(span), 0.0, 1.0)
	return {
		"id": str(selected.id),
		"name_key": str(selected.name_key),
		"index": selected_index,
		"minimum": int(selected.minimum),
		"next_minimum": next_minimum,
		"progress": progress,
	}


func get_level(profession_id: String) -> int:
	return int((_states.get(profession_id, {}) as Dictionary).get("level", 0))


func get_xp(profession_id: String) -> int:
	return int((_states.get(profession_id, {}) as Dictionary).get("xp", 0))


static func xp_required_for_next(level: int, max_level: int = ProfessionCatalog.DEFAULT_MAX_LEVEL) -> int:
	if level < MIN_LEVEL or level >= max_level:
		return 0
	return 75 + level * 25


func gain_skill_xp(profession_id: String, amount: int) -> Dictionary:
	if not has_profession(profession_id) or amount <= 0:
		return {}
	var definition: Dictionary = _definitions[profession_id]
	var state: Dictionary = _states[profession_id].duplicate(true)
	var max_level := int(definition.max_level)
	var old_level := int(state.level)
	if old_level >= max_level:
		return get_profession(profession_id)

	state.xp = int(state.xp) + amount
	state.total_xp = int(state.total_xp) + amount
	while int(state.level) < max_level:
		var required := xp_required_for_next(int(state.level), max_level)
		if int(state.xp) < required:
			break
		state.xp = int(state.xp) - required
		var previous := int(state.level)
		state.level = previous + 1
		# Sluchacz sygnalu moze od razu pobrac aktualny poziom z API.
		_states[profession_id] = state.duplicate(true)
		skill_level_up.emit(profession_id, previous, int(state.level))
		_emit_new_unlocks(profession_id, previous, int(state.level))
	if int(state.level) >= max_level:
		state.level = max_level
		state.xp = 0
	_states[profession_id] = state
	var view := get_profession(profession_id)
	skill_xp_gained.emit(profession_id, amount, view.duplicate(true))
	return view


func skill_check(profession_id: String, required_level: int, base_chance: float = 0.75, roll: float = -1.0) -> Dictionary:
	if not has_profession(profession_id):
		return {"success": false, "reason": "unknown_profession", "chance": 0.0, "roll": 1.0}
	var level := get_level(profession_id)
	if level < required_level:
		return {"success": false, "reason": "level_too_low", "chance": 0.0, "roll": 1.0, "level": level, "required_level": required_level}
	var chance := clampf(base_chance + float(level - required_level) * 0.015, 0.05, 0.99)
	var used_roll := clampf(roll, 0.0, 1.0) if roll >= 0.0 else _rng.randf()
	return {
		"success": used_roll <= chance,
		"reason": "success" if used_roll <= chance else "skill_check_failed",
		"chance": chance,
		"roll": used_roll,
		"level": level,
		"required_level": required_level,
	}


func can_use(profession_id: String, unlock_id: String) -> bool:
	var entry := _find_unlock(profession_id, unlock_id)
	return not entry.is_empty() and get_level(profession_id) >= int(entry.required_level)


func perform_action(profession_id: String, action_id: String, roll: float = -1.0) -> Dictionary:
	if not has_profession(profession_id):
		return _action_failure(profession_id, action_id, "unknown_profession")
	var actions: Dictionary = _definitions[profession_id].actions
	if not actions.has(action_id):
		return _action_failure(profession_id, action_id, "unknown_action")
	var action: Dictionary = actions[action_id]
	var check := skill_check(profession_id, int(action.get("required_level", 1)), float(action.get("base_chance", 0.75)), roll)
	if not bool(check.success):
		return _action_failure(profession_id, action_id, str(check.reason), check)
	var output: Dictionary = (action.get("output", {}) as Dictionary).duplicate(true)
	var xp := maxi(0, int(action.get("xp", 0)))
	if xp > 0:
		gain_skill_xp(profession_id, xp)
	var result := {"success": true, "profession_id": profession_id, "action_id": action_id, "output": output, "xp_gained": xp, "check": check}
	action_succeeded.emit(profession_id, action_id, result.duplicate(true))
	return result


func can_craft(profession_id: String, recipe_id: String, inventory: Dictionary, count: int = 1) -> bool:
	return str(get_craft_check(profession_id, recipe_id, inventory, count).get("reason", "")) == "ready"


func get_craft_check(profession_id: String, recipe_id: String, inventory: Dictionary, count: int = 1) -> Dictionary:
	if count <= 0:
		return {"success": false, "reason": "invalid_count"}
	if not has_profession(profession_id):
		return {"success": false, "reason": "unknown_profession"}
	var recipes: Dictionary = _definitions[profession_id].recipes
	if not recipes.has(recipe_id):
		return {"success": false, "reason": "unknown_recipe"}
	if not knows_recipe(profession_id, recipe_id):
		return {"success": false, "reason": "recipe_not_learned", "profession_id": profession_id, "recipe_id": recipe_id}
	var recipe: Dictionary = recipes[recipe_id]
	var required_level := int(recipe.get("required_level", 1))
	if get_level(profession_id) < required_level:
		return {"success": false, "reason": "level_too_low", "required_level": required_level}
	var missing: Array[Dictionary] = []
	for ingredient_value in recipe.get("ingredients", []):
		var ingredient: Dictionary = ingredient_value
		var item_id := str(ingredient.get("item_id", ""))
		var required_count := maxi(0, int(ingredient.get("count", 0))) * count
		var available := maxi(0, int(inventory.get(item_id, 0)))
		if available < required_count:
			missing.append({"item_id": item_id, "required": required_count, "available": available})
	if not missing.is_empty():
		return {"success": false, "reason": "missing_ingredients", "missing": missing}
	return {"success": true, "reason": "ready", "recipe": recipe.duplicate(true)}


func craft_recipe(profession_id: String, recipe_id: String, inventory: Dictionary, count: int = 1) -> Dictionary:
	var check := get_craft_check(profession_id, recipe_id, inventory, count)
	if not bool(check.get("success", false)):
		action_failed.emit(profession_id, recipe_id, str(check.get("reason", "craft_failed")))
		return check
	var recipe: Dictionary = check.recipe
	for ingredient_value in recipe.get("ingredients", []):
		var ingredient: Dictionary = ingredient_value
		var item_id := str(ingredient.get("item_id", ""))
		inventory[item_id] = int(inventory.get(item_id, 0)) - int(ingredient.get("count", 0)) * count
		if int(inventory[item_id]) <= 0:
			inventory.erase(item_id)
	var output: Dictionary = (recipe.get("output", {}) as Dictionary).duplicate(true)
	var output_id := str(output.get("item_id", ""))
	var output_count := maxi(0, int(output.get("count", 0))) * count
	if not output_id.is_empty() and output_count > 0:
		inventory[output_id] = int(inventory.get(output_id, 0)) + output_count
	var xp := maxi(0, int(recipe.get("xp", 0))) * count
	if xp > 0:
		gain_skill_xp(profession_id, xp)
	var result := {"success": true, "profession_id": profession_id, "recipe_id": recipe_id, "count": count, "output": {"item_id": output_id, "count": output_count}, "xp_gained": xp}
	recipe_crafted.emit(profession_id, recipe_id, count, result.duplicate(true))
	return result


func get_unlocks(profession_id: String, include_future: bool = false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not has_profession(profession_id):
		return result
	var current_level := get_level(profession_id)
	for unlock_value in _definitions[profession_id].get("unlocks", []):
		var unlock: Dictionary = unlock_value
		if include_future or int(unlock.get("required_level", 1)) <= current_level:
			result.append(unlock.duplicate(true))
	return result


func export_state() -> Dictionary:
	return {"version": SAVE_VERSION, "professions": _states.duplicate(true)}


func import_state(data: Dictionary) -> void:
	reset()
	var source_version := maxi(1, int(data.get("version", 1)))
	var imported = data.get("professions", {})
	if imported is Dictionary:
		for profession_id in _definitions:
			if not imported.has(profession_id) or not imported[profession_id] is Dictionary:
				continue
			var source: Dictionary = imported[profession_id]
			var max_level := int(_definitions[profession_id].max_level)
			var level := clampi(int(source.get("level", MIN_LEVEL)), MIN_LEVEL, max_level)
			var max_xp := xp_required_for_next(level, max_level)
			var xp := 0 if level >= max_level else clampi(int(source.get("xp", 0)), 0, maxi(0, max_xp - 1))
			var minimum_total := _xp_before_level(level, max_level) + xp
			var known_recipes := _default_recipe_ids(str(profession_id))
			if source_version >= 2:
				var imported_known: Variant = source.get("known_recipes", [])
				if imported_known is Array or imported_known is PackedStringArray:
					var recipes: Dictionary = _definitions[profession_id].recipes
					for value in imported_known:
						var recipe_id := str(value)
						if recipes.has(recipe_id) and not known_recipes.has(recipe_id):
							known_recipes.append(recipe_id)
			known_recipes.sort()
			_states[profession_id] = {
				"level": level,
				"xp": xp,
				"total_xp": maxi(minimum_total, int(source.get("total_xp", minimum_total))),
				"known_recipes": Array(known_recipes),
			}
	state_imported.emit(export_state())


func _default_recipe_ids(profession_id: String) -> PackedStringArray:
	var result := PackedStringArray()
	if not has_profession(profession_id):
		return result
	var recipes: Dictionary = _definitions[profession_id].recipes
	for recipe_key in recipes:
		var recipe_id := str(recipe_key)
		var recipe: Dictionary = recipes[recipe_key]
		if str(recipe.get("learn_source", "default")) == "default":
			result.append(recipe_id)
	result.sort()
	return result


func _find_unlock(profession_id: String, unlock_id: String) -> Dictionary:
	if not has_profession(profession_id):
		return {}
	for unlock_value in _definitions[profession_id].get("unlocks", []):
		var unlock: Dictionary = unlock_value
		if str(unlock.get("id", "")) == unlock_id:
			return unlock.duplicate(true)
	return {}


func _emit_new_unlocks(profession_id: String, old_level: int, new_level: int) -> void:
	for unlock_value in _definitions[profession_id].get("unlocks", []):
		var unlock: Dictionary = unlock_value
		var required := int(unlock.get("required_level", 1))
		if required > old_level and required <= new_level:
			unlock_granted.emit(profession_id, unlock.duplicate(true))


func _action_failure(profession_id: String, action_id: String, reason: String, check: Dictionary = {}) -> Dictionary:
	var result := {"success": false, "profession_id": profession_id, "action_id": action_id, "reason": reason}
	if not check.is_empty():
		result["check"] = check.duplicate(true)
	action_failed.emit(profession_id, action_id, reason)
	return result


func _xp_before_level(level: int, max_level: int) -> int:
	var total := 0
	for current_level in range(MIN_LEVEL, mini(level, max_level)):
		total += xp_required_for_next(current_level, max_level)
	return total


func _build_unlocks(definition: Dictionary) -> Array[Dictionary]:
	var unlocks: Array[Dictionary] = []
	for action_id in (definition.get("actions", {}) as Dictionary):
		var action: Dictionary = definition.actions[action_id]
		unlocks.append({"id": str(action_id), "kind": "action", "name": str(action.get("name", action_id)), "required_level": int(action.get("required_level", 1))})
	for recipe_id in (definition.get("recipes", {}) as Dictionary):
		var recipe: Dictionary = definition.recipes[recipe_id]
		unlocks.append({"id": str(recipe_id), "kind": "recipe", "name": str(recipe.get("name", recipe_id)), "required_level": int(recipe.get("required_level", 1))})
	return unlocks
