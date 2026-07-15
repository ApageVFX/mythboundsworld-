extends SceneTree

const PatrolEnemy := preload("res://scripts/encounters/patrol_enemy.gd")
const PatrolTactics := preload("res://scripts/encounters/patrol_tactics_controller.gd")
const PatrolVisual := preload("res://scripts/encounters/patrol_enemy_visual.gd")

class TargetDummy:
	extends Node3D
	func take_damage(_amount: float) -> void: pass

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
	env.background_color = Color("#8fc8d6")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f5ebce")
	env.ambient_light_energy = 1.15
	environment.environment = env
	world.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -22, 0)
	light.light_energy = 1.25
	world.add_child(light)
	var ground := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(11, .25, 5.5)
	ground.mesh = ground_mesh
	ground.position.y = -.15
	world.add_child(ground)

	var target := TargetDummy.new()
	target.add_to_group("player")
	world.add_child(target)
	target.position = Vector3(0, 0, -4)
	var controller: Node = PatrolTactics.new()
	controller.configure({"group_id":"visual_patrol","tactic_profile":"coordinated_patrol"})
	world.add_child(controller)
	var definitions := [
		{"stable_id":"visual_warrior","class_id":"warrior","role":"leader","tactical_role":"vanguard","group_id":"visual_patrol","member_index":0,"ability_loadout":"shield_wall|power_strike"},
		{"stable_id":"visual_hunter","class_id":"hunter","role":"ranged","tactical_role":"skirmisher","group_id":"visual_patrol","member_index":1,"ability_loadout":"pinning_shot|quick_volley"},
		{"stable_id":"visual_mage","class_id":"mage","role":"caster","tactical_role":"artillery","group_id":"visual_patrol","member_index":2,"ability_loadout":"arc_burst|frost_nova"},
	]
	for index in range(definitions.size()):
		var member: Node3D = PatrolEnemy.new()
		member.configure(definitions[index])
		world.add_child(member)
		member.position = Vector3(-2.4 + index * 2.4, 0.05, 0)
		member.set_physics_process(false)
		controller.register_member(member)
	controller.activate(target, Vector3.ZERO)

	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(0, 3.25, 8.2)
	camera.look_at(Vector3(0, 1.05, 0), Vector3.UP)
	camera.current = true
	var title := Label.new()
	title.text = "MYTHBOUNDS 0.34  ·  COORDINATED CLASS PATROL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_outline_color", Color("#15262a"))
	title.add_theme_constant_override("outline_size", 6)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.position.y = 24
	root.add_child(title)
	var roles := Label.new()
	roles.text = "VANGUARD  ·  SKIRMISHER  ·  ARTILLERY\nshared target  ·  class abilities  ·  group retreat"
	roles.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	roles.add_theme_font_size_override("font_size", 15)
	roles.add_theme_color_override("font_color", Color("#eff8e9"))
	roles.add_theme_color_override("font_outline_color", Color("#15262a"))
	roles.add_theme_constant_override("outline_size", 5)
	roles.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	roles.position.y = -82
	root.add_child(roles)

	for _frame in range(20): await process_frame
	await RenderingServer.frame_post_draw
	var path := "user://mythbounds_patrol_tactics_034.png"
	_check(root.get_texture().get_image().save_png(path) == OK, "patrol tactics report screenshot saves")
	var patrol_nodes := get_nodes_in_group("class_patrol_enemy")
	_check(patrol_nodes.size() == 3, "visual evidence contains three class members")
	for member in patrol_nodes:
		var visual := member.get_node_or_null("PatrolVisual")
		_check(visual != null and int(visual.get_meta("draw_group_count", 99)) <= PatrolVisual.MAX_DRAW_GROUPS, "%s stays within the draw budget" % member.class_id)
	_check(str(controller.get_runtime_snapshot().mode) == "engage", "visual patrol is under the shared engage order")
	world.queue_free()
	title.queue_free()
	roles.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_PATROL_TACTICS_VISUAL_OK path=%s" % ProjectSettings.globalize_path(path))
		quit(0)
	else:
		quit(1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error(label)
