class_name VillageServiceSystem
extends Node

## Domain layer for village services. Providers and menus only describe requests;
## this class validates the current state again immediately before committing.

signal service_completed(npc_id: String, service_id: String, result: Dictionary)
signal service_failed(npc_id: String, service_id: String, reason: String)

const SPECIALIZATION_RETRAINING := "specialization_retraining"
const RECIPE_MERCHANT := "recipe_merchant"
const GENERAL_MERCHANT := "general_merchant"
const BLACKSMITH_LINK := "blacksmith_link"

const SERVICE_IDS := [
	SPECIALIZATION_RETRAINING,
	RECIPE_MERCHANT,
	GENERAL_MERCHANT,
	BLACKSMITH_LINK,
]

var _profession_system: ProfessionSystem
var _database: Node


func configure(profession_system: ProfessionSystem, database: Node = null) -> void:
	_profession_system = profession_system
	_database = database


func get_catalog(provider: Dictionary, player_state: Node) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for offer_value in provider.get("offers", []):
		if not offer_value is Dictionary:
			continue
		var offer: Dictionary = offer_value
		var service_id := str(offer.get("service_id", ""))
		var offer_id := str(offer.get("id", ""))
		if service_id not in SERVICE_IDS or offer_id.is_empty() or not _provider_supports(provider, service_id):
			continue
		var check := get_action_check(provider, service_id, offer_id, player_state)
		var entry := offer.duplicate(true)
		entry["display_name"] = _offer_display_name(service_id, offer)
		entry["available"] = bool(check.get("success", false))
		entry["reason"] = str(check.get("reason", "invalid_offer"))
		entry["check"] = check
		entry["price"] = int(check.get("price", offer.get("price", 0)))
		result.append(entry)
	if _provider_supports(provider, BLACKSMITH_LINK):
		var linked_station_id := str(provider.get("linked_station_id", ""))
		if not linked_station_id.is_empty() and not result.any(func(entry: Dictionary) -> bool: return str(entry.get("service_id", "")) == BLACKSMITH_LINK):
			var check := get_action_check(provider, BLACKSMITH_LINK, "use_forge", player_state)
			result.append({
				"id": "use_forge",
				"service_id": BLACKSMITH_LINK,
				"display_name": "Use the nearby anvil",
				"description": "Crafting happens at the linked physical station.",
				"price": 0,
				"available": bool(check.get("success", false)),
				"reason": str(check.get("reason", "invalid_link")),
				"check": check,
			})
	return result


func get_action_check(provider: Dictionary, service_id: String, offer_id: String, player_state: Node) -> Dictionary:
	var base := {
		"success": false,
		"reason": "invalid_request",
		"npc_id": str(provider.get("stable_id", "")),
		"service_id": service_id,
		"offer_id": offer_id,
	}
	if player_state == null or not is_instance_valid(player_state):
		base["reason"] = "missing_player_state"
		return base
	if str(provider.get("stable_id", "")).is_empty():
		base["reason"] = "invalid_provider"
		return base
	if not bool(provider.get("enabled", true)):
		base["reason"] = "provider_disabled"
		return base
	if service_id not in SERVICE_IDS or not _provider_supports(provider, service_id):
		base["reason"] = "unsupported_service"
		return base
	if service_id == BLACKSMITH_LINK:
		var linked_station_id := str(provider.get("linked_station_id", ""))
		if linked_station_id.is_empty():
			base["reason"] = "missing_linked_station"
			return base
		base.merge({"success": true, "reason": "ready", "linked_station_id": linked_station_id, "price": 0}, true)
		return base
	var offer := _find_offer(provider, service_id, offer_id)
	if offer.is_empty():
		base["reason"] = "unknown_offer"
		return base
	match service_id:
		SPECIALIZATION_RETRAINING:
			return _check_specialization_retraining(base, offer, player_state)
		RECIPE_MERCHANT:
			return _check_recipe_purchase(base, offer, player_state)
		GENERAL_MERCHANT:
			return _check_item_purchase(base, offer, player_state)
	base["reason"] = "unsupported_service"
	return base


func execute(provider: Dictionary, service_id: String, offer_id: String, player_state: Node) -> Dictionary:
	var check := get_action_check(provider, service_id, offer_id, player_state)
	var npc_id := str(check.get("npc_id", provider.get("stable_id", "")))
	if not bool(check.get("success", false)):
		service_failed.emit(npc_id, service_id, str(check.get("reason", "service_failed")))
		return check
	var result: Dictionary
	match service_id:
		SPECIALIZATION_RETRAINING:
			result = _execute_specialization_retraining(check, player_state)
		RECIPE_MERCHANT:
			result = _execute_recipe_purchase(check, player_state)
		GENERAL_MERCHANT:
			result = _execute_item_purchase(check, player_state)
		BLACKSMITH_LINK:
			result = check.duplicate(true)
			result["reason"] = "linked_station"
		_:
			result = check.duplicate(true)
			result["success"] = false
			result["reason"] = "unsupported_service"
	if bool(result.get("success", false)):
		service_completed.emit(npc_id, service_id, result.duplicate(true))
	else:
		service_failed.emit(npc_id, service_id, str(result.get("reason", "service_failed")))
	return result


