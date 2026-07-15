class_name CubeForgeGatheringResourceNode
extends Node3D

## Jeden lekki kontrakt dla rud, ziol, drzew i lowisk. Stan wezla mozna
## zapisac razem z roznicami chunka i odtworzyc bez zaleznosci od GameState.

signal harvest_started(stable_id: String, harvest_time: float)
signal harvest_cancelled(stable_id: String)
signal harvested(stable_id: String, yields: Array[Dictionary])
signal depleted(stable_id: String, respawn_seconds: float)
signal respawned(stable_id: String)

const GatheringVisual = preload("res://scripts/gathering/gathering_resource_visual.gd")

const DATA_VERSION := 3
const ID_PATTERN := "^[a-z0-9_]+$"
const MAX_OFFLINE_ELAPSED_SECONDS := 60.0 * 60.0 * 24.0 * 30.0
const MAX_SUPPORTED_UNIX_TIME := 253402300799

const PRESETS := {
	"gold_ore": {
		"display_name": "Gold Vein",
		"required_profession": "mining",
		"required_skill": 1,
		"interaction_radius": 2.5,
		"harvest_time": 2.4,
		"respawn_seconds": 90.0,
		"visual_kind": "gold_ore",
		"yields": [{"item_id": "ruda_zlota", "min_count": 1, "max_count": 2, "chance": 1.0}],
	},
	"meadow_herb": {
		"display_name": "Meadow Herb",
		"required_profession": "herbalism",
		"required_skill": 1,
		"interaction_radius": 2.2,
		"harvest_time": 1.35,
		"respawn_seconds": 55.0,
		"visual_kind": "meadow_herb",
		"yields": [{"item_id": "srebrnik_lakowy", "min_count": 1, "max_count": 3, "chance": 1.0}],
	},
	"branch_tree": {
		"display_name": "Young Tree",
		"required_profession": "herbalism",
		"required_skill": 1,
		"interaction_radius": 2.8,
		"harvest_time": 2.0,
		"respawn_seconds": 120.0,
		"visual_kind": "branch_tree",
		"yields": [{"item_id": "galaz", "min_count": 2, "max_count": 4, "chance": 1.0}],
	},
	"fishing_spot": {
		"display_name": "Calm Fishing Spot",
		"required_profession": "fishing",
		"required_skill": 1,
		"interaction_radius": 3.2,
		"harvest_time": 3.5,
		"respawn_seconds": 75.0,
		"visual_kind": "fishing_spot",
		"yields": [{"item_id": "mala_ryba", "min_count": 1, "max_count": 2, "chance": 1.0}],
	},
	"loose_stone": {
		"display_name": "Loose Stone",
		"required_profession": "mining",
		"required_skill": 1,
		"interaction_radius": 2.2,
		"harvest_time": 1.1,
		"respawn_seconds": 80.0,
		"visual_kind": "loose_stone",
		"yields": [{"item_id": "loose_stone", "min_count": 1, "max_count": 2, "chance": 1.0}],
	},
	"fallen_wood": {
		"display_name": "Fallen Wood",
		"required_profession": "",
		"required_skill": 0,
		"interaction_radius": 2.4,
		"harvest_time": 1.4,
		"respawn_seconds": 95.0,
		"visual_kind": "fallen_wood",
		"yields": [{"item_id": "firewood", "min_count": 1, "max_count": 3, "chance": 1.0}],
	},
}

var stable_id := ""
var resource_type := "gold_ore"
var display_name := "Resource"
var required_profession := ""
var required_skill := 0
var interaction_radius := 2.5
var harvest_time := 1.0
var respawn_seconds := 60.0
var visual_kind := "gold_ore"
var yield_entries: Array[Dictionary] = []
var required_items: Dictionary = {}
var consume_required_items := false

var is_depleted := false
var respawn_remaining := 0.0
var harvest_count := 0
var _harvest_in_progress := false
var _visual_root: Node3D
var _unix_time_provider := Callable()


static func create_from_preset(preset_id: String, node_stable_id: String):
	var resource := new()
	resource.configure_from_preset(preset_id, node_stable_id)
	return resource


static func create_from_definition(definition: Dictionary, node_stable_id: String):
	var resource := new()
	resource.configure_from_definition(definition, node_stable_id)
	return resource


