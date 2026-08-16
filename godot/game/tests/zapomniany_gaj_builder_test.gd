extends SceneTree

const ZapomnianyGajBuilder := preload("res://scripts/world/zapomniany_gaj_builder.gd")

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var dungeon := ZapomnianyGajBuilder.build(host, 44020)
	await process_frame

	_check(dungeon.get_meta("dungeon_id") == "zapomniany_gaj", "lokacja udostepnia stabilne ID")
	_check(int(dungeon.get_meta("layout_version", 0)) == 2, "layout ma jawna wersje v2")
	_check(dungeon.get_node_or_null("EntranceMarker") is Marker3D, "wejscie ma publiczny EntranceMarker")
	_check(dungeon.get_node_or_null("BossSpawn") is Marker3D, "arena ma publiczny BossSpawn")
	_check(dungeon.get_node_or_null("DiscoveryArea") is Area3D, "wejscie udostepnia DiscoveryArea")
	var discovery := dungeon.get_node("DiscoveryArea") as Area3D
	_check(discovery.collision_mask == 2, "DiscoveryArea wykrywa warstwe kolizji gracza")

	var entrance := dungeon.get_node("EntranceMarker") as Marker3D
	var boss := dungeon.get_node("BossSpawn") as Marker3D
	_check(entrance.position.distance_to(boss.position) >= 18.0, "wejscie i boss wyznaczaja czytelna sciezke")
	_check(absf(boss.position.x) <= 0.1 and boss.position.z < 0.0, "boss stoi w srodku areny")

	var floor_visual := dungeon.get_node_or_null("FloorTiles") as MultiMeshInstance3D
	var wall_visual := dungeon.get_node_or_null("Walls") as MultiMeshInstance3D
	var moss_visual := dungeon.get_node_or_null("MossAccents") as MultiMeshInstance3D
	_check(floor_visual != null and floor_visual.multimesh.instance_count >= 230, "podloga wypelnia korytarz i arene")
	_check(wall_visual != null and wall_visual.multimesh.instance_count >= 150, "mury maja czytelna voxelowa sylwetke")
	_check(moss_visual != null and moss_visual.multimesh.instance_count == 70, "mech pozostaje kontrolowana warstwa dekoracyjna")
	_check(int(dungeon.get_meta("draw_group_count", 99)) <= 6, "zamkniety dungeon uzywa najwyzej szesciu grup rysowania")

	var floor_collision := dungeon.get_node_or_null("DungeonFloorCollision") as StaticBody3D
	var wall_collision := dungeon.get_node_or_null("DungeonShellCollision") as StaticBody3D
	_check(floor_collision != null and floor_collision.get_child_count() == 2, "podloga ma dwie zgrubne kolizje")
	_check(wall_collision != null and wall_collision.get_child_count() <= 96, "sciany i sufit uzywaja scalonych odcinkow kolizji")
	_check(int(dungeon.get_meta("collision_shape_count", 999)) <= 104, "caly zamkniety loch utrzymuje ograniczony budzet kolizji")
	_check(_count_nodes(dungeon) <= 125, "caly dungeon miesci sie w budzecie 125 wezlow")

	var repeated := ZapomnianyGajBuilder.build(host, 44020)
	var varied := ZapomnianyGajBuilder.build(host, 44021)
	_check(dungeon.get_meta("layout_fingerprint") == repeated.get_meta("layout_fingerprint"), "ten sam seed odtwarza identyczny gruz i mech")
	_check(dungeon.get_meta("layout_fingerprint") != varied.get_meta("layout_fingerprint"), "inny seed zmienia lekkie dekoracje")

	if _failures.is_empty():
		print("CUBEFORGE_ZAPOMNIANY_GAJ_OK checks=%d nodes=%d" % [_checks, _count_nodes(dungeon)])
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("CUBEFORGE_ZAPOMNIANY_GAJ_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)


func _count_nodes(node: Node) -> int:
	var count := 1
	for child in node.get_children():
		count += _count_nodes(child)
	return count


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS: ", message)
	else:
		_failures.append("ZAPOMNIANY_GAJ: %s" % message)
