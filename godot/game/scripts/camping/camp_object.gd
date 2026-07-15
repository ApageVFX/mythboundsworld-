class_name MythboundsCampObject
extends Node3D

signal enabled_changed(stable_id: String, enabled: bool)
signal removal_requested(stable_id: String, camp_type: String)

const CampVisual := preload("res://scripts/camping/camp_object_visual.gd")

const DATA_VERSION := 1
const CAMP_TYPES := ["campfire", "bedroll", "tent"]
const ID_PATTERN := "^[a-z0-9_]+$"

var stable_id := ""
var camp_type := "campfire"
var display_name := "Campfire"
var is_enabled := true
var is_preview := false
var placement_valid := false

var _visual_root: Node3D


static func create(camp_type_id: String, object_stable_id: String, label: String = "") -> MythboundsCampObject:
	var object := MythboundsCampObject.new()
	object.configure(camp_type_id, object_stable_id, label)
	return object


func configure(camp_type_id: String, object_stable_id: String, label: String = "") -> bool:
	if camp_type_id not in CAMP_TYPES or not is_valid_id(object_stable_id):
		return false
	camp_type = camp_type_id
	stable_id = object_stable_id
	display_name = label if not label.is_empty() else camp_type.replace("_", " ").capitalize()
	name = "CampObject_%s" % stable_id
	if is_inside_tree():
		_rebuild_visual()
	return true


func _ready() -> void:
	_rebuild_visual()


func set_preview_mode(enabled: bool, valid: bool = false) -> void:
	is_preview = enabled
	placement_valid = valid
	CampVisual.set_preview_state(_visual_root, is_preview, placement_valid)


func set_object_enabled(enabled: bool) -> void:
	if is_enabled == enabled:
		return
	is_enabled = enabled
	CampVisual.set_enabled(_visual_root, enabled)
	enabled_changed.emit(stable_id, is_enabled)


func request_removal() -> void:
	if not is_preview:
		removal_requested.emit(stable_id, camp_type)


func get_summary() -> Dictionary:
	return {
		"stable_id": stable_id,
		"camp_type": camp_type,
		"display_name": display_name,
		"enabled": is_enabled,
		"position": global_position,
		"rotation_y": rotation.y,
		"preview": is_preview,
	}


func export_data() -> Dictionary:
	return {
		"version": DATA_VERSION,
		"stable_id": stable_id,
		"camp_type": camp_type,
		"display_name": display_name,
		"enabled": is_enabled,
		"position": [position.x, position.y, position.z],
		"rotation_y": rotation.y,
	}


func import_data(data: Dictionary) -> bool:
	var imported_type := str(data.get("camp_type", ""))
	var imported_id := str(data.get("stable_id", ""))
	if not configure(imported_type, imported_id, str(data.get("display_name", ""))):
		return false
	var encoded_position: Variant = data.get("position", [])
	if not encoded_position is Array or encoded_position.size() < 3:
		return false
	var imported_position := Vector3(float(encoded_position[0]), float(encoded_position[1]), float(encoded_position[2]))
	if not imported_position.is_finite():
		return false
	position = imported_position
	rotation.y = float(data.get("rotation_y", 0.0))
	is_enabled = bool(data.get("enabled", true))
	is_preview = false
	placement_valid = false
	if is_inside_tree():
		CampVisual.set_enabled(_visual_root, is_enabled)
		CampVisual.set_preview_state(_visual_root, false, false)
	return true


func is_valid_id(value: String) -> bool:
	if value.is_empty():
		return false
	var regex := RegEx.new()
	regex.compile(ID_PATTERN)
	return regex.search(value) != null


func _rebuild_visual() -> void:
	if is_instance_valid(_visual_root):
		if _visual_root.get_parent() == self:
			remove_child(_visual_root)
		_visual_root.queue_free()
	_visual_root = CampVisual.build(self, camp_type)
	CampVisual.set_enabled(_visual_root, is_enabled)
	CampVisual.set_preview_state(_visual_root, is_preview, placement_valid)