func _check_specialization_retraining(base: Dictionary, offer: Dictionary, player_state: Node) -> Dictionary:
	if not _has_property(player_state, "player_class") or not _has_property(player_state, "specialization") or not _has_property(player_state, "gold"):
		base["reason"] = "invalid_player_state"
		return base
	var player_class := str(player_state.get("player_class"))
	var target_class := str(offer.get("class_id", player_class))
	var target_specialization := str(offer.get("specialization_id", ""))
	if target_specialization.is_empty() or target_class != player_class:
		base["reason"] = "invalid_specialization"
		return base
	if _database != null and _database.has_method("get_entry"):
		var specialization: Dictionary = _database.get_entry("specializations", target_specialization)
		if specialization.is_empty() or str(specialization.get("class_id", "")) != player_class:
			base["reason"] = "invalid_specialization"
			return base
	if str(player_state.get("specialization")) == target_specialization:
		base["reason"] = "already_selected"
		base["price"] = 0
		return base
	var required_level := maxi(1, int(offer.get("required_player_level", 1)))
	if _state_int(player_state, "level", 1) < required_level:
		base.merge({"reason": "player_level_too_low", "required_player_level": required_level}, true)
		return base
	var price := maxi(0, int(offer.get("price", 10)))
	var gold := _state_int(player_state, "gold", 0)
	if gold < price:
		base.merge({"reason": "insufficient_gold", "price": price, "gold": gold}, true)
		return base
	base.merge({
		"success": true,
		"reason": "ready",
		"price": price,
		"gold": gold,
		"player_class": player_class,
		"specialization_id": target_specialization,
	}, true)
	return base


func _check_recipe_purchase(base: Dictionary, offer: Dictionary, player_state: Node) -> Dictionary:
	if _profession_system == null:
		base["reason"] = "missing_profession_system"
		return base
	if not _has_property(player_state, "gold"):
		base["reason"] = "invalid_player_state"
		return base
	var profession_id := str(offer.get("profession_id", ""))
	var recipe_id := str(offer.get("recipe_id", ""))
	if profession_id.is_empty():
		profession_id = _profession_for_recipe(recipe_id)
	if profession_id.is_empty() or not _profession_system.has_profession(profession_id):
		base["reason"] = "unknown_profession"
		return base
	var definition := _profession_system.get_definition(profession_id)
	var recipes: Dictionary = definition.get("recipes", {})
	if recipe_id.is_empty() or not recipes.has(recipe_id):
		base["reason"] = "unknown_recipe"
		return base
	if _profession_system.knows_recipe(profession_id, recipe_id):
		base["reason"] = "already_known"
		base["price"] = 0
		return base
	var recipe: Dictionary = recipes[recipe_id]
	var required_profession_level := maxi(1, int(offer.get("required_profession_level", recipe.get("required_level", 1))))
	if _profession_system.get_level(profession_id) < required_profession_level:
		base.merge({"reason": "profession_level_too_low", "required_profession_level": required_profession_level}, true)
		return base
	var required_player_level := maxi(1, int(offer.get("required_player_level", 1)))
	if _state_int(player_state, "level", 1) < required_player_level:
		base.merge({"reason": "player_level_too_low", "required_player_level": required_player_level}, true)
		return base
	var price := maxi(0, int(offer.get("price", recipe.get("vendor_price", 0))))
	var gold := _state_int(player_state, "gold", 0)
	if gold < price:
		base.merge({"reason": "insufficient_gold", "price": price, "gold": gold}, true)
		return base
	base.merge({
		"success": true,
		"reason": "ready",
		"profession_id": profession_id,
		"recipe_id": recipe_id,
		"recipe": recipe.duplicate(true),
		"price": price,
		"gold": gold,
	}, true)
	return base


func _check_item_purchase(base: Dictionary, offer: Dictionary, player_state: Node) -> Dictionary:
	if not _has_property(player_state, "gold") or not _has_property(player_state, "inventory"):
		base["reason"] = "invalid_player_state"
		return base
	var item_id := str(offer.get("item_id", ""))
	var count := maxi(1, int(offer.get("count", 1)))
	if item_id.is_empty():
		base["reason"] = "unknown_item"
		return base
	if _database != null and _database.has_method("has_entry") and not bool(_database.has_entry("items", item_id)):
		base["reason"] = "unknown_item"
		return base
	var required_level := maxi(1, int(offer.get("required_player_level", 1)))
	if _state_int(player_state, "level", 1) < required_level:
		base.merge({"reason": "player_level_too_low", "required_player_level": required_level}, true)
		return base
	var price := maxi(0, int(offer.get("price", 0)))
	var gold := _state_int(player_state, "gold", 0)
	if gold < price:
		base.merge({"reason": "insufficient_gold", "price": price, "gold": gold}, true)
		return base
	base.merge({"success": true, "reason": "ready", "item_id": item_id, "count": count, "price": price, "gold": gold}, true)
	return base


