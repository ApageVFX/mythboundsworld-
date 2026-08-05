extends SceneTree

const Atmosphere = preload("res://scripts/world/atmosphere_system.gd")
const ToonProfile = preload("res://scripts/materials/toon_material_profile.gd")
const VoxelMaterials = preload("res://scripts/materials/voxel_material_library.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var stage := Node3D.new()
	root.add_child(stage)

	var world_environment := WorldEnvironment.new()
	world_environment.environment = Atmosphere.create_environment()
	Atmosphere.apply_time(world_environment.environment, {"minute_of_day": 720.0, "phase": "day"})
	stage.add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color("#ffe0b0")
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	stage.add_child(sun)

	_add_box(stage, Vector3(32.0, 0.5, 24.0), Vector3(0.0, -0.25, 0.0), VoxelMaterials.create_material("grass", Color("#6aad58"), 8))
	for z in range(-4, 5):
		for x in range(-6, 7):
			var height := 0.45 + float(posmod(x * 7 + z * 11, 4)) * 0.32
			_add_box(stage, Vector3(1.8, height, 1.8), Vector3(x * 1.85, height * 0.5, z * 1.85), VoxelMaterials.create_material("stone", Color("#7f948b"), 8))

	# Proste sylwetki pokazuja czy toon pozostaje czytelny na drewnie,
	# lisciach, kamieniu i tkaninie bez pelnej, kosztownej wioski.
	for x in [-8.5, -4.5, 5.5, 9.0]:
		_add_box(stage, Vector3(1.1, 5.2, 1.1), Vector3(x, 3.0, -2.0), VoxelMaterials.create_material("wood", Color("#8b6542"), 8))
		_add_box(stage, Vector3(4.4, 3.3, 4.4), Vector3(x, 6.1, -2.0), VoxelMaterials.create_material("grass", Color("#3f7d4c"), 8))
	_add_box(stage, Vector3(5.8, 3.6, 4.8), Vector3(0.5, 2.3, -4.0), VoxelMaterials.create_material("stone", Color("#9a978d"), 8))
	_add_box(stage, Vector3(6.6, 0.6, 5.6), Vector3(0.5, 4.4, -4.0), VoxelMaterials.create_material("fabric", Color("#b45c55"), 8), Vector3(0.0, 0.0, 8.0))
	_add_box(stage, Vector3(1.0, 2.6, 0.5), Vector3(0.5, 1.8, -1.55), VoxelMaterials.create_material("wood", Color("#5f4430"), 8))

	var camera := Camera3D.new()
	camera.position = Vector3(18.0, 14.0, 22.0)
	camera.fov = 58.0
	camera.far = 200.0
	stage.add_child(camera)
	camera.look_at(Vector3(0.0, 2.5, -2.0), Vector3.UP)
	camera.current = true

	for _frame in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var environment := world_environment.environment
	_check(environment.ambient_light_energy >= 0.62, "visual profile exposes readable shadow detail")
	var sample_material := VoxelMaterials.create_material("stone")
	_check(sample_material.diffuse_mode == BaseMaterial3D.DIFFUSE_TOON, "visual sample uses toon diffuse bands")
	var screenshot_path := "user://mythbounds_toon_lighting.png"
	_check(root.get_texture().get_image().save_png(screenshot_path) == OK, "toon lighting screenshot saves")
	print("MYTHBOUNDS_TOON_LIGHTING_PATH=", ProjectSettings.globalize_path(screenshot_path))

	stage.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_TOON_LIGHTING_VISUAL_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_TOON_LIGHTING_VISUAL_FAILED: ", failures)
		quit(1)


func _add_box(parent: Node3D, size: Vector3, position: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = position
	instance.rotation_degrees = rotation
	parent.add_child(instance)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
