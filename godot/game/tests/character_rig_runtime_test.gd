extends SceneTree

var failures := PackedStringArray()
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node("KostkaDB")
	var original_models: Array = database.project.get("assets", {}).get("models", []).duplicate(true)
	var original_rigs: Array = database.project.get("data", {}).get("character_rigs", []).duplicate(true)
	var original_looks: Array = database.project.get("data", {}).get("character_looks", []).duplicate(true)
	var original_items: Array = database.project.get("data", {}).get("items", []).duplicate(true)

	for model_id in ["rig_test_body", "rig_test_head", "rig_test_sword"]:
		database.project.assets.models.append({
			"id": model_id,
			"ref": "cubeforge://models/%s" % model_id,
			"voxel_scale": 0.1,
			"voxels": [
				{"position": [0, 0, 0], "color": "#222222"},
				{"position": [1, 0, 0], "color": "#dddddd"},
			]
		})
	database.project.data.character_rigs = [{
		"id": "purrianie_male_body_type_1_test",
		"name": "Purrian Modular Test",
		"rig_profile": "humanoid",
		"race_id": "purrianie",
		"gender": "male",
		"body_type": "body_type_1",
		"scale": 1.25,
		"parts": {
			"body": {"model": "rig_test_body", "offset": [0, 0, 0]},
			"head": {"model": "rig_test_head", "offset": [0.5, 10, 0], "rotation": [0, 15, 0]},
			"weapon": {"model": "", "offset": [2, 3, 0]},
			"shield": {"model": "", "offset": [-2, 3, 0]},
			"sheath_back": {"model": "", "offset": [0, 6, 1]},
		}
	}]
	database.project.data.character_looks.append({
		"id": "purrian_modular_look_test",
		"name": "Purrian Modular Look",
		"race": "purrianie",
		"gender": "male",
		"body_type": "body_type_1",
		"face_slot": 1,
		"hair_slot": 1,
	})
	database.project.data.character_looks.append({
		"id": "legacy_look_test",
		"name": "Legacy Look",
		"race": "legacy_race",
		"gender": "male",
		"body_type": "body_type_1",
		"body_model": "cubeforge://models/rig_test_body",
	})
	database.project.data.items.append({
		"id": "rig_test_generated_sword",
		"name": "Generated Sword",
		"kind": "weapon",
		"slot": "main_hand",
		"model": "cubeforge://models/rig_test_sword",
		"base_item": "rig_test_sword_base",
		"palette": "kute_zelazo",
		"color_map": '{"#222222":"#31536b"}',
	})
	database._build_indexes()

	var matched: Dictionary = database.find_character_rig("purrianie", "male", "body_type_1")
	_check(str(matched.get("id", "")) == "purrianie_male_body_type_1_test", "race, gender and body type resolve the authored rig")
	var rig: Node3D = database.create_character_rig_model("purrianie_male_body_type_1_test")
	_check(rig.name == "Purrian Modular Test", "runtime rig keeps its authored name")
	_check(rig.scale.is_equal_approx(Vector3.ONE * 1.25), "race scale is applied once at the rig root")
	_check(str(rig.get_meta("race_id", "")) == "purrianie", "rig exposes race metadata")
	_check(is_equal_approx(float(rig.get_meta("voxel_scale", 0.0)), 0.1), "body model defines a shared voxel scale")

	var body := rig.get_node_or_null("body") as Node3D
	var head := rig.get_node_or_null("head") as Node3D
	var weapon := rig.get_node_or_null("weapon") as Node3D
	_check(body != null and body.get_node_or_null("Visual") is MeshInstance3D, "body part creates a mesh below its animation anchor")
	_check(head != null and head.get_node_or_null("Visual") is MeshInstance3D, "head part creates a separate mesh")
	_check(head != null and head.position.is_equal_approx(Vector3(0.05, 1.0, 0.0)), "half-voxel and vertical offsets use the shared voxel scale")
	_check(head != null and is_equal_approx(head.rotation_degrees.y, 15.0), "optional part rotation reaches the runtime anchor")
	_check(weapon != null and weapon.position.is_equal_approx(Vector3(0.2, 0.3, 0.0)), "empty weapon anchor preserves its authored offset")
	_check(rig.find_child("equipment_head", true, false) != null, "head equipment socket is always available")
	_check(rig.find_child("equipment_main_hand", true, false) != null, "main-hand equipment socket is always available")
	_check(rig.find_child("equipment_sheath_back", true, false) != null, "stowed weapon socket is always available")

	var equipped: MeshInstance3D = database.attach_item_to_character_rig(rig, "rig_test_generated_sword")
	_check(equipped != null and equipped.mesh != null, "generated palette item attaches to the modular rig")
	_check(equipped != null and equipped.get_parent().name == "equipment_main_hand", "item slot chooses the stable main-hand socket")
	_check(equipped != null and str(equipped.get_meta("palette", "")) == "kute_zelazo", "attached item keeps generated palette metadata")

	var look: Node3D = database.create_character_look_model("purrian_modular_look_test")
	_check(str(look.get_meta("character_rig", "")) == "purrianie_male_body_type_1_test", "character look automatically selects its matching rig")
	_check(str(look.get_meta("character_look", "")) == "purrian_modular_look_test", "assembled look keeps its stable look ID")
	var legacy: Node3D = database.create_character_look_model("legacy_look_test")
	_check(legacy.get_node_or_null("Body") is MeshInstance3D, "legacy body-face-hair looks remain supported")

	var player_script := load("res://scripts/player.gd")
	var player := player_script.new() as CharacterBody3D
	root.add_child(player)
	var player_visual := player.get("_visual") as Node3D
	_check(player_visual != null and str(player_visual.get_meta("runtime_character_source", "")) == "cubeforge_rig", "player prefers a matching CubeForge rig over the procedural fallback")
	_check(player_visual != null and player_visual.get_node_or_null("leg_l") is Node3D, "player receives modular limb anchors used by movement animation")
	root.remove_child(player)
	player.free()

	rig.free()
	look.free()
	legacy.free()
	database.project.assets.models = original_models
	database.project.data.character_rigs = original_rigs
	database.project.data.character_looks = original_looks
	database.project.data.items = original_items
	database._build_indexes()

	if failures.is_empty():
		print("CHARACTER_RIG_RUNTIME_TEST_OK checks=%d" % checks)
		quit(0)
	else:
		print("CHARACTER_RIG_RUNTIME_TEST_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
