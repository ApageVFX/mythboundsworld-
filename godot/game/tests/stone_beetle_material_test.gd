extends SceneTree

const VoxelMaterials = preload("res://scripts/materials/voxel_material_library.gd")
const StoneBeetleVisual = preload("res://scripts/visuals/stone_beetle_visual.gd")
const StoneBeetle = preload("res://scripts/stone_beetle.gd")

class DamageTarget extends CharacterBody3D:
	var damage_taken := 0.0
	func take_damage(amount: float) -> void:
		damage_taken += amount

var failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_materials()
	_test_visual()
	await _test_charge_telegraph()
	await _test_enemy_api()
	if failures.is_empty():
		print("CUBEFORGE_STONE_BEETLE_MATERIAL_OK")
		quit(0)
	else:
		print("CUBEFORGE_STONE_BEETLE_MATERIAL_FAILED: ", failures)
		quit(1)

func _test_materials() -> void:
	_check(VoxelMaterials.supported_materials().size() == 5, "five lightweight voxel material families exist")
	for kind in VoxelMaterials.supported_materials():
		var texture := VoxelMaterials.create_texture(kind, 16)
		_check(texture.get_width() == 16 and texture.get_height() == 16, "%s texture is 16 px" % kind)
		var image := texture.get_image()
		_check(_unique_color_count(image) >= 3, "%s texture has visible pixel variation" % kind)
		var material := VoxelMaterials.create_material(kind, Color.WHITE, 8)
		_check(material.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "%s material uses nearest filtering" % kind)
		_check(material.albedo_texture.get_width() == 8, "%s supports an 8 px variant" % kind)
		_check(material.diffuse_mode == BaseMaterial3D.DIFFUSE_TOON, "%s material uses lightweight toon shading" % kind)
	_check(VoxelMaterials.create_texture("stone", 16) == VoxelMaterials.create_texture("stone", 16), "texture cache reuses resources")

func _test_visual() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var visual: Node3D = StoneBeetleVisual.build(host)
	_check(visual.get_meta("visual_id") == "stone_beetle_friendly_v1", "beetle exposes stable visual ID")
	_check(int(visual.get_meta("voxel_count", 0)) >= 130, "beetle has a detailed friendly silhouette")
	_check(visual.get_child_count() <= 7, "beetle stays within seven render groups")
	_check(visual.get_node_or_null("Eye") is MultiMeshInstance3D, "beetle eyes are flat voxel markings")
	StoneBeetleVisual.set_charge_telegraph(visual, true, Vector3.RIGHT)
	_check(bool(visual.get_meta("charge_telegraph_active", false)), "visual exposes charge telegraph state")
	_check(visual.get_node("ChargeTelegraph").visible, "charge telegraph becomes visible")
	StoneBeetleVisual.set_charge_telegraph(visual, false)
	_check(not visual.get_node("ChargeTelegraph").visible, "charge telegraph can be cleared")
	host.queue_free()

func _test_charge_telegraph() -> void:
	var beetle := CharacterBody3D.new()
	beetle.name = "StoneBeetleChargeTest"
	beetle.set_script(StoneBeetle)
	root.add_child(beetle)
	var target := DamageTarget.new()
	root.add_child(target)
	target.position = Vector3(0, 0, 6.0)
	beetle.target = target
	var telegraphs: Array = []
	beetle.charge_telegraphed.connect(func(direction: Vector3, duration: float):
		telegraphs.append({"direction": direction, "duration": duration})
	)
	for frame in range(50):
		await physics_frame
	_check(telegraphs.size() == 1, "combat AI announces one readable charge telegraph")
	_check(beetle.is_charge_telegraph_active(), "combat state enters windup before charge")
	_check(beetle.get_node("StoneBeetleVoxelVisual/ChargeTelegraph").visible, "AI windup displays the ground marker")
	for frame in range(72):
		await physics_frame
	_check(not beetle.get_node("StoneBeetleVoxelVisual/ChargeTelegraph").visible, "ground marker clears when charge begins")
	_check(target.damage_taken >= beetle.charge_damage, "charge can hit its target after the telegraph")
	beetle.queue_free()
	target.queue_free()
	await process_frame

func _test_enemy_api() -> void:
	var beetle := CharacterBody3D.new()
	beetle.name = "StoneBeetleTest"
	beetle.set_script(StoneBeetle)
	root.add_child(beetle)
	await process_frame
	_check(beetle.get_enemy_id() == "kamienny_zuk", "enemy exposes integration ID")
	_check(beetle.is_in_group("enemies") and beetle.is_in_group("stone_beetles"), "enemy joins runtime groups")
	_check(beetle.get_node_or_null("StoneBeetleVoxelVisual") != null, "enemy builds its voxel visual")
	var drops: Array[Dictionary] = beetle.get_default_drops()
	_check(str(drops[0].item_id) == "ruda_zlota", "fallback loot is ore")
	var defeat_payload: Array = []
	beetle.defeated.connect(func(position: Vector3, table: String, xp: int):
		defeat_payload.append(position)
		defeat_payload.append(table)
		defeat_payload.append(xp)
	)
	beetle.take_damage(9999.0, Vector3.LEFT)
	_check(defeat_payload.size() == 3, "lethal damage emits slime-compatible defeated signal")
	_check(defeat_payload.size() == 3 and str(defeat_payload[1]) == "stone_beetle_loot" and int(defeat_payload[2]) == 55, "defeat identifies loot table and XP")
	await process_frame

func _unique_color_count(image: Image) -> int:
	var colors: Dictionary = {}
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			colors[image.get_pixel(x, y).to_html()] = true
	return colors.size()

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
