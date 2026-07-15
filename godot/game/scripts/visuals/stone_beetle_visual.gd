extends RefCounted

## Przyjazny Kamienny Zuk: okragla sylwetka, plaskie swiecace oczy i krotkie nogi.
## Voxele jednego koloru sa laczone w MultiMesh, a telegraph to pojedynczy mesh.

const VoxelMaterials = preload("res://scripts/materials/voxel_material_library.gd")

const VISUAL_ID := "stone_beetle_friendly_v1"
const VOXEL_SIZE := 0.13

static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "StoneBeetleVoxelVisual"
	root.set_meta("visual_id", VISUAL_ID)
	parent.add_child(root)
	var palette := {
		"shell": {"kind": "stone", "tint": Color("#758390"), "positions": []},
		"shell_light": {"kind": "stone", "tint": Color("#a9b3b3"), "positions": []},
		"shell_shadow": {"kind": "stone", "tint": Color("#4f5c67"), "positions": []},
		"ore": {"kind": "ore", "tint": Color("#e1b64d"), "positions": []},
		"face": {"kind": "stone", "tint": Color("#27323b"), "positions": []},
		"eye": {"kind": "ore", "tint": Color("#fff0a0"), "positions": []}
	}
	_build_shell(palette)
	_build_head_and_face(palette)
	_build_legs_and_antennae(palette)
	var voxel_count := 0
	for key in palette:
		var entry: Dictionary = palette[key]
		var positions: Array = entry.positions
		voxel_count += positions.size()
		_add_voxel_multimesh(root, str(key).to_pascal_case(), str(entry.kind), entry.tint, positions)
	_add_charge_telegraph(root)
	root.set_meta("voxel_count", voxel_count)
	root.set_meta("draw_group_count", palette.size())
	root.position.y = VOXEL_SIZE * 0.5
	return root

static func set_charge_telegraph(root: Node3D, active: bool, direction := Vector3.FORWARD) -> void:
	if not is_instance_valid(root):
		return
	var marker := root.get_node_or_null("ChargeTelegraph") as MeshInstance3D
	if marker == null:
		return
	marker.visible = active
	if direction.length_squared() > 0.001:
		marker.rotation.y = atan2(direction.x, direction.z)
	root.set_meta("charge_telegraph_active", active)

static func pulse_attack(root: Node3D) -> void:
	if not is_instance_valid(root):
		return
	var tween := root.create_tween()
	tween.tween_property(root, "scale", Vector3(1.08, 0.9, 1.12), 0.07)
	tween.tween_property(root, "scale", Vector3.ONE, 0.14)

static func _build_shell(palette: Dictionary) -> void:
	for y in range(1, 7):
		for x in range(-4, 5):
			for z in range(-3, 4):
				var nx := float(x) / 4.25
				var ny := (float(y) - 3.5) / 3.15
				var nz := float(z) / 3.4
				if nx * nx + ny * ny + nz * nz > 1.0:
					continue
				var key := "shell"
				if y >= 5 and x <= 1:
					key = "shell_light"
				elif y <= 2 or x >= 3:
					key = "shell_shadow"
				palette[key].positions.append(Vector3(x, y, z) * VOXEL_SIZE)
	# Czytelny zloty szew pancerzyka sugeruje, ze stworzenie nosi rude.
	for z in range(-2, 3):
		palette.ore.positions.append(Vector3(0, 6, z) * VOXEL_SIZE)

static func _build_head_and_face(palette: Dictionary) -> void:
	for y in range(1, 5):
		for x in range(-3, 4):
			for z in range(4, 6):
				if abs(x) + abs(y - 2) > 5:
					continue
				palette.shell_shadow.positions.append(Vector3(x, y, z) * VOXEL_SIZE)
	var face_z := 5.58 * VOXEL_SIZE
	for x in [-2, 2]:
		palette.eye.positions.append(Vector3(x * VOXEL_SIZE, 3.0 * VOXEL_SIZE, face_z))
		palette.eye.positions.append(Vector3(x * VOXEL_SIZE, 2.0 * VOXEL_SIZE, face_z))
	palette.face.positions.append(Vector3(-0.5 * VOXEL_SIZE, 1.25 * VOXEL_SIZE, face_z))
	palette.face.positions.append(Vector3(0.5 * VOXEL_SIZE, 1.25 * VOXEL_SIZE, face_z))

static func _build_legs_and_antennae(palette: Dictionary) -> void:
	for side in [-1, 1]:
		for z in [-2, 0, 2]:
			palette.shell_shadow.positions.append(Vector3(side * 5, 2, z) * VOXEL_SIZE)
			palette.shell_shadow.positions.append(Vector3(side * 6, 1, z + 0.5) * VOXEL_SIZE)
			palette.shell_shadow.positions.append(Vector3(side * 6, 0, z + 0.5) * VOXEL_SIZE)
		for step in range(3):
			palette.shell_shadow.positions.append(Vector3(side * (1 + step), 4 + step, 6 + step) * VOXEL_SIZE)

static func _add_voxel_multimesh(root: Node3D, node_name: String, kind: String, tint: Color, positions: Array) -> void:
	if positions.is_empty():
		return
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * VOXEL_SIZE
	cube.material = VoxelMaterials.create_material(kind, tint, 8)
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

static func _add_charge_telegraph(root: Node3D) -> void:
	var marker := MeshInstance3D.new()
	marker.name = "ChargeTelegraph"
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.62, 3.8)
	mesh.orientation = PlaneMesh.FACE_Y
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.72, 0.2, 0.43)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	mesh.material = material
	marker.mesh = mesh
	marker.position = Vector3(0, 0.035, 2.15)
	marker.visible = false
	root.add_child(marker)
	root.set_meta("charge_telegraph_active", false)
