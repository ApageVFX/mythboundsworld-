extends Node3D
class_name MythboundsProjectileVFX

signal finished

const STYLE_COLORS := {
	"spirit": [Color("#79f2df"), Color("#c8fff0")],
	"healing": [Color("#7cffb2"), Color("#e9fff1")],
	"fire": [Color("#ff7a2f"), Color("#ffd35a")],
	"lightning": [Color("#8edcff"), Color("#fffab8")],
	"water": [Color("#52bfe8"), Color("#b8f3ff")],
	"earth": [Color("#a19a78"), Color("#e0d5a2")],
	"void": [Color("#9a65ff"), Color("#efc8ff")],
}

var start_position := Vector3.ZERO
var end_position := Vector3.ZERO
var style_id := "spirit"
var duration := 0.22
var arc_height := 0.05
var size := 0.16

var _elapsed := 0.0
var _core: MeshInstance3D
var _trail: MeshInstance3D


func _init() -> void:
	set_process(false)


static func spawn(parent: Node, from_position: Vector3, to_position: Vector3, style := "spirit", options := {}) -> Node3D:
	var projectile: Node3D = load("res://scripts/visuals/projectile_vfx.gd").new()
	if is_instance_valid(parent):
		parent.add_child(projectile)
	projectile.configure(from_position, to_position, style, options)
	return projectile


static func spawn_beam(parent: Node, from_position: Vector3, to_position: Vector3, style := "lightning", options := {}) -> Node3D:
	var root := Node3D.new()
	root.name = "ProjectileBeamVFX_%s" % style
	if is_instance_valid(parent):
		parent.add_child(root)
	root.global_position = from_position.lerp(to_position, 0.5)
	var delta := to_position - from_position
	var length := maxf(0.05, delta.length())
	var colors := _colors_for_style(style)
	var thickness := float(options.get("thickness", 0.06))
	var segment_count := maxi(1, int(options.get("segments", 3)))
	for index in range(segment_count):
		var segment := _box(Vector3(thickness, thickness, length / float(segment_count) * 0.82), colors[index % colors.size()], 2.2)
		segment.position.z = -length * 0.5 + (float(index) + 0.5) * length / float(segment_count)
		segment.position.x = sin(float(index) * 1.73) * thickness * 2.0
		root.add_child(segment)
	if delta.length_squared() > 0.001:
		root.look_at(to_position, Vector3.UP)
	var life := float(options.get("duration", 0.2))
	var tween := root.create_tween()
	tween.tween_interval(life)
	tween.tween_property(root, "scale", Vector3(1.0, 1.0, 0.15), 0.08)
	tween.tween_callback(root.queue_free)
	return root


static func spawn_impact(parent: Node, at: Vector3, style := "spirit", options := {}) -> Node3D:
	var root := Node3D.new()
	root.name = "ProjectileImpactVFX_%s" % style
	if is_instance_valid(parent):
		parent.add_child(root)
	root.global_position = at
	var colors := _colors_for_style(style)
	var cube_count := maxi(3, int(options.get("cubes", 5)))
	var radius := float(options.get("radius", 0.34))
	for index in range(cube_count):
		var angle := TAU * float(index) / float(cube_count)
		var cube := _box(Vector3.ONE * float(options.get("size", 0.09)), colors[index % colors.size()], 1.8)
		cube.position = Vector3(cos(angle) * radius, sin(float(index) * 2.1) * 0.06, sin(angle) * radius)
		root.add_child(cube)
	var tween := root.create_tween()
	tween.set_parallel(true)
	tween.tween_property(root, "scale", Vector3(1.8, 1.8, 1.8), 0.18)
	for child in root.get_children():
		if child is GeometryInstance3D:
			tween.tween_property(child, "transparency", 1.0, 0.18)
	tween.chain().tween_callback(root.queue_free)
	return root


static func spawn_ring(parent: Node, at: Vector3, style := "spirit", options := {}) -> Node3D:
	var root := Node3D.new()
	root.name = "ProjectileRingVFX_%s" % style
	if is_instance_valid(parent):
		parent.add_child(root)
	root.global_position = at
	var colors := _colors_for_style(style)
	var ring := _torus(colors[0], 1.7)
	(ring.mesh as TorusMesh).inner_radius = float(options.get("inner_radius", 0.42))
	(ring.mesh as TorusMesh).outer_radius = float(options.get("outer_radius", 0.5))
	ring.rotation.x = PI * 0.5
	root.add_child(ring)
	var scale_target := float(options.get("scale", 3.5))
	var life := float(options.get("duration", 0.34))
	var tween := root.create_tween()
	tween.set_parallel(true)
	tween.tween_property(root, "scale", Vector3(scale_target, scale_target, scale_target), life)
	tween.tween_property(ring, "transparency", 1.0, life)
	tween.chain().tween_callback(root.queue_free)
	return root


func configure(from_position: Vector3, to_position: Vector3, style := "spirit", options := {}) -> void:
	start_position = from_position
	end_position = to_position
	style_id = style
	duration = maxf(0.05, float(options.get("duration", duration)))
	arc_height = maxf(0.0, float(options.get("arc_height", arc_height)))
	size = maxf(0.04, float(options.get("size", size)))
	name = "ProjectileVFX_%s" % style_id
	global_position = start_position
	_build_visuals()
	set_process(true)


func _process(delta: float) -> void:
	_elapsed += delta
	var ratio := clampf(_elapsed / duration, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - ratio, 2.0)
	var next_position := start_position.lerp(end_position, eased)
	next_position.y += sin(ratio * PI) * arc_height
	global_position = next_position
	if is_instance_valid(_trail):
		var distance_left := maxf(0.04, global_position.distance_to(start_position.lerp(end_position, clampf(ratio - 0.18, 0.0, 1.0))))
		_trail.scale.z = distance_left
	if ratio >= 1.0:
		set_process(false)
		finished.emit()
		queue_free()


func _build_visuals() -> void:
	var colors := _colors_for_style(style_id)
	_core = _box(Vector3.ONE * size, colors[0], 2.0)
	_core.name = "Core"
	add_child(_core)
	var accent := _box(Vector3.ONE * size * 0.55, colors[1], 2.5)
	accent.name = "Accent"
	accent.position = Vector3(size * 0.18, size * 0.18, -size * 0.12)
	add_child(accent)
	if style_id == "lightning":
		_trail = _box(Vector3(size * 0.38, size * 0.38, 1.0), colors[1], 2.8)
	else:
		_trail = _box(Vector3(size * 0.32, size * 0.32, 1.0), colors[0], 1.35)
	_trail.name = "Trail"
	_trail.position.z = size * 1.2
	add_child(_trail)
	var direction := end_position - start_position
	if direction.length_squared() > 0.001:
		look_at(end_position, Vector3.UP)


static func _colors_for_style(style: String) -> Array:
	if STYLE_COLORS.has(style):
		return STYLE_COLORS[style]
	return STYLE_COLORS["spirit"]


static func _box(extents: Vector3, color: Color, emission := 1.5) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = extents
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.material_override = _material(color, emission)
	return instance


static func _torus(color: Color, emission := 1.5) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.material_override = _material(color, emission)
	return instance


static func _material(color: Color, emission := 1.5) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = emission
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.62
	return material
