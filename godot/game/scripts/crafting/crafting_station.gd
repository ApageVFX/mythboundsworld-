class_name CubeForgeCraftingStation
extends Node3D

## Lekki kontrakt stacji rzemieslniczej. Preset opisuje wyglad i obslugiwane
## identyfikatory stacji receptur, a instancja zachowuje stabilne ID dla chunka.

signal interaction_requested(stable_id: String, station_type: String)
signal enabled_changed(stable_id: String, enabled: bool)

const CraftingStationVisual = preload("res://scripts/crafting/crafting_station_visual.gd")

const DATA_VERSION := 1
const ID_PATTERN := "^[a-z0-9_]+$"

const PRESETS := {
	"alchemy_table": {
		"display_name": "Alchemy Table",
		"interaction_radius": 2.6,
		"supported_professions": ["alchemy"],
		"recipe_station_ids": ["alchemy_table"],
		"visual_kind": "alchemy_table",
	},
	"anvil_forge": {
		"display_name": "Anvil and Forge",
		"interaction_radius": 3.0,
		"supported_professions": ["blacksmithing"],
		"recipe_station_ids": ["anvil", "forge"],
		"visual_kind": "anvil_forge",
	},
	"first_aid_kit": {
		"display_name": "First Aid Kit",
		"interaction_radius": 2.35,
		"supported_professions": ["first_aid"],
		"recipe_station_ids": ["first_aid"],
		"visual_kind": "first_aid_kit",
	},
	"campfire_workbench": {
		"display_name": "Campfire Workbench",
		"interaction_radius": 3.1,
		"supported_professions": ["blacksmithing"],
		"recipe_station_ids": ["campfire", "workbench"],
		"visual_kind": "campfire_workbench",
	},
}

var stable_id := ""
var station_type := "alchemy_table"
var display_name := "Crafting Station"
var interaction_radius := 2.5
var supported_professions := PackedStringArray()
var recipe_station_ids := PackedStringArray()
var visual_kind := "alchemy_table"
var is_enabled := true

var _visual_root: Node3D


static func create_from_preset(preset_id: String, station_stable_id: String):
	var station := new()
	station.configure_from_preset(preset_id, station_stable_id)
	return station


static func preset_ids() -> PackedStringArray:
	return PackedStringArray(PRESETS.keys())


func configure_from_preset(preset_id: String, station_stable_id: String) -> bool:
	if not PRESETS.has(preset_id) or not is_valid_id(station_stable_id):
		return false
	var preset: Dictionary = PRESETS[preset_id]
	stable_id = station_stable_id
	station_type = preset_id
	display_name = str(preset.get("display_name", preset_id))
	interaction_radius = maxf(0.1, float(preset.get("interaction_radius", 2.5)))
	supported_professions = _normalize_ids(preset.get("supported_professions", []))
	recipe_station_ids = _normalize_ids(preset.get("recipe_station_ids", []))
	visual_kind = str(preset.get("visual_kind", preset_id))
	name = "CraftingStation_%s" % stable_id
	if is_inside_tree():
		_rebuild_visual()
	return true


func _ready() -> void:
	_rebuild_visual()


func supports_profession(profession_id: String) -> bool:
	return supported_professions.has(profession_id)


func supports_recipe_station(recipe_station_id: String) -> bool:
	return recipe_station_ids.has(recipe_station_id)


func get_interaction_result(actor_position: Vector3, profession_id: String = "", recipe_station_id: String = "") -> Dictionary:
	if not is_enabled:
		return {"ok": false, "reason": "disabled", "stable_id": stable_id}
	var distance := global_position.distance_to(actor_position)
	if distance > interaction_radius:
		return {
			"ok": false,
			"reason": "too_far",
			"stable_id": stable_id,
			"distance": distance,
			"radius": interaction_radius,
		}
	if not profession_id.is_empty() and not supports_profession(profession_id):
		return {
			"ok": false,
			"reason": "unsupported_profession",
			"stable_id": stable_id,
			"profession": profession_id,
			"supported_professions": Array(supported_professions),
		}
	if not recipe_station_id.is_empty() and not supports_recipe_station(recipe_station_id):
		return {
			"ok": false,
			"reason": "unsupported_recipe_station",
			"stable_id": stable_id,
			"recipe_station_id": recipe_station_id,
			"recipe_station_ids": Array(recipe_station_ids),
		}
	return {
		"ok": true,
		"reason": "ready",
		"stable_id": stable_id,
		"station_type": station_type,
		"display_name": display_name,
		"supported_professions": Array(supported_professions),
		"recipe_station_ids": Array(recipe_station_ids),
	}


