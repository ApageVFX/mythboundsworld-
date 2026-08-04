class_name MythboundsPatrolEnemyVisual
extends RefCounted

## A patrol member is intentionally cheaper than the full player avatar. Every
## colour is one MultiMesh group, so a three-person encounter stays suitable
## for the Compatibility renderer and Intel UHD 620.

const VoxelMaterials := preload("res://scripts/materials/voxel_material_library.gd")
const MAX_DRAW_GROUPS := 6

static var _mesh_cache: Dictionary = {}


static func build(parent: Node3D, class_id: String, role: String, variant: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = "PatrolVisual"
	parent.add_child(root)
	var groups: Array = _groups_for(class_id, role, variant)
	var part_count := 0
	for value in groups:
		var group: Dictionary = value
		var transforms: Array[Transform3D] = group.transforms
		part_count += transforms.size()
		_add_multimesh(root, str(group.name), str(group.material_kind), group.color, transforms)
	root.set_meta("draw_group_count", groups.size())
	root.set_meta("part_count", part_count)
	root.set_meta("class_id", class_id)
	root.set_meta("role", role)
	return root


static func pulse(root: Node3D, color: Color = Color("ffce72")) -> void:
	if not is_instance_valid(root):
		return
	root.set_meta("last_cue_color", color.to_html())
	var tween := root.create_tween()
	tween.tween_property(root, "scale", Vector3(1.08, 0.92, 1.08), 0.07)
	tween.tween_property(root, "scale", Vector3.ONE, 0.12)


static func _groups_for(class_id: String, role: String, variant: int) -> Array:
	var fur: Array[Transform3D] = []
	var light: Array[Transform3D] = []
	var eyes: Array[Transform3D] = []
	var cloth: Array[Transform3D] = []
	var metal: Array[Transform3D] = []
	var magic: Array[Transform3D] = []
	_append_box(fur, Vector3(0, 0.88, 0), Vector3(0.72, 0.72, 0.46))
	_append_box(fur, Vector3(0, 1.55, 0), Vector3(0.70, 0.62, 0.56))
	_append_box(fur, Vector3(-0.25, 1.98, -0.02), Vector3(0.19, 0.30, 0.20), 0.18)
	_append_box(fur, Vector3(0.25, 1.98, -0.02), Vector3(0.19, 0.30, 0.20), -0.18)
	for side in [-1.0, 1.0]:
		_append_box(fur, Vector3(side * 0.48, 0.92, 0), Vector3(0.22, 0.58, 0.24))
		_append_box(light, Vector3(side * 0.20, 0.32, 0.05), Vector3(0.28, 0.48, 0.34))
		_append_box(light, Vector3(side * 0.20, 0.11, 0.14), Vector3(0.33, 0.22, 0.44))
		_append_box(eyes, Vector3(side * 0.16, 1.60, 0.292), Vector3(0.09, 0.12, 0.015))
	_append_box(cloth, Vector3(0, 1.18, 0.25), Vector3(0.78, 0.18, 0.08))
	_append_box(cloth, Vector3(0.23, 0.86, -0.25), Vector3(0.20, 0.55, 0.08), 0.10)
	# One small overhead voxel keeps tactical roles readable without a seventh draw group.
	_append_box(magic, Vector3(0, 2.23, 0), Vector3(0.18, 0.08, 0.18))
	match class_id:
		"hunter":
			_append_box(metal, Vector3(0.52, 0.93, 0.05), Vector3(0.08, 1.12, 0.08), -0.17)
			_append_box(metal, Vector3(0.65, 1.40, 0.05), Vector3(0.08, 0.48, 0.08), -0.65)
			_append_box(metal, Vector3(0.65, 0.46, 0.05), Vector3(0.08, 0.48, 0.08), 0.65)
		"shaman", "mage":
			_append_box(metal, Vector3(0.54, 0.91, 0.02), Vector3(0.10, 1.28, 0.10), -0.08)
			_append_box(magic, Vector3(0.59, 1.58, 0.02), Vector3(0.25, 0.25, 0.25))
			_append_box(magic, Vector3(-0.48, 1.02, 0.16), Vector3(0.17, 0.17, 0.17))
		_:
			_append_box(metal, Vector3(0.52, 0.82, 0.06), Vector3(0.13, 1.05, 0.08), -0.20)
			_append_box(metal, Vector3(-0.54, 0.88, 0.12), Vector3(0.10, 0.62, 0.54))
	var palette := _palette(class_id, role, variant)
	return [
		{"name": "Fur", "material_kind": "fabric", "color": palette.fur, "transforms": fur},
		{"name": "FurLight", "material_kind": "fabric", "color": palette.light, "transforms": light},
		{"name": "Eyes", "material_kind": "crystal", "color": palette.eyes, "transforms": eyes},
		{"name": "Cloth", "material_kind": "fabric", "color": palette.cloth, "transforms": cloth},
		{"name": "Gear", "material_kind": "ore", "color": palette.metal, "transforms": metal},
		{"name": "Magic", "material_kind": "crystal", "color": palette.magic, "transforms": magic},
	].filter(func(group: Dictionary) -> bool: return not (group.transforms as Array).is_empty())


static func _palette(class_id: String, role: String, variant: int) -> Dictionary:
	var cloth := Color("a74f4f") if role == "vanguard" else Color("537a53") if role == "skirmisher" else Color("66558a")
	if role == "support": cloth = Color("3f7c73")
	var cue := Color("f0cf68") if role == "vanguard" else Color("83db72") if role == "skirmisher" else Color("b79cff")
	if role == "support": cue = Color("70e0b0")
	return {
		"fur": Color("263f4a").lightened(float(posmod(variant, 3)) * 0.035),
		"light": Color("4c7075"),
		"eyes": Color("f5d86e"),
		"cloth": cloth,
		"metal": Color("c3d0cf"),
		"magic": cue,
	}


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
	instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if node_name == "Fur"
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	root.add_child(instance)