static func preset_ids() -> PackedStringArray:
	return PackedStringArray(PRESETS.keys())


func configure_from_preset(preset_id: String, node_stable_id: String) -> bool:
	if not PRESETS.has(preset_id) or not is_valid_id(node_stable_id):
		return false
	var preset: Dictionary = PRESETS[preset_id]
	stable_id = node_stable_id
	resource_type = preset_id
	display_name = str(preset.get("display_name", preset_id))
	required_profession = str(preset.get("required_profession", ""))
	required_skill = maxi(0, int(preset.get("required_skill", 0)))
	interaction_radius = maxf(0.1, float(preset.get("interaction_radius", 2.5)))
	harvest_time = maxf(0.05, float(preset.get("harvest_time", 1.0)))
	respawn_seconds = maxf(0.0, float(preset.get("respawn_seconds", 60.0)))
	visual_kind = str(preset.get("visual_kind", preset_id))
	yield_entries = _normalize_yields(preset.get("yields", []))
	name = "Gathering_%s" % stable_id
	if is_inside_tree():
		_rebuild_visual()
	return true


func configure_from_definition(definition: Dictionary, node_stable_id: String) -> bool:
	var definition_id := str(definition.get("id", definition.get("resource_type", "")))
	if not is_valid_id(definition_id) or not is_valid_id(node_stable_id):
		return false
	stable_id = node_stable_id
	resource_type = definition_id
	display_name = str(definition.get("display_name", definition.get("name", definition_id)))
	required_profession = str(definition.get("required_profession", ""))
	required_skill = maxi(0, int(definition.get("required_skill", 0)))
	interaction_radius = maxf(0.1, float(definition.get("interaction_radius", 2.5)))
	harvest_time = maxf(0.05, float(definition.get("harvest_time", 1.0)))
	respawn_seconds = maxf(0.0, float(definition.get("respawn_seconds", 60.0)))
	visual_kind = str(definition.get("visual_kind", definition_id))
	yield_entries = _normalize_yields(definition.get("yields", []))
	required_items = _normalize_required_items(definition.get("required_items", {}))
	consume_required_items = bool(definition.get("consume_required_items", false))
	name = "Gathering_%s" % stable_id
	if is_inside_tree():
		_rebuild_visual()
	return true


func _ready() -> void:
	_rebuild_visual()
	set_process(is_depleted and respawn_remaining > 0.0)


func _process(delta: float) -> void:
	advance_respawn(delta)


func get_requirement_result(actor_position: Vector3, profession_skills: Dictionary, inventory: Dictionary = {}) -> Dictionary:
	if is_depleted:
		return {"ok": false, "reason": "depleted", "remaining": respawn_remaining}
	if global_position.distance_to(actor_position) > interaction_radius:
		return {"ok": false, "reason": "too_far", "radius": interaction_radius}
	var skill := int(profession_skills.get(required_profession, 0))
	if not required_profession.is_empty() and skill < required_skill:
		return {
			"ok": false,
			"reason": "profession_skill",
			"profession": required_profession,
			"required_skill": required_skill,
			"current_skill": skill,
		}
	for item_id_variant in required_items:
		var item_id := str(item_id_variant)
		var needed := int(required_items[item_id_variant])
		var available := int(inventory.get(item_id, 0))
		if available < needed:
			return {"ok": false, "reason": "required_item", "item_id": item_id, "required_count": needed, "current_count": available}
	return {"ok": true, "reason": "ready", "harvest_time": harvest_time}


func can_harvest(actor_position: Vector3, profession_skills: Dictionary, inventory: Dictionary = {}) -> bool:
	return bool(get_requirement_result(actor_position, profession_skills, inventory).get("ok", false))


func begin_harvest(actor_position: Vector3, profession_skills: Dictionary, inventory: Dictionary = {}) -> Dictionary:
	var requirement := get_requirement_result(actor_position, profession_skills, inventory)
	if not bool(requirement.get("ok", false)):
		return requirement
	_harvest_in_progress = true
	harvest_started.emit(stable_id, harvest_time)
	return {"ok": true, "stable_id": stable_id, "harvest_time": harvest_time}


func cancel_harvest() -> void:
	if not _harvest_in_progress:
		return
	_harvest_in_progress = false
	harvest_cancelled.emit(stable_id)