func can_interact(actor_position: Vector3, profession_id: String = "", recipe_station_id: String = "") -> bool:
	return bool(get_interaction_result(actor_position, profession_id, recipe_station_id).get("ok", false))


func request_interaction(actor_position: Vector3, profession_id: String = "", recipe_station_id: String = "") -> Dictionary:
	var result := get_interaction_result(actor_position, profession_id, recipe_station_id)
	if bool(result.get("ok", false)):
		interaction_requested.emit(stable_id, station_type)
	return result


func set_station_enabled(enabled: bool) -> void:
	if is_enabled == enabled:
		return
	is_enabled = enabled
	CraftingStationVisual.set_enabled(_visual_root, is_enabled)
	enabled_changed.emit(stable_id, is_enabled)


func get_summary() -> Dictionary:
	return {
		"stable_id": stable_id,
		"station_type": station_type,
		"display_name": display_name,
		"interaction_radius": interaction_radius,
		"supported_professions": Array(supported_professions),
		"recipe_station_ids": Array(recipe_station_ids),
		"enabled": is_enabled,
	}


func export_data() -> Dictionary:
	return {
		"version": DATA_VERSION,
		"stable_id": stable_id,
		"station_type": station_type,
		"display_name": display_name,
		"interaction_radius": interaction_radius,
		"supported_professions": Array(supported_professions),
		"recipe_station_ids": Array(recipe_station_ids),
		"visual_kind": visual_kind,
		"enabled": is_enabled,
		"position": [position.x, position.y, position.z],
	}


func import_data(data: Dictionary) -> bool:
	var imported_id := str(data.get("stable_id", ""))
	var imported_type := str(data.get("station_type", ""))
	if not is_valid_id(imported_id) or not PRESETS.has(imported_type):
		return false
	configure_from_preset(imported_type, imported_id)
	display_name = str(data.get("display_name", display_name))
	interaction_radius = maxf(0.1, float(data.get("interaction_radius", interaction_radius)))
	var imported_professions := _normalize_ids(data.get("supported_professions", supported_professions))
	var imported_recipe_stations := _normalize_ids(data.get("recipe_station_ids", recipe_station_ids))
	if not imported_professions.is_empty():
		supported_professions = imported_professions
	if not imported_recipe_stations.is_empty():
		recipe_station_ids = imported_recipe_stations
	visual_kind = str(data.get("visual_kind", visual_kind))
	is_enabled = bool(data.get("enabled", true))
	var encoded_position: Array = data.get("position", [])
	if encoded_position.size() >= 3:
		position = Vector3(float(encoded_position[0]), float(encoded_position[1]), float(encoded_position[2]))
	if is_inside_tree():
		_rebuild_visual()
	return true


func _rebuild_visual() -> void:
	if is_instance_valid(_visual_root):
		if _visual_root.get_parent() == self:
			remove_child(_visual_root)
		_visual_root.queue_free()
	_visual_root = CraftingStationVisual.build(self, visual_kind)
	CraftingStationVisual.set_enabled(_visual_root, is_enabled)


func _normalize_ids(values_variant: Variant) -> PackedStringArray:
	var normalized := PackedStringArray()
	if not values_variant is Array and not values_variant is PackedStringArray:
		return normalized
	for value_variant in values_variant:
		var value := str(value_variant).strip_edges().to_lower()
		if is_valid_id(value) and not normalized.has(value):
			normalized.append(value)
	return normalized


func is_valid_id(value: String) -> bool:
	if value.is_empty():
		return false
	var regex := RegEx.new()
	regex.compile(ID_PATTERN)
	return regex.search(value) != null
