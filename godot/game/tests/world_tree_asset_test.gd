extends SceneTree

const ChunkWorld := preload("res://scripts/world/chunk_world.gd")

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node("KostkaDB")
	var asset: Dictionary = database.get_model_asset("cubeforge://models/drzewo_bazowe")
	_check(not asset.is_empty(), "published tree is available through CubeForge data bridge")
	_check(str(asset.get("category", "")) == "tree", "asset keeps the tree category")
	_check(int(asset.get("voxel_count", 0)) == 17195, "recovered tree contains all 17195 voxels")
	var biome: Dictionary = database.get_entry("biomes", "purrian_meadow")
	_check(str(biome.get("tree_models", "")) == "cubeforge://models/drzewo_bazowe", "Purrian Meadow references the published tree")

	var started_at := Time.get_ticks_msec()
	var mesh: ArrayMesh = database.build_voxel_mesh(asset)
	var build_msec := Time.get_ticks_msec() - started_at
	var vertex_count := 0
	for surface_index in range(mesh.get_surface_count()):
		vertex_count += mesh.surface_get_array_len(surface_index)
	_check(mesh.get_surface_count() == 4, "greedy mesh preserves four authored colours")
	_check(vertex_count > 0 and vertex_count < 17195 * 6, "same-colour faces are merged far below per-voxel geometry")
	var bounds := mesh.get_aabb().size
	_check(bounds.is_equal_approx(Vector3(3.12, 4.32, 3.12)), "mesh keeps the authored physical dimensions")

	var host := Node3D.new()
	root.add_child(host)
	var world = ChunkWorld.attach(host, null, 70421, {
		"active_chunks": 1,
		"decorations_per_chunk": 30,
		"tree_scale_min": 1.35,
		"tree_scale_max": 1.70,
	})
	while int(world.get_stats().pending_chunks) > 0:
		world.process_pending(4)
	await process_frame
	var stats: Dictionary = world.get_stats()
	_check(bool(stats.custom_tree_mesh), "chunk world uses the authored voxel tree mesh")
	_check(str(stats.tree_model_ref) == "cubeforge://models/drzewo_bazowe", "world reports the selected tree reference")
	var tree_instances := 0
	for candidate in world.find_children("Trees*", "MultiMeshInstance3D", true, false):
		var instance := candidate as MultiMeshInstance3D
		if is_instance_valid(instance) and instance.multimesh != null:
			tree_instances += instance.multimesh.instance_count
	_check(tree_instances > 0, "tree instances are visible in streamed world detail")
	var rng := RandomNumberGenerator.new()
	rng.seed = 70421
	var authored_transforms: Array[Transform3D] = world._make_decoration_transforms(rng, Vector2i.ZERO).trees
	if not authored_transforms.is_empty():
		var scale := authored_transforms[0].basis.get_scale().abs().x
		print("TREE_INSTANCE_SCALE value=%.4f configured=%.2f..%.2f" % [scale, float(stats.tree_scale_min), float(stats.tree_scale_max)])
		_check(scale >= 1.35 and scale <= 1.70, "world trees use the larger configured scale range")

	print("TREE_MESH_METRICS voxels=%d vertices=%d surfaces=%d build_ms=%d" % [
		int(asset.get("voxel_count", 0)), vertex_count, mesh.get_surface_count(), build_msec
	])
	world.clear()
	host.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_WORLD_TREE_ASSET_OK checks=%d" % checks)
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
