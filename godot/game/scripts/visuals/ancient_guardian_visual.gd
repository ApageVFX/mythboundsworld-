extends RefCounted

## Lekki, proceduralny model voxelowego bossa. Bryly jednego koloru sa laczone
## w MultiMesh, a oba telegrafy wykorzystuja po jednym prostym meshu.

const VoxelMaterials = preload("res://scripts/materials/voxel_material_library.gd")

const VISUAL_ID := "ancient_guardian_voxel_v1"
const VOXEL_SIZE := 0.14


static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "AncientGuardianVoxelVisual"
	root.set_meta("visual_id", VISUAL_ID)
	parent.add_child(root)
	var palette := {
		"stone": {"kind": "stone", "tint": Color("#6f7b82"), "positions": []},
		"stone_light": {"kind": "stone", "tint": Color("#aab3b1"), "positions": []},
		"stone_dark": {"kind": "stone", "tint": Color("#414d58"), "positions": []},
		"rune": {"kind": "ore", "tint": Color("#6ee7df"), "positions": []},
		"rune_hot": {"kind": "ore", "tint": Color("#ffd56a"), "positions": []},
	}
	_build_torso(palette)
	_build_head(palette)
	_build_limbs(palette)
	_build_runes(palette)
	var voxel_count := 0
	for key in palette:
		var entry: Dictionary = palette[key]
		var positions: Array = entry.positions
		voxel_count += positions.size()
		_add_voxel_multimesh(root, str(key).to_pascal_case(), str(entry.kind), entry.tint, positions)
	_add_slam_telegraph(root)
	_add_beam_telegraph(root)
	_add_phase_aura(root)
	root.set_meta("voxel_count", voxel_count)
	root.set_meta("draw_group_count", palette.size())
	root.set_meta("phase", 1)
	root.position.y = VOXEL_SIZE * 0.5
	return root


static func show_slam_telegraph(root: Node3D, active: bool, world_position := Vector3.ZERO, radius := 2.2) -> void:
	if not is_instance_valid(root):
		return
	var marker := root.get_node_or_null("SlamTelegraph") as MeshInstance3D
	if marker == null:
		return
	marker.visible = active
	if active:
		marker.global_position = world_position + Vector3(0.0, 0.045, 0.0)
		marker.scale = Vector3(radius, 1.0, radius)
	root.set_meta("slam_telegraph_active", active)


static func show_beam_telegraph(root: Node3D, active: bool, origin := Vector3.ZERO, direction := Vector3.FORWARD, length := 7.5, width := 1.25) -> void:
	if not is_instance_valid(root):
		return
	var marker := root.get_node_or_null("BeamTelegraph") as MeshInstance3D
	if marker == null:
		return
	marker.visible = active
	if active:
		var safe_direction := Vector3(direction.x, 0.0, direction.z).normalized()
		if safe_direction.length_squared() <= 0.001:
			safe_direction = Vector3.FORWARD
		marker.global_position = origin + safe_direction * length * 0.5 + Vector3(0.0, 0.05, 0.0)
		marker.global_rotation = Vector3(0.0, atan2(safe_direction.x, safe_direction.z), 0.0)
		marker.scale = Vector3(width, 1.0, length)
	root.set_meta("beam_telegraph_active", active)


static func clear_telegraphs(root: Node3D) -> void:
	show_slam_telegraph(root, false)
	show_beam_telegraph(root, false)


static func set_phase(root: Node3D, phase: int) -> void:
	if not is_instance_valid(root):
		return
	root.set_meta("phase", phase)
	var aura := root.get_node_or_null("PhaseTwoAura") as MeshInstance3D
	if aura != null:
		aura.visible = phase >= 2
	if phase >= 2:
		var tween := root.create_tween()
		tween.tween_property(root, "scale", Vector3(1.12, 0.9, 1.12), 0.1)
		tween.tween_property(root, "scale", Vector3.ONE, 0.18)


static func pulse_hit(root: Node3D) -> void:
	if not is_instance_valid(root):
		return
	var tween := root.create_tween()
	tween.tween_property(root, "scale", Vector3(1.07, 0.94, 1.07), 0.07)
	tween.tween_property(root, "scale", Vector3.ONE, 0.13)


