class_name MythboundsNpcServiceVisual
extends RefCounted

## Compact Purrian service silhouette: one MultiMesh per color family and no
## per-part MeshInstance nodes. Resources are shared between equal palettes.

const VoxelMaterials := preload("res://scripts/materials/voxel_material_library.gd")
const MAX_DRAW_GROUPS := 3

static var _mesh_cache: Dictionary = {}


static func build(parent: Node3D, options: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "ServiceNpcVisual"
	parent.add_child(root)
	var role_id := str(options.get("role_id", "general_merchant"))
	var look_seed := int(options.get("look_seed", 1))
	var fur := _as_color(options.get("fur_color", Color("#345d67")), Color("#345d67"))
	var cloth := _role_color(role_id)
	var accent := _as_color(options.get("accent_color", Color("#f0c965")), Color("#f0c965"))
	var groups := _build_groups(role_id, look_seed)
	var box_count := 0
	for index in range(groups.size()):
		var transforms: Array[Transform3D] = groups[index]
		box_count += transforms.size()
		_add_multimesh(root, ["Fur", "Cloth", "Accents"][index], ["wood", "fabric", "ore"][index], [fur, cloth, accent][index], transforms)
	root.set_meta("role_id", role_id)
	root.set_meta("look_seed", look_seed)
	root.set_meta("draw_group_count", groups.size())
	root.set_meta("box_count", box_count)
	return root


static func clear_cache() -> void:
	_mesh_cache.clear()


static func _build_groups(role_id: String, look_seed: int) -> Array[Array]:
	var fur: Array[Transform3D] = []
	var cloth: Array[Transform3D] = []
	var accent: Array[Transform3D] = []
	_append_box(fur, Vector3(0, 1.55, 0), Vector3(0.68, 0.60, 0.54))
	_append_box(fur, Vector3(-0.23, 1.94, -0.01), Vector3(0.20, 0.25, 0.20), -0.18)
	_append_box(fur, Vector3(0.23, 1.94, -0.01), Vector3(0.20, 0.25, 0.20), 0.18)
	_append_box(fur, Vector3(0, 0.91, 0), Vector3(0.66, 0.66, 0.44))
	for side in [-1.0, 1.0]:
		_append_box(fur, Vector3(side * 0.43, 0.88, 0), Vector3(0.20, 0.58, 0.22))
		_append_box(fur, Vector3(side * 0.20, 0.37, 0), Vector3(0.25, 0.52, 0.28))
		_append_box(fur, Vector3(side * 0.20, 0.13, 0.08), Vector3(0.30, 0.20, 0.40))
	for index in range(4):
		_append_box(fur, Vector3(0.16 + index * 0.10, 0.63 + index * 0.11, -0.30 - index * 0.09), Vector3(0.14, 0.14, 0.18), -0.08 * index)

	_append_box(cloth, Vector3(0, 0.96, 0.24), Vector3(0.72, 0.55, 0.08))
	_append_box(cloth, Vector3(0, 0.65, 0), Vector3(0.73, 0.14, 0.48))
	_append_box(cloth, Vector3(0, 1.25, 0), Vector3(0.76, 0.16, 0.52))

	# Flat facial pixels and one role prop remain in the third draw group.
	_append_box(accent, Vector3(-0.15, 1.58, 0.276), Vector3(0.09, 0.12, 0.012))
	_append_box(accent, Vector3(0.15, 1.58, 0.276), Vector3(0.09, 0.12, 0.012))
	match role_id:
		"trainer":
			_append_box(accent, Vector3(0.47, 0.88, 0.16), Vector3(0.12, 0.62, 0.12), 0.18)
		"recipe_merchant":
			_append_box(accent, Vector3(-0.48, 0.78, 0.08), Vector3(0.30, 0.38, 0.18))
		"blacksmith":
			_append_box(accent, Vector3(0.49, 0.73, 0.08), Vector3(0.12, 0.70, 0.12), -0.24)
			_append_box(accent, Vector3(0.40, 1.04, 0.08), Vector3(0.34, 0.18, 0.20), -0.24)
		_:
			_append_box(accent, Vector3(-0.47, 0.77, 0.06), Vector3(0.28, 0.34, 0.18))
	if posmod(look_seed, 2) == 0:
		_append_box(accent, Vector3(0, 1.88, 0.05), Vector3(0.30, 0.12, 0.20))
	return [fur, cloth, accent]


static func _append_box(transforms: Array[Transform3D], position: Vector3, size: Vector3, rotation_z: float = 0.0) -> void:
	transforms.append(Transform3D(Basis(Vector3.FORWARD, rotation_z).scaled(size), position))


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
	# Sama grupa futra wystarcza jako pelna sylwetka cienia NPC. Pozostale dwie
	# grupy kolorow nie powielaja kosztu w shadow passie.
	instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if node_name == "Fur"
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	root.add_child(instance)


static func _role_color(role_id: String) -> Color:
	match role_id:
		"trainer": return Color("#607c9a")
		"recipe_merchant": return Color("#8a6aa0")
		"blacksmith": return Color("#7c5b4d")
		_: return Color("#668565")


static func _as_color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		return value
	if value is String and Color.html_is_valid(value):
		return Color.html(value)
	return fallback
