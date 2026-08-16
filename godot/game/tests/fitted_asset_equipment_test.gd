extends SceneTree

const Factory := preload("res://scripts/avatar/character_avatar_factory.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node("KostkaDB")
	var original_assets: Array = database.project.get("assets", {}).get("models", []).duplicate(true)
	var original_items: Array = database.project.get("data", {}).get("items", []).duplicate(true)
	database.project.assets.models.append({
		"id": "fitted_test_armor",
		"ref": "cubeforge://models/fitted_test_armor",
		"voxel_scale": 0.1,
		"voxels": [
			{"position": [0, 0, 0], "color": "#202830"},
			{"position": [1, 0, 0], "color": "#202830"},
			{"position": [0, 1, 0], "color": "#d8b858"},
			{"position": [1, 1, 1], "color": "#d8b858"},
		],
	})
	database.project.data.items.append({
		"id": "fitted_test_helm", "name": "Fitted Test Helm", "kind": "armor",
		"slot": "head", "model": "cubeforge://models/fitted_test_armor",
		"model_slots": "helmet", "color_map": "{\"#202830\":\"#31536b\"}",
	})
	database.project.data.items.append({
		"id": "fitted_test_gloves", "name": "Fitted Test Gloves", "kind": "armor",
		"slot": "hands", "model": "cubeforge://models/fitted_test_armor",
	})
	database._build_indexes()

	var avatar := Factory.build_avatar({"race": "purrianie", "gender": "male", "body_type": 1}, database)
	root.add_child(avatar)
	var count := Factory.sync_equipment(avatar, database, {
		"head": "fitted_test_helm", "hands": "fitted_test_gloves",
	})
	var helmet := avatar.find_child("Fitted_helmet", true, false) as MeshInstance3D
	var left := avatar.find_child("Fitted_glove_l", true, false) as MeshInstance3D
	var right := avatar.find_child("Fitted_glove_r", true, false) as MeshInstance3D
	_check(count == 3, "one authored helmet and a mirrored glove pair attach through the shared factory")
	_check(is_instance_valid(helmet) and bool(helmet.get_meta("fitted_asset", false)), "authored armor uses the fitted-asset runtime path")
	_check(is_instance_valid(helmet) and helmet.scale.x > 0.0 and helmet.scale.y > 0.0, "authored helmet scales into its race fit-box")
	_check(is_instance_valid(left) and is_instance_valid(right), "empty model_slots derives the canonical pair from the item slot")
	_check(is_instance_valid(left) and is_instance_valid(right) and left.scale.x > 0.0 and right.scale.x < 0.0, "right-side authored gear mirrors without a duplicate model")
	_check(is_instance_valid(helmet) and str(helmet.get_meta("palette", "")) == "", "fitted model keeps CubeForge item metadata without inventing a palette")

	avatar.queue_free()
	database.project.assets.models = original_assets
	database.project.data.items = original_items
	database._build_indexes()
	if failures.is_empty():
		print("MYTHBOUNDS_FITTED_ASSET_EQUIPMENT_OK checks=6")
		quit(0)
	else:
		print("MYTHBOUNDS_FITTED_ASSET_EQUIPMENT_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
