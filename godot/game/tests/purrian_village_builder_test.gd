extends SceneTree

const VillageBuilder := preload("res://scripts/world/purrian_village_builder.gd")

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var definition := {
		"id": "purrian_first_hearth",
		"variant_seed": 184206,
		"footprint_size": [24.0, 20.0],
		"name_key": "poi.purrian_first_hearth.name",
	}
	var village := VillageBuilder.build(host, definition)
	var copy := VillageBuilder.build(host, definition)
	var alternate := VillageBuilder.build(host, {
		"id": "purrian_first_hearth",
		"variant_seed": 184207,
		"footprint_size": [24.0, 20.0],
	})
	_check(village != null and village.get_parent() == host, "builder attaches a village to the requested parent")
	_check(int(village.get_meta("draw_group_count", 99)) <= 6, "village uses no more than six MultiMesh groups")
	_check(_count_type(village, "MultiMeshInstance3D") == int(village.get_meta("draw_group_count", -1)), "draw group metadata matches rendered MultiMeshes")
	_check(int(village.get_meta("visual_instance_count", 0)) >= 40, "village has a readable grouped voxel silhouette")
	# Jedna zgrubna bryla na dzialke jest nadal tania, ale nowy uklad v2 ma
	# cztery domy, trzy gildie, piec straganow, studnie i plyte placu.
	_check(int(village.get_meta("collision_shape_count", 99)) <= 14, "village uses one coarse collision per authored plot")
	_check(_count_nodes(village) <= 40, "complete static village stays within the v2 compact node budget")

	var discovery := village.get_node_or_null("DiscoveryArea") as Area3D
	_check(discovery != null and discovery.get_child_count() == 1, "village exposes one lightweight discovery area")
	_check(str(discovery.get_meta("location_id", "")) == "purrian_first_hearth", "discovery area keeps the stable POI id")
	var npc_markers := village.get_node_or_null("NpcMarkers")
	_check(npc_markers != null and npc_markers.get_child_count() == 4, "village exposes four service NPC markers")
	var roles := PackedStringArray()
	if npc_markers != null:
		for marker in npc_markers.get_children():
			roles.append(str(marker.get_meta("role_id", "")))
	for expected_role in ["trainer", "recipe_merchant", "blacksmith", "general_merchant"]:
		_check(roles.has(expected_role), "NPC markers contain %s" % expected_role)
	var anvil := village.get_node_or_null("StationMarkers/AnvilForge") as Marker3D
	_check(anvil != null and str(anvil.get_meta("station_type", "")) == "anvil_forge", "village exposes a linked anvil marker")
	_check(village.get_node_or_null("EntranceMarker") is Marker3D, "village exposes an entrance marker")

	var first_fingerprint := str(village.get_meta("layout_fingerprint", ""))
	_check(first_fingerprint.length() == 64, "layout has a SHA-256 diagnostic fingerprint")
	_check(first_fingerprint == str(copy.get_meta("layout_fingerprint", "")), "same seed produces an identical layout fingerprint")
	_check(first_fingerprint != str(alternate.get_meta("layout_fingerprint", "")), "different variant seed changes the deterministic fingerprint")

	host.queue_free()
	await process_frame
	_finish()


func _count_type(node: Node, class_name_value: String) -> int:
	var count := 1 if node.get_class() == class_name_value else 0
	for child in node.get_children():
		count += _count_type(child, class_name_value)
	return count


func _count_nodes(node: Node) -> int:
	var count := 1
	for child in node.get_children():
		count += _count_nodes(child)
	return count


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("PURRIAN_VILLAGE: %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("MYTHBOUNDS_PURRIAN_VILLAGE_OK checks=%d" % _checks)
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("MYTHBOUNDS_PURRIAN_VILLAGE_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)
