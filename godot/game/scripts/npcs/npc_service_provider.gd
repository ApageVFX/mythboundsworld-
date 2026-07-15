class_name MythboundsNpcServiceProvider
extends Area3D

## Data-driven interaction shell for a village service NPC. Gameplay systems
## listen to service_requested and decide which menu or transaction to open.

signal service_requested(stable_id: String, role_id: String, linked_station_id: String)

const ServiceVisual := preload("res://scripts/npcs/npc_service_visual.gd")
const ID_PATTERN := "^[a-z0-9_]+$"

var stable_id := ""
var role_id := "general_merchant"
var display_name := "Village Service"
var name_key := ""
var linked_station_id := ""
var interaction_radius := 2.4
var look_seed := 1
var service_ids := PackedStringArray()
var offers: Array[Dictionary] = []
var is_enabled := true

var _visual_root: Node3D


static func create(definition: Dictionary):
	var provider := MythboundsNpcServiceProvider.new()
	provider.configure(definition)
	return provider


func configure(definition: Dictionary) -> bool:
	var next_id := str(definition.get("stable_id", definition.get("id", ""))).strip_edges().to_lower()
	var next_role := str(definition.get("role_id", definition.get("service_type", "general_merchant"))).strip_edges().to_lower()
	if not _is_valid_id(next_id) or not _is_valid_id(next_role):
		return false
	stable_id = next_id
	role_id = next_role
	display_name = str(definition.get("display_name", role_id.replace("_", " ").capitalize()))
	name_key = str(definition.get("name_key", "service.%s.name" % role_id))
	linked_station_id = str(definition.get("linked_station_id", "")).strip_edges().to_lower()
	interaction_radius = maxf(0.25, float(definition.get("interaction_radius", 2.4)))
	look_seed = int(definition.get("look_seed", 1))
	service_ids = _normalize_service_ids(definition.get("service_ids", _default_service_ids(role_id)))
	offers = _normalize_offers(definition.get("offers", []))
	is_enabled = _enabled_value(definition.get("enabled", true))
	name = "ServiceNpc_%s" % stable_id
	set_meta("npc_id", stable_id)
	set_meta("role_id", role_id)
	set_meta("display_name", display_name)
	set_meta("name_key", name_key)
	set_meta("linked_station_id", linked_station_id)
	if is_inside_tree():
		_rebuild()
	return true


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	monitoring = true
	monitorable = true
	add_to_group("npc")
	add_to_group("service_npc")
	add_to_group("interactable")
	_rebuild()
	set_process(false)


func get_interaction_result(actor_position: Vector3) -> Dictionary:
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
	return {
		"ok": true,
		"reason": "ready",
		"kind": "npc_service",
		"stable_id": stable_id,
		"role_id": role_id,
		"display_name": display_name,
		"name_key": name_key,
		"linked_station_id": linked_station_id,
		"service_ids": Array(service_ids),
		"offers": offers.duplicate(true),
		"enabled": is_enabled,
		"distance": distance,
		"radius": interaction_radius,
	}


func can_interact(actor_position: Vector3) -> bool:
	return bool(get_interaction_result(actor_position).get("ok", false))


func request_interaction(actor_position: Vector3) -> Dictionary:
	var result := get_interaction_result(actor_position)
	if bool(result.get("ok", false)):
		service_requested.emit(stable_id, role_id, linked_station_id)
	return result


func get_summary() -> Dictionary:
	return {
		"stable_id": stable_id,
		"role_id": role_id,
		"display_name": display_name,
		"name_key": name_key,
		"linked_station_id": linked_station_id,
		"interaction_radius": interaction_radius,
		"look_seed": look_seed,
		"service_ids": Array(service_ids),
		"offers": offers.duplicate(true),
		"enabled": is_enabled,
	}


func _rebuild() -> void:
	if is_instance_valid(_visual_root):
		if _visual_root.get_parent() == self:
			remove_child(_visual_root)
		_visual_root.queue_free()
	var old_collision := get_node_or_null("InteractionRadius")
	if old_collision != null:
		remove_child(old_collision)
		old_collision.queue_free()
	var old_nameplate := get_node_or_null("ServiceNameplate")
	if old_nameplate != null:
		remove_child(old_nameplate)
		old_nameplate.queue_free()
	var collision := CollisionShape3D.new()
	collision.name = "InteractionRadius"
	var sphere := SphereShape3D.new()
	sphere.radius = interaction_radius
	collision.shape = sphere
	collision.position.y = 1.0
	add_child(collision)
	_visual_root = ServiceVisual.build(self, {"role_id": role_id, "look_seed": look_seed})
	var nameplate := Label3D.new()
	nameplate.name = "ServiceNameplate"
	nameplate.text = "%s\n[%s]" % [display_name, role_id.replace("_", " ").capitalize()]
	nameplate.position = Vector3(0, 2.45, 0)
	nameplate.font_size = 22
	nameplate.pixel_size = 0.0042
	nameplate.outline_size = 7
	nameplate.modulate = Color("f3df9b")
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.no_depth_test = true
	add_child(nameplate)


func _is_valid_id(value: String) -> bool:
	if value.is_empty():
		return false
	var regex := RegEx.new()
	regex.compile(ID_PATTERN)
	return regex.search(value) != null


func _default_service_ids(provider_role: String) -> PackedStringArray:
	match provider_role:
		"trainer": return PackedStringArray(["specialization_retraining"])
		"recipe_merchant": return PackedStringArray(["recipe_merchant"])
		"blacksmith": return PackedStringArray(["blacksmith_link"])
		_: return PackedStringArray(["general_merchant"])


func _normalize_service_ids(value: Variant) -> PackedStringArray:
	var result := PackedStringArray()
	var source: Array = value if value is Array else Array(value) if value is PackedStringArray else str(value).split(",", false)
	for raw_id in source:
		var service_id := str(raw_id).strip_edges().to_lower()
		if _is_valid_id(service_id) and not result.has(service_id):
			result.append(service_id)
	return result


func _normalize_offers(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not value is Array:
		return result
	for raw_offer in value:
		if raw_offer is Dictionary:
			result.append((raw_offer as Dictionary).duplicate(true))
	return result


func _enabled_value(value: Variant) -> bool:
	if value is bool:
		return value
	return str(value).strip_edges().to_lower() not in ["no", "false", "0", "disabled"]