static func _build_torso(palette: Dictionary) -> void:
	for y in range(3, 11):
		for x in range(-4, 5):
			for z in range(-2, 3):
				if abs(x) < 4 and y > 3 and y < 10 and abs(z) < 2:
					continue
				var key := "stone"
				if y >= 9 or x <= -3:
					key = "stone_light"
				elif y <= 4 or x >= 3:
					key = "stone_dark"
				palette[key].positions.append(Vector3(x, y, z) * VOXEL_SIZE)


static func _build_head(palette: Dictionary) -> void:
	for y in range(11, 16):
		for x in range(-3, 4):
			for z in range(-2, 3):
				if abs(x) == 3 and (y == 11 or y == 15):
					continue
				var key := "stone_light" if y >= 14 or x <= 0 else "stone"
				palette[key].positions.append(Vector3(x, y, z) * VOXEL_SIZE)
	# Plaskie oczy i spokojna maska, bez wystajacych rysow.
	for x in [-2, 2]:
		palette.rune.positions.append(Vector3(x, 13, 2.55) * VOXEL_SIZE)
		palette.rune.positions.append(Vector3(x, 12, 2.55) * VOXEL_SIZE)
	for x in range(-1, 2):
		palette.stone_dark.positions.append(Vector3(x, 11, 2.55) * VOXEL_SIZE)


static func _build_limbs(palette: Dictionary) -> void:
	for side in [-1, 1]:
		for y in range(4, 11):
			for x_offset in range(2):
				for z in range(-1, 2):
					palette.stone_dark.positions.append(Vector3(side * (5 + x_offset), y, z) * VOXEL_SIZE)
		for y in range(0, 4):
			for x in range(2):
				for z in range(-2, 3):
					palette.stone.positions.append(Vector3(side * (2 + x), y, z) * VOXEL_SIZE)
		# Szerokie, czytelne kamienne stopy.
		for x in range(3):
			for z in range(-2, 4):
				palette.stone_dark.positions.append(Vector3(side * (2 + x), 0, z) * VOXEL_SIZE)


static func _build_runes(palette: Dictionary) -> void:
	for y in range(5, 10):
		palette.rune.positions.append(Vector3(0, y, 2.55) * VOXEL_SIZE)
	for x in range(-2, 3):
		palette.rune.positions.append(Vector3(x, 7, 2.55) * VOXEL_SIZE)
	for side in [-1, 1]:
		palette.rune_hot.positions.append(Vector3(side * 6, 8, 1.55) * VOXEL_SIZE)
		palette.rune_hot.positions.append(Vector3(side * 6, 7, 1.55) * VOXEL_SIZE)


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


static func _telegraph_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	return material


static func _add_slam_telegraph(root: Node3D) -> void:
	var marker := MeshInstance3D.new()
	marker.name = "SlamTelegraph"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 0.025
	mesh.radial_segments = 24
	mesh.material = _telegraph_material(Color(1.0, 0.45, 0.18, 0.42))
	marker.mesh = mesh
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	root.add_child(marker)
	root.set_meta("slam_telegraph_active", false)


static func _add_beam_telegraph(root: Node3D) -> void:
	var marker := MeshInstance3D.new()
	marker.name = "BeamTelegraph"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.0, 0.025, 1.0)
	mesh.material = _telegraph_material(Color(0.35, 0.95, 1.0, 0.38))
	marker.mesh = mesh
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	root.add_child(marker)
	root.set_meta("beam_telegraph_active", false)


static func _add_phase_aura(root: Node3D) -> void:
	var aura := MeshInstance3D.new()
	aura.name = "PhaseTwoAura"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.25
	mesh.bottom_radius = 1.25
	mesh.height = 0.018
	mesh.radial_segments = 24
	mesh.material = _telegraph_material(Color(0.25, 0.9, 1.0, 0.22))
	aura.mesh = mesh
	aura.position.y = 0.025
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura.visible = false
	root.add_child(aura)
