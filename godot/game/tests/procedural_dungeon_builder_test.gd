extends SceneTree

const Builder := preload("res://scripts/world/dungeon_builder.gd")
const Layout := preload("res://scripts/world/dungeon_layout.gd")

var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var started := Time.get_ticks_msec()
	var tier_one := Builder.build(host, 41041, 1, {"dungeon_id": "forest_crypt_test"})
	var build_ms := Time.get_ticks_msec() - started
	var tier_four := Builder.build(host, 94044, 4, {"dungeon_id": "deepwild_test"})
	var repeated := Builder.build(host, 41041, 1, {"dungeon_id": "forest_crypt_copy"})

	_check(tier_one.get_node_or_null("EntranceMarker") is Marker3D, "procedural dungeon exposes an entrance")
	_check(tier_one.get_node_or_null("BossSpawn") is Marker3D, "procedural dungeon exposes a boss marker")
	_check(tier_one.get_node_or_null("DiscoveryArea") is Area3D, "procedural dungeon exposes discovery")
	_check(tier_one.get_node_or_null("FloorTiles") is MultiMeshInstance3D, "floor is one MultiMesh draw group")
	_check(tier_one.get_node_or_null("CeilingTiles") is MultiMeshInstance3D, "ceiling is one MultiMesh draw group")
	_check(tier_one.get_node_or_null("WallTiles") is MultiMeshInstance3D, "walls are one MultiMesh draw group")
	_check(int(tier_one.get_meta("floor_instance_count", 0)) == int(tier_one.get_meta("cell_count", -1)), "every walkable cell receives a floor")
	_check(int(tier_one.get_meta("ceiling_instance_count", 0)) == int(tier_one.get_meta("cell_count", -1)), "every walkable cell receives a ceiling")
	_check(int(tier_one.get_meta("collision_shape_count", 9999)) < 260, "merged physics remains below 260 shapes")
	_check(_count_nodes(tier_one) < 320, "complete runtime remains below 320 nodes")
	_check(int(tier_one.get_meta("real_light_count", 0)) >= 6 and int(tier_one.get_meta("real_light_count", 0)) <= 8, "torch pool owns six to eight real lights")
	_check(int(tier_one.get_meta("torch_instance_count", 0)) >= int(tier_one.get_meta("real_light_count", 0)), "emissive torches can outnumber real lights")
	_check(int(tier_one.get_meta("spawn_marker_count", 0)) > 0, "rooms expose stable spawn markers")
	_check(str(tier_one.get_meta("layout_fingerprint", "")).length() == 64, "builder exposes a SHA-256 fingerprint")
	_check(tier_one.get_meta("layout_fingerprint") == repeated.get_meta("layout_fingerprint"), "same seed reproduces the same runtime")
	_check(tier_one.get_meta("layout_fingerprint") != tier_four.get_meta("layout_fingerprint"), "different seed and tier change the runtime")
	_check(int(tier_four.get_meta("segment_count", 0)) <= Layout.HARD_SEGMENT_LIMIT, "deepwild respects the hard segment cap")
	_check(int(tier_four.get_meta("cell_count", 0)) > int(tier_one.get_meta("cell_count", 0)), "deepwild is materially larger than tier one")
	_check(build_ms < 1200, "tier one builds within the headless budget (%d ms)" % build_ms)

	host.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_PROCEDURAL_DUNGEON_BUILDER_OK checks=%d" % checks)
		quit(0)
	else:
		for failure in failures:
			push_error("FAIL: %s" % failure)
		print("MYTHBOUNDS_PROCEDURAL_DUNGEON_BUILDER_FAILED: ", failures)
		quit(1)


func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
