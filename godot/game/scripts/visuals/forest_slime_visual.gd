extends RefCounted

## Docelowy, przyjazny wyglad lesnego slime'a.
## Kostki sa grupowane wedlug koloru w MultiMesh, wiec model ma tylko kilka draw calli.

const VISUAL_ID := "forest_slime_cute_v1"
const VOXEL_SIZE := 0.14

static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "ForestSlimeVoxelVisual"
	root.set_meta("visual_id", VISUAL_ID)
	parent.add_child(root)
	var palette := {
		"body": {"color": Color("#57c96b"), "positions": []},
		"light": {"color": Color("#82e18d"), "positions": []},
		"shadow": {"color": Color("#369b57"), "positions": []},
		"face": {"color": Color("#17392d"), "positions": []},
		"cheek": {"color": Color("#f19a9a"), "positions": []},
		"shine": {"color": Color("#d8f6cb"), "positions": []}
	}
	_build_body(palette)
	_build_face(palette)
	_build_leaf(palette)
	var voxel_count := 0
	for key in palette:
		var entry: Dictionary = palette[key]
		var positions: Array = entry.positions
		voxel_count += positions.size()
		_add_voxel_multimesh(root, str(key).capitalize(), entry.color, positions)
	root.set_meta("voxel_count", voxel_count)
	root.position.y = VOXEL_SIZE * 0.5
	return root

static func _build_body(palette: Dictionary) -> void:
	for y in range(0, 6):
		var y_radius := 1.0 - absf(float(y) - 2.3) * 0.095
		for x in range(-4, 5):
			for z in range(-3, 4):
				var nx := float(x) / (4.1 * y_radius)
				var nz := float(z) / (3.2 * y_radius)
				if nx * nx + nz * nz > 1.0:
					continue
				var key := "body"
				if y >= 4 and x <= 0:
					key = "light"
				elif y <= 1 or x >= 3:
					key = "shadow"
				palette[key].positions.append(Vector3(x, y, z) * VOXEL_SIZE)
	# Maly galaretowaty czubek, bez ostrych wypustek.
	for position in [Vector3(-1, 6, 0), Vector3(0, 6, 0), Vector3(1, 6, 0), Vector3(0, 7, 0)]:
		palette.light.positions.append(position * VOXEL_SIZE)

static func _build_face(palette: Dictionary) -> void:
	# Plaskie rysy twarzy sa osadzone tuz przed przednia scianka.
	var front_z := 3.56 * VOXEL_SIZE
	for x in [-2, 2]:
		for y in [2, 3]:
			palette.face.positions.append(Vector3(x * VOXEL_SIZE, y * VOXEL_SIZE, front_z))
	palette.face.positions.append(Vector3(-0.5 * VOXEL_SIZE, 1.45 * VOXEL_SIZE, front_z))
	palette.face.positions.append(Vector3(0.5 * VOXEL_SIZE, 1.45 * VOXEL_SIZE, front_z))
	palette.cheek.positions.append(Vector3(-3 * VOXEL_SIZE, 1.85 * VOXEL_SIZE, front_z))
	palette.cheek.positions.append(Vector3(3 * VOXEL_SIZE, 1.85 * VOXEL_SIZE, front_z))
	palette.shine.positions.append(Vector3(-2 * VOXEL_SIZE, 3.15 * VOXEL_SIZE, front_z + 0.005))
	palette.shine.positions.append(Vector3(2 * VOXEL_SIZE, 3.15 * VOXEL_SIZE, front_z + 0.005))

static func _build_leaf(palette: Dictionary) -> void:
	for position in [Vector3(0, 8, 0), Vector3(1, 9, 0), Vector3(2, 9, 0), Vector3(2, 10, 0)]:
		palette.shadow.positions.append(position * VOXEL_SIZE)

static func _add_voxel_multimesh(root: Node3D, node_name: String, color: Color, positions: Array) -> void:
	if positions.is_empty():
		return
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * VOXEL_SIZE
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	cube.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = cube
	multimesh.instance_count = positions.size()
	for index in range(positions.size()):
		multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, positions[index]))
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	root.add_child(instance)

