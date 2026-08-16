extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node("KostkaDB")
	var from_string: Dictionary = database.parse_item_color_map('{"#111111":"#31536b"}')
	var from_dictionary: Dictionary = database.parse_item_color_map({"#EEEEEE": "#91BAC0"})
	_check(str(from_string.get("#111111", "")) == "#31536b", "JSON color map is parsed")
	_check(str(from_dictionary.get("#eeeeee", "")) == "#91bac0", "dictionary colors are normalized")

	var asset := {
		"id": "palette_variant_test_asset",
		"voxel_scale": 0.1,
		"voxels": [
			{"position": [0, 0, 0], "color": "#111111"},
			{"position": [1, 0, 0], "color": "#eeeeee"},
		]
	}
	var base_mesh: ArrayMesh = database.build_voxel_mesh(asset)
	var variant_mesh: ArrayMesh = database.build_voxel_mesh(asset, -1.0, from_string)
	var cached_variant: ArrayMesh = database.build_voxel_mesh(asset, -1.0, from_string)
	_check(base_mesh.get_surface_count() == 2, "base model keeps both material surfaces")
	_check(variant_mesh.get_surface_count() == base_mesh.get_surface_count(), "palette changes materials without changing geometry")
	_check(variant_mesh != base_mesh, "base and recolored variants use separate cache entries")
	_check(cached_variant == variant_mesh, "same palette reuses cached mesh")
	var base_material := base_mesh.surface_get_material(0) as StandardMaterial3D
	var variant_material := variant_mesh.surface_get_material(0) as StandardMaterial3D
	_check(base_material != null and variant_material != null and base_material.albedo_color != variant_material.albedo_color, "mapped color reaches the voxel material")

	var original_assets: Array = database.project.get("assets", {}).get("models", []).duplicate(true)
	var original_items: Array = database.project.get("data", {}).get("items", []).duplicate(true)
	database.project.assets.models.append({
		"id": "palette_variant_test_asset",
		"ref": "cubeforge://models/palette_variant_test_asset",
		"voxel_scale": 0.1,
		"voxels": asset.voxels,
	})
	database.project.data.items.append({
		"id": "palette_variant_test_item",
		"name": "Palette Variant Test",
		"model": "cubeforge://models/palette_variant_test_asset",
		"base_item": "base_gloves",
		"palette": "glebinowa_stal",
		"color_map": '{"#111111":"#31536b"}',
	})
	database._build_indexes()
	var instance: MeshInstance3D = database.create_item_model("palette_variant_test_item")
	_check(instance.mesh != null, "generated item creates a runtime mesh")
	_check(str(instance.get_meta("base_item", "")) == "base_gloves", "generated item preserves its base item metadata")
	_check(str(instance.get_meta("palette", "")) == "glebinowa_stal", "generated item exposes palette metadata")
	instance.free()
	database.project.assets.models = original_assets
	database.project.data.items = original_items
	database._build_indexes()

	if failures.is_empty():
		print("ITEM_PALETTE_VARIANT_TEST_OK checks=10")
		quit(0)
	else:
		print("ITEM_PALETTE_VARIANT_TEST_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