func complete_harvest(inventory: Dictionary = {}) -> Array[Dictionary]:
	if not _harvest_in_progress or is_depleted:
		return []
	if consume_required_items:
		for item_id_variant in required_items:
			var item_id := str(item_id_variant)
			if int(inventory.get(item_id, 0)) < int(required_items[item_id_variant]):
				_harvest_in_progress = false
				return []
		for item_id_variant in required_items:
			var item_id := str(item_id_variant)
			var remaining := int(inventory.get(item_id, 0)) - int(required_items[item_id_variant])
			if remaining > 0:
				inventory[item_id] = remaining
			else:
				inventory.erase(item_id)
	_harvest_in_progress = false
	var rolled_yields := _roll_yields()
	harvest_count += 1
	is_depleted = true
	respawn_remaining = respawn_seconds
	GatheringVisual.set_depleted(_visual_root, true)
	set_process(respawn_remaining > 0.0)
	harvested.emit(stable_id, rolled_yields)
	depleted.emit(stable_id, respawn_seconds)
	return rolled_yields


func harvest_immediately(actor_position: Vector3, profession_skills: Dictionary, inventory: Dictionary = {}) -> Array[Dictionary]:
	var result := begin_harvest(actor_position, profession_skills, inventory)
	return complete_harvest(inventory) if bool(result.get("ok", false)) else []


func advance_respawn(delta: float) -> void:
	if not is_depleted or respawn_seconds <= 0.0:
		set_process(false)
		return
	respawn_remaining = maxf(0.0, respawn_remaining - maxf(0.0, delta))
	if respawn_remaining > 0.0:
		return
	is_depleted = false
	_harvest_in_progress = false
	GatheringVisual.set_depleted(_visual_root, false)
	set_process(false)
	respawned.emit(stable_id)


func set_unix_time_provider(provider: Callable) -> void:
	## Testy i narzedzia zapisu moga podac deterministyczny zegar. Pusta
	## funkcja przywraca systemowy czas scienny.
	_unix_time_provider = provider


func current_unix_time() -> int:
	var timestamp := int(Time.get_unix_time_from_system())
	if _unix_time_provider.is_valid():
		timestamp = int(_unix_time_provider.call())
	return clampi(timestamp, 0, MAX_SUPPORTED_UNIX_TIME)


func export_data() -> Dictionary:
	var state := {
		"depleted": is_depleted,
		"respawn_remaining": respawn_remaining,
		"harvest_count": harvest_count,
	}
	if is_depleted:
		state["saved_at_unix"] = current_unix_time()
	return {
		"version": DATA_VERSION,
		"stable_id": stable_id,
		"resource_type": resource_type,
		"display_name": display_name,
		"required_profession": required_profession,
		"required_skill": required_skill,
		"interaction_radius": interaction_radius,
		"harvest_time": harvest_time,
		"respawn_seconds": respawn_seconds,
		"visual_kind": visual_kind,
		"yields": yield_entries.duplicate(true),
		"required_items": required_items.duplicate(true),
		"consume_required_items": consume_required_items,
		"position": [position.x, position.y, position.z],
		"state": state,
	}


func import_data(data: Dictionary) -> bool:
	var imported_id := str(data.get("stable_id", ""))
	var imported_type := str(data.get("resource_type", ""))
	if not is_valid_id(imported_id) or not is_valid_id(imported_type):
		return false
	if PRESETS.has(imported_type):
		configure_from_preset(imported_type, imported_id)
	else:
		configure_from_definition(data, imported_id)
	display_name = str(data.get("display_name", display_name))
	required_profession = str(data.get("required_profession", required_profession))
	required_skill = maxi(0, int(data.get("required_skill", required_skill)))
	interaction_radius = maxf(0.1, float(data.get("interaction_radius", interaction_radius)))
	harvest_time = maxf(0.05, float(data.get("harvest_time", harvest_time)))
	respawn_seconds = maxf(0.0, float(data.get("respawn_seconds", respawn_seconds)))
	visual_kind = str(data.get("visual_kind", visual_kind))
	yield_entries = _normalize_yields(data.get("yields", yield_entries))
	required_items = _normalize_required_items(data.get("required_items", required_items))
	consume_required_items = bool(data.get("consume_required_items", consume_required_items))
	var encoded_position: Array = data.get("position", [])
	if encoded_position.size() >= 3:
		position = Vector3(float(encoded_position[0]), float(encoded_position[1]), float(encoded_position[2]))
	var state: Dictionary = data.get("state", {})
	is_depleted = bool(state.get("depleted", false))
	respawn_remaining = clampf(float(state.get("respawn_remaining", 0.0)), 0.0, respawn_seconds)
	if is_depleted and int(data.get("version", 1)) >= 2 and state.has("saved_at_unix"):
		var saved_at := clampi(int(state.get("saved_at_unix", 0)), 0, MAX_SUPPORTED_UNIX_TIME)
		var elapsed_offline := _safe_offline_elapsed(saved_at, current_unix_time())
		respawn_remaining = maxf(0.0, respawn_remaining - elapsed_offline)
		if respawn_remaining <= 0.0:
			is_depleted = false
	harvest_count = maxi(0, int(state.get("harvest_count", 0)))
	_harvest_in_progress = false
	if is_inside_tree():
		_rebuild_visual()
	set_process(is_depleted and respawn_remaining > 0.0)
	return true


