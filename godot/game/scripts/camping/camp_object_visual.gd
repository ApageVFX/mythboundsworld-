class_name MythboundsCampObjectVisual
extends RefCounted

## Small voxel silhouettes grouped by material. A complete camp object uses at
## most three MultiMesh draw groups and never owns a process callback.

const VoxelMaterials := preload("res://scripts/materials/voxel_material_library.gd")
const MAX_DRAW_GROUPS := 3

static var _mesh_cache: Dictionary = {}
static var _preview_materials: Dictionary = {}


static func build(parent: Node3D, camp_type: String) -> Node3D:
	var root := Node3D.new()
	root.name = "CampObjectVisual"
	parent.add_child(root)
	var groups := _groups_for(camp_type)
	var part_count := 0
	for group_value in groups:
		var group: Dictionary = group_value
		var transforms: Array[Transform3D] = group.transforms
		part_count += transforms.size()
		_add_multimesh(root, str(group.name), str(group.material_kind), group.color, transforms)
	root.set_meta("camp_type", camp_type)
	root.set_meta("draw_group_count", groups.size())
	root.set_meta("part_count", part_count)
	return root


static func set_preview_state(root: Node3D, preview_enabled: bool, placement_valid: bool) -> void:
	if not is_instance_valid(root):
		return
	var override_material: Material
	if preview_enabled:
		override_material = _preview_material(placement_valid)
	for child in root.get_children():
		if child is GeometryInstance3D:
			(child as GeometryInstance3D).material_override = override_material


static func set_enabled(root: Node3D, enabled: bool) -> void:
	if is_instance_valid(root):
		root.visible = enabled


static func clear_cache() -> void:
	_mesh_cache.clear()
	_preview_materials.clear()


static func _groups_for(camp_type: String) -> Array[Dictionary]:
	match camp_type:
		"campfire": return _campfire_groups()
		"bedroll": return _bedroll_groups()
		"tent": return _tent_groups()
	return []


static func _campfire_groups() -> Array[Dictionary]:
	var wood: Array[Transform3D] = []
	var stone: Array[Transform3D] = []
	var flame: Array[Transform3D] = []
	_append_box(wood, Vector3(0, 0.12, 0), Vector3(1.10, 0.16, 0.18), 0.0, 0.55)
	_append_box(wood, Vector3(0, 0.13, 0), Vector3(1.10, 0.16, 0.18), 0.0, -0.55)
	_append_box(wood, Vector3(0, 0.17, 0), Vector3(0.78, 0.14, 0.16), 0.0, 1.57)
	for index in range(8):
		var angle := TAU * float(index) / 8.0
		_append_box(stone, Vector3(cos(angle) * 0.67, 0.11, sin(angle) * 0.67), Vector3(0.26, 0.20, 0.24), 0.0, -angle)
	_append_box(flame, Vector3(0, 0.47, 0), Vector3(0.38, 0.62, 0.30), 0.16)
	_append_box(flame, Vector3(0.08, 0.76, 0.02), Vector3(0.22, 0.40, 0.20), -0.18)
	return [
		{"name": "Wood", "material_kind": "wood", "color": Color("6f4329"), "transforms": wood},
		{"name": "Stones", "material_kind": "ore", "color": Color("7b817c"), "transforms": stone},
		{"name": "Flame", "material_kind": "crystal", "color": Color("f28c35"), "transforms": flame},
	]


static func _bedroll_groups() -> Array[Dictionary]:
	var fabric: Array[Transform3D] = []
	var accents: Array[Transform3D] = []
	_append_box(fabric, Vector3(0, 0.09, 0), Vector3(1.20, 0.16, 2.05))
	_append_box(fabric, Vector3(0, 0.19, -0.78), Vector3(1.08, 0.22, 0.42))
	_append_box(fabric, Vector3(0, 0.18, 0.18), Vector3(1.06, 0.08, 0.86))
	_append_box(accents, Vector3(0, 0.19, 0.62), Vector3(1.23, 0.07, 0.12))
	_append_box(accents, Vector3(0, 0.19, -0.30), Vector3(1.23, 0.07, 0.12))
	return [
		{"name": "Bedroll", "material_kind": "fabric", "color": Color("596f78"), "transforms": fabric},
		{"name": "Straps", "material_kind": "wood", "color": Color("9b7147"), "transforms": accents},
	]


static func _tent_groups() -> Array[Dictionary]:
	var canvas: Array[Transform3D] = []
	var poles: Array[Transform3D] = []
	var trim: Array[Transform3D] = []
	_append_box(canvas, Vector3(-0.63, 0.72, 0), Vector3(0.10, 1.68, 2.30), -0.67)
	_append_box(canvas, Vector3(0.63, 0.72, 0), Vector3(0.10, 1.68, 2.30), 0.67)
	_append_box(poles, Vector3(0, 0.80, -1.12), Vector3(0.10, 1.75, 0.10))
	_append_box(poles, Vector3(0, 0.80, 1.12), Vector3(0.10, 1.75, 0.10))
	_append_box(poles, Vector3(0, 1.55, 0), Vector3(0.10, 0.10, 2.45))
	_append_box(trim, Vector3(0, 0.05, 0), Vector3(1.65, 0.08, 2.10))
	_append_box(trim, Vector3(0, 0.78, -1.17), Vector3(0.18, 1.42, 0.08))
	return [
		{"name": "Canvas", "material_kind": "fabric", "color": Color("9a7652"), "transforms": canvas},
		{"name": "Poles", "material_kind": "wood", "color": Color("5f3b27"), "transforms": poles},
		{"name": "Trim", "material_kind": "fabric", "color": Color("5d4a3d"), "transforms": trim},
	]


static func _append_box(transforms: Array[Transform3D], position: Vector3, size: Vector3, rotation_z: float = 0.0, rotation_y: float = 0.0) -> void:
	var basis := Basis(Vector3.FORWARD, rotation_z).rotated(Vector3.UP, rotation_y).scaled(size)
	transforms.append(Transform3D(basis, position))


static func _add_multimesh(root: Node3D, node_name: String, material_kind: String, tint: Color, transforms: Array[Transform3D]) -> void:
	var cache_key := "%s:%s" % [material_kind, tint.to_html()]
	var mesh: BoxMesh
	if _mesh_cache.has(cache_key):
		mesh = _mesh_cache[cache_key]
	else:
		mesh = BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = VoxelMaterials.create_material(material_kind, tint, 8)
		_mesh_cache[cache_key] = mesh
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(instance)


static func _preview_material(valid: bool) -> StandardMaterial3D:
	var key := "valid" if valid else "invalid"
	if _preview_materials.has(key):
		return _preview_materials[key]
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.25, 0.95, 0.58, 0.55) if valid else Color(1.0, 0.28, 0.24, 0.55)
	material.no_depth_test = false
	_preview_materials[key] = material
	return material
