extends SceneTree

const Builder = preload("res://scripts/purrian_avatar_builder.gd")

var failures: Array[String] = []


func _initialize() -> void:
	var catalog_file := FileAccess.get_file_as_string("res://data/purrian_avatar_catalog.json")
	var catalog_data: Variant = JSON.parse_string(catalog_file)
	_check(catalog_data is Dictionary, "katalog wariantow jest poprawnym JSON")
	if catalog_data is Dictionary:
		_check((catalog_data.get("faces", []) as Array).size() == 20, "katalog nazywa 20 twarzy")
		_check((catalog_data.get("hairstyles", []) as Array).size() == 20, "katalog nazywa 20 fryzur")
		_check((catalog_data.get("palettes", []) as Array).size() == 5, "piec gotowych palet Purrian")
	var catalog: Dictionary = Builder.get_supported_options()
	_check(int(catalog.get("hair_variants", 0)) == 20, "20 wariantow fryzur")
	_check(int(catalog.get("face_variants", 0)) == 20, "20 wariantow twarzy")
	_check((catalog.get("body_types", []) as Array).size() == 2, "dwa typy sylwetki")

	var compact: Node3D = Builder.build_avatar({
		"name": "PurrianCompact",
		"body_type": 1,
		"face_index": 19,
		"hair_index": 19,
		"show_chest": true,
		"show_sword": true,
		"show_shield": false,
	})
	root.add_child(compact)
	_check(bool(compact.get_meta("cube_forge_avatar", false)), "znacznik modelu CubeForge")
	_check(str(compact.get_meta("race_id", "")) == "purrianie", "rasa Purrianie")
	_check(str(compact.get_meta("visual_id", "")) == "purrian_fine_voxel_avatar_v2", "nowa wersja wizualna fine voxel")
	_check(int(compact.get_meta("body_type", 0)) == 1, "body type 1")
	_check(compact.get_node_or_null("Body/Tail09") != null, "dziewieciosegmentowy lagodny ogon")
	_check(compact.get_node_or_null("Body/LeftEarTip") != null, "modularne uszy")
	_check(compact.get_node_or_null("Body/LeftEarInnerBase") != null, "uszy maja drobne wewnetrzne piksele")
	_check(compact.get_node_or_null("Body/LeftFinger01") != null, "lapki maja male voxelowe palce")
	_check(compact.get_node_or_null("Body/Belly") == null and compact.get_node_or_null("Body/Undertunic") != null, "postac nie ma jasnego brzucha przypominajacego gola klatke")
	_check(compact.get_node_or_null("Body/MuzzleLeftPad") != null and compact.get_node_or_null("Body/MuzzleRightPad") != null, "koci pysk ma policzki/poduszeczki")
	_check(compact.get_node_or_null("Hair") != null and compact.get_node("Hair").get_child_count() >= 4, "proceduralna fryzura")
	_check(compact.get_node_or_null("Face/LeftEye") != null, "plaskie oczy")
	_check(compact.get_node_or_null("Face/LeftEyeTop") != null and compact.get_node_or_null("Face/LeftEyeRight") != null, "oczy sa okragla voxelowa mozaika")
	_check(compact.get_node_or_null("Face/LeftEyeTopLeft") != null and compact.get_node_or_null("Face/LeftEyeBottomRight") != null, "oczy maja narozniki okregu")
	_check(compact.get_node_or_null("Face/LeftEyeSpark") != null, "oczy maja plaskie swietliste piksele")
	_check(compact.get_node_or_null("Face/LeftWhisker01") != null, "twarz ma delikatne plaskie wasy")
	var left_eye := compact.get_node_or_null("Face/LeftEye") as MeshInstance3D
	if left_eye != null and left_eye.mesh is BoxMesh:
		_check((left_eye.mesh as BoxMesh).size.z <= 0.0141, "oczy nie sa wypukle")
		var material := (left_eye.mesh as BoxMesh).material as StandardMaterial3D
		_check(material != null and material.emission_enabled, "zolte oczy maja wlaczony emission")
		var nose := compact.get_node_or_null("Face/Nose") as Node3D
		_check(nose != null and left_eye.position.y > nose.position.y + 0.14, "oczy sa wysoko na twarzy")
	_check(Builder.get_equipment(compact, &"chest"), "napierśnik wlaczony")
	_check(compact.get_node_or_null("Equipment/Chest/PaddedTunic") != null and compact.get_node_or_null("Equipment/Chest/ArmorSkirt") != null, "postac jest ubrana w pelna zbroje startowa")
	_check(compact.get_node_or_null("Equipment/Chest/LeftRivet01") == null and compact.get_node_or_null("Equipment/Chest/RightRivet01") == null, "zbroja nie ma symetrycznych nitow na klatce")
	_check(Builder.get_equipment(compact, &"sword"), "miecz wlaczony")
	_check(not Builder.get_equipment(compact, &"shield"), "tarcza domyslnie ukryta")
	_check(Builder.set_equipment(compact, &"shield", true), "mozna wlaczyc tarcze")
	_check(compact.get_node("Equipment/Shield").visible, "tarcza staje sie widoczna")
	_check(Builder.set_equipment(compact, &"sword", false), "mozna zdjac miecz")
	_check(not compact.get_node("Equipment/Sword").visible, "miecz staje sie niewidoczny")

	var slim: Node3D = Builder.build_avatar({"body_type": 2, "face_index": 41, "hair_index": 42})
	root.add_child(slim)
	_check(int(slim.get_meta("body_type", 0)) == 2, "body type 2")
	_check(int(slim.get_meta("face_index", -1)) == 1, "indeks twarzy zawija sie do zakresu")
	_check(int(slim.get_meta("hair_index", -1)) == 2, "indeks fryzury zawija sie do zakresu")
	var compact_head := compact.get_node("Body/Head") as Node3D
	var slim_head := slim.get_node("Body/Head") as Node3D
	_check(slim_head.position.y > compact_head.position.y, "body type 2 jest smuklejszy i wyzszy")
	_check(int(compact.get_meta("detail_box_count", 0)) == _mesh_count(compact), "metadata zapisuje liczbe drobnych bryl")
	_check(_mesh_count(compact) >= 88, "model ma szczegolowosc wyzsza od placeholdera")

	compact.queue_free()
	slim.queue_free()
	if failures.is_empty():
		print("PURRIAN_AVATAR_TEST_OK")
		quit(0)
	else:
		for failure in failures:
			printerr("FAIL: " + failure)
		quit(1)


func _mesh_count(node: Node) -> int:
	var count := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		count += _mesh_count(child)
	return count


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		failures.append(label)