func _safe_offline_elapsed(saved_at_unix: int, current_time_unix: int) -> float:
	if saved_at_unix <= 0 or current_time_unix <= saved_at_unix:
		return 0.0
	return minf(float(current_time_unix - saved_at_unix), MAX_OFFLINE_ELAPSED_SECONDS)


func get_summary() -> Dictionary:
	return {
		"stable_id": stable_id,
		"resource_type": resource_type,
		"profession": required_profession,
		"required_skill": required_skill,
		"depleted": is_depleted,
		"respawn_remaining": respawn_remaining,
		"harvest_count": harvest_count,
		"required_items": required_items.duplicate(true),
	}


func _rebuild_visual() -> void:
	if is_instance_valid(_visual_root):
		if _visual_root.get_parent() == self:
			remove_child(_visual_root)
		_visual_root.queue_free()
	_visual_root = GatheringVisual.build(self, visual_kind)
	GatheringVisual.set_depleted(_visual_root, is_depleted)


func _roll_yields() -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%s:%d" % [stable_id, resource_type, harvest_count])
	var result: Array[Dictionary] = []
	for entry in yield_entries:
		if rng.randf() > float(entry.get("chance", 1.0)):
			continue
		var minimum := int(entry.get("min_count", 1))
		var maximum := maxi(minimum, int(entry.get("max_count", minimum)))
		result.append({"item_id": str(entry.get("item_id", "")), "count": rng.randi_range(minimum, maximum)})
	return result


func _normalize_yields(entries_variant: Variant) -> Array[Dictionary]:
	var normalized: Array[Dictionary] = []
	if not entries_variant is Array:
		return normalized
	for entry_variant in entries_variant:
		if not entry_variant is Dictionary:
			continue
		var entry: Dictionary = entry_variant
		var item_id := str(entry.get("item_id", ""))
		if not is_valid_id(item_id):
			continue
		var minimum := maxi(1, int(entry.get("min_count", 1)))
		var maximum := maxi(minimum, int(entry.get("max_count", minimum)))
		normalized.append({
			"item_id": item_id,
			"min_count": minimum,
			"max_count": maximum,
			"chance": clampf(float(entry.get("chance", 1.0)), 0.0, 1.0),
		})
	return normalized


func _normalize_required_items(entries_variant: Variant) -> Dictionary:
	var normalized := {}
	if entries_variant is Dictionary:
		for item_id_variant in entries_variant:
			var item_id := str(item_id_variant)
			var count := maxi(0, int(entries_variant[item_id_variant]))
			if is_valid_id(item_id) and count > 0:
				normalized[item_id] = count
	elif entries_variant is String:
		for line in str(entries_variant).split("\n", false):
			var parts := line.split(",", false)
			if parts.size() >= 2:
				var item_id := parts[0].strip_edges()
				var count := maxi(0, int(parts[1].strip_edges()))
				if is_valid_id(item_id) and count > 0:
					normalized[item_id] = count
	return normalized


func is_valid_id(value: String) -> bool:
	if value.is_empty():
		return false
	var regex := RegEx.new()
	regex.compile(ID_PATTERN)
	return regex.search(value) != null