func _execute_specialization_retraining(check: Dictionary, player_state: Node) -> Dictionary:
	var before_gold := _state_int(player_state, "gold", 0)
	var price := int(check.get("price", 0))
	player_state.set("gold", before_gold - price)
	player_state.set("specialization", str(check.get("specialization_id", "")))
	_emit_state_signal(player_state, "player_class_changed", [str(check.get("player_class", "")), str(check.get("specialization_id", ""))])
	_emit_state_signal(player_state, "state_changed")
	_autosave(player_state)
	var result := check.duplicate(true)
	result.merge({"success": true, "reason": "retrained", "gold_before": before_gold, "gold_after": before_gold - price}, true)
	return result


func _execute_recipe_purchase(check: Dictionary, player_state: Node) -> Dictionary:
	var before_gold := _state_int(player_state, "gold", 0)
	var profession_snapshot := _profession_system.export_state()
	var price := int(check.get("price", 0))
	player_state.set("gold", before_gold - price)
	var learned := _profession_system.learn_recipe(str(check.get("profession_id", "")), str(check.get("recipe_id", "")))
	if not bool(learned.get("success", false)):
		player_state.set("gold", before_gold)
		_profession_system.import_state(profession_snapshot)
		var failed := check.duplicate(true)
		failed.merge({"success": false, "reason": str(learned.get("reason", "learn_failed")), "gold_before": before_gold, "gold_after": before_gold}, true)
		return failed
	if _has_property(player_state, "profession_state"):
		player_state.set("profession_state", _profession_system.export_state())
	_emit_state_signal(player_state, "state_changed")
	_autosave(player_state)
	var result := check.duplicate(true)
	result.merge({"success": true, "reason": "recipe_learned", "gold_before": before_gold, "gold_after": before_gold - price}, true)
	return result


func _execute_item_purchase(check: Dictionary, player_state: Node) -> Dictionary:
	var before_gold := _state_int(player_state, "gold", 0)
	var price := int(check.get("price", 0))
	var item_id := str(check.get("item_id", ""))
	var count := int(check.get("count", 1))
	var inventory: Dictionary = (player_state.get("inventory") as Dictionary).duplicate(true)
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	player_state.set("gold", before_gold - price)
	player_state.set("inventory", inventory)
	_emit_state_signal(player_state, "item_added", [item_id, count])
	_emit_state_signal(player_state, "state_changed")
	_autosave(player_state)
	var result := check.duplicate(true)
	result.merge({"success": true, "reason": "item_purchased", "gold_before": before_gold, "gold_after": before_gold - price}, true)
	return result


func _find_offer(provider: Dictionary, service_id: String, offer_id: String) -> Dictionary:
	for value in provider.get("offers", []):
		if value is Dictionary and str(value.get("service_id", "")) == service_id and str(value.get("id", "")) == offer_id:
			return (value as Dictionary).duplicate(true)
	return {}


func _provider_supports(provider: Dictionary, service_id: String) -> bool:
	var source: Variant = provider.get("service_ids", [])
	if source is String:
		return service_id == str(source)
	if source is Array or source is PackedStringArray:
		for value in source:
			if str(value) == service_id:
				return true
	return false


func _profession_for_recipe(recipe_id: String) -> String:
	if _profession_system == null or recipe_id.is_empty():
		return ""
	for profession_id in _profession_system.get_profession_ids():
		var recipes: Dictionary = _profession_system.get_definition(profession_id).get("recipes", {})
		if recipes.has(recipe_id):
			return str(profession_id)
	return ""


func _offer_display_name(service_id: String, offer: Dictionary) -> String:
	if not str(offer.get("name", "")).is_empty():
		return str(offer.name)
	match service_id:
		SPECIALIZATION_RETRAINING:
			return "Retrain: %s" % str(offer.get("specialization_id", "specialization")).replace("_", " ").capitalize()
		RECIPE_MERCHANT:
			return "Learn: %s" % str(offer.get("recipe_id", "recipe")).replace("_", " ").capitalize()
		GENERAL_MERCHANT:
			return "Buy: %s" % str(offer.get("item_id", "item")).replace("_", " ").capitalize()
		BLACKSMITH_LINK:
			return "Use the nearby anvil"
	return str(offer.get("id", "Offer"))


func _has_property(object: Object, property_name: String) -> bool:
	for property in object.get_property_list():
		if str(property.get("name", "")) == property_name:
			return true
	return false


func _state_int(player_state: Node, property_name: String, fallback: int) -> int:
	return int(player_state.get(property_name)) if _has_property(player_state, property_name) else fallback


func _emit_state_signal(player_state: Node, signal_name: String, arguments: Array = []) -> void:
	if not player_state.has_signal(signal_name):
		return
	match arguments.size():
		0: player_state.emit_signal(signal_name)
		1: player_state.emit_signal(signal_name, arguments[0])
		2: player_state.emit_signal(signal_name, arguments[0], arguments[1])
		3: player_state.emit_signal(signal_name, arguments[0], arguments[1], arguments[2])


func _autosave(player_state: Node) -> void:
	if player_state.has_method("autosave"):
		player_state.autosave()
