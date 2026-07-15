extends SceneTree

const GatheringNode = preload("res://scripts/gathering/gathering_resource_node.gd")
var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#91c8d4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f1ecd0")
	env.ambient_light_energy = 1.1
	environment.environment = env
	world.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52, -28, 0)
	light.light_energy = 1.2
	world.add_child(light)
	var ground := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(14, .25, 6)
	ground.mesh = ground_mesh
	ground.position.y = -.15
	world.add_child(ground)
	var kinds := ["meadow_herb", "ember_bloom", "moonleaf", "heartwood_bloom", "natural_spring", "village_well"]
	for index in range(kinds.size()):
		var node = GatheringNode.create_from_definition({"id":"visual_%s" % kinds[index],"display_name":str(kinds[index]).capitalize(),"visual_kind":kinds[index],"yields":[{"item_id":"fiolka_wody","min_count":1,"max_count":1,"chance":1.0}]}, "visual_%s_0" % kinds[index])
		node.add_to_group("living_regions_visual_resources")
		world.add_child(node)
		node.position = Vector3(-5.0 + index * 2.0, 0.05, 0)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(0, 5.0, 9.5)
	camera.look_at(Vector3(0, .45, 0), Vector3.UP)
	camera.current = true
	var label := Label.new()
	label.text = "MYTHBOUNDS 0.33  ·  LIVING REGIONS  ·  HERBS, SPRING & FIRST HEARTH WELL"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_outline_color", Color("#15262a"))
	label.add_theme_constant_override("outline_size", 6)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.position.y = 22
	root.add_child(label)
	for _frame in range(20): await process_frame
	await RenderingServer.frame_post_draw
	var path := "user://mythbounds_living_regions_033.png"
	_check(root.get_texture().get_image().save_png(path) == OK, "Living Regions report screenshot saves")
	for node in get_nodes_in_group("living_regions_visual_resources"):
		var visual := node.get_node_or_null("GatheringVisual")
		_check(visual != null and int(visual.get_meta("draw_group_count", 99)) <= 3, "%s remains within three draw groups" % node.resource_type)
	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_LIVING_REGIONS_VISUAL_OK path=%s" % ProjectSettings.globalize_path(path))
		quit(0)
	else:
		quit(1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error(label)
