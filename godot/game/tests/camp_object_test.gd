extends SceneTree

const CampObject := preload("res://scripts/camping/camp_object.gd")
const CampVisual := preload("res://scripts/camping/camp_object_visual.gd")

var failures := PackedStringArray()
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var objects: Array[MythboundsCampObject] = []
	for index in range(CampObject.CAMP_TYPES.size()):
		var camp_type := str(CampObject.CAMP_TYPES[index])
		var object: MythboundsCampObject = CampObject.create(camp_type, "test_%s" % camp_type)
		host.add_child(object)
		object.position = Vector3(index * 3.0, 0.0, 1.0)
		objects.append(object)
	await process_frame

	for object in objects:
		var visual := object.get_node_or_null("CampObjectVisual") as Node3D
		_check(visual != null, "%s builds a visual" % object.camp_type)
		_check(int(visual.get_meta("draw_group_count", 99)) <= 3, "%s stays within three draw groups" % object.camp_type)
		_check(int(visual.get_meta("part_count", 0)) >= 5, "%s has a readable voxel silhouette" % object.camp_type)
		_check(not object.is_processing(), "%s has no per-frame processing" % object.camp_type)

	var campfire := objects[0]
	var original := campfire.export_data()
	_check(int(original.version) == 1 and str(original.camp_type) == "campfire", "camp object exports a versioned stable type")
	_check((original.position as Array) == [0.0, 0.0, 1.0], "camp object exports its local position")
	var restored := CampObject.new() as MythboundsCampObject
	_check(restored.import_data(original), "valid camp object state imports before entering the tree")
	host.add_child(restored)
	await process_frame
	_check(restored.export_data() == original, "camp object export and import round-trip exactly")

	restored.set_preview_mode(true, false)
	var preview_geometry := restored.get_node("CampObjectVisual").get_child(0) as GeometryInstance3D
	_check(preview_geometry.material_override != null, "preview applies one lightweight material override")
	restored.set_preview_mode(false)
	_check(preview_geometry.material_override == null, "leaving preview restores authored materials")
	restored.set_object_enabled(false)
	_check(not restored.get_node("CampObjectVisual").visible, "disabled camp object hides its visual")
	_check(not CampObject.new().configure("unknown", "bad") and not CampObject.new().configure("tent", "BAD ID"), "invalid type and stable ID are rejected")
	var invalid_position := original.duplicate(true)
	invalid_position.position = [INF, 0.0, 0.0]
	_check(not CampObject.new().import_data(invalid_position), "non-finite imported position is rejected")

	host.queue_free()
	await process_frame
	CampVisual.clear_cache()
	if failures.is_empty():
		print("MYTHBOUNDS_CAMP_OBJECT_OK checks=%d" % checks)
		quit(0)
	else:
		print("MYTHBOUNDS_CAMP_OBJECT_FAILED checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
