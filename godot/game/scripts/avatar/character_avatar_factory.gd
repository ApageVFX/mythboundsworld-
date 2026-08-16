class_name MythboundsCharacterAvatarFactory
extends RefCounted

## Jedyny runtime'owy punkt skladania postaci.
##
## Priorytet jest celowy:
##  1. kompletny rig z CubeForge - artysta ma ostatnie slowo,
##  2. proceduralny rig V3 - wspolne kosci, sockety i fit-boxy dla 5 ras,
##  3. stary builder - tylko bezpieczny fallback dla uszkodzonych danych.

const AvatarV3 := preload("res://scripts/avatar/purrian_avatar_v3.gd")
const RigV3 := preload("res://scripts/avatar/purrian_rig.gd")
const EquipmentV3 := preload("res://scripts/avatar/purrian_equipment.gd")
const GearLibrary := preload("res://scripts/avatar/purrian_gear_library.gd")
const LegacyBuilder := preload("res://scripts/purrian_avatar_builder.gd")

const SOURCE_CUBEFORGE := "cubeforge_rig"
const SOURCE_V3 := "procedural_rig_v3"
const SOURCE_LEGACY := "legacy_placeholder"


static func build_avatar(options: Dictionary = {}, database: Node = null) -> Node3D:
	var race_id := str(options.get("race", "purrianie"))
	var gender := str(options.get("gender", "male"))
	var body_type_number := clampi(int(options.get("body_type", 1)), 1, 2)
	var body_type_id := "body_type_%d" % body_type_number

	if is_instance_valid(database) and not database.project.is_empty():
		var rig: Dictionary = database.find_character_rig(race_id, gender, body_type_id)
		if not rig.is_empty():
			var authored: Node3D = database.create_character_rig_model(str(rig.get("id", "")))
			if _is_complete_authored_rig(authored):
				authored.name = str(options.get("name", "CharacterAvatar"))
				authored.set_meta("runtime_character_source", SOURCE_CUBEFORGE)
				authored.set_meta("race_id", race_id)
				return authored
			authored.free()

	if not RigV3.get_spec(race_id).is_empty():
		var v3_options := options.duplicate(true)
		v3_options["race"] = race_id
		var procedural := AvatarV3.build_avatar(v3_options)
		procedural.set_meta("runtime_character_source", SOURCE_V3)
		return procedural

	var legacy_options := options.duplicate(true)
	legacy_options.erase("race")
	legacy_options.erase("gender")
	var legacy := LegacyBuilder.build_avatar(legacy_options)
	legacy.set_meta("runtime_character_source", SOURCE_LEGACY)
	legacy.set_meta("race_id", race_id)
	return legacy


static func sync_equipment(avatar: Node3D, database: Node, equipped: Dictionary) -> int:
	if not is_instance_valid(avatar) or not is_instance_valid(database):
		return 0
	match str(avatar.get_meta("runtime_character_source", "")):
		SOURCE_CUBEFORGE:
			return _sync_cubeforge_equipment(avatar, database, equipped)
		SOURCE_V3:
			return _sync_v3_equipment(avatar, database, equipped)
	return 0


static func _is_complete_authored_rig(avatar: Node3D) -> bool:
	var body_visual := avatar.get_node_or_null("body/Visual")
	var head_visual := avatar.get_node_or_null("head/Visual")
	return body_visual is MeshInstance3D and head_visual is MeshInstance3D


static func _sync_cubeforge_equipment(avatar: Node3D, database: Node,
		equipped: Dictionary) -> int:
	for socket_name in database.EQUIPMENT_SOCKET_PARENTS.keys():
		var socket := avatar.find_child(str(socket_name), true, false) as Node3D
		if socket == null:
			continue
		for child in socket.get_children():
			if child.has_meta("equipment_slot"):
				socket.remove_child(child)
				child.queue_free()
	var attached := 0
	for game_slot in equipped.keys():
		var item_id := str(equipped.get(game_slot, ""))
		if item_id.is_empty():
			continue
		var item: Dictionary = database.get_entry("items", item_id)
		if item.is_empty():
			continue
		var authored_slot := _authored_slot(str(game_slot), str(item.get("slot", "")))
		if database.attach_item_to_character_rig(avatar, item_id, authored_slot) != null:
			attached += 1
	return attached


static func _sync_v3_equipment(avatar: Node3D, database: Node,
		equipped: Dictionary) -> int:
	EquipmentV3.unequip_all(avatar)
	_clear_runtime_models(avatar)
	var attached := 0
	for game_slot in equipped.keys():
		var item_id := str(equipped.get(game_slot, ""))
		if item_id.is_empty():
			continue
		var item: Dictionary = database.get_entry("items", item_id)
		var fitted_slots := _fitted_slots_for_item(str(game_slot), item)
		if not fitted_slots.is_empty():
			var fitted := 0
			for fitted_slot in fitted_slots:
				fitted += _attach_v3_fitted_model(avatar, database, item_id, fitted_slot)
			if fitted > 0:
				attached += fitted
				continue
		match str(game_slot):
			"head":
				attached += _equip_v3(avatar, "helmet", _gear_for_item(GearLibrary.guard_helm(), item_id, item))
			"chest":
				attached += _equip_v3(avatar, "chest", _gear_for_item(GearLibrary.guard_breastplate(), item_id, item))
				attached += _equip_v3(avatar, "shoulder_l", _gear_for_item(GearLibrary.guard_pauldron("l"), item_id, item))
				attached += _equip_v3(avatar, "shoulder_r", _gear_for_item(GearLibrary.guard_pauldron("r"), item_id, item))
			"hands":
				attached += _equip_v3(avatar, "bracer_l", _gear_for_item(GearLibrary.guard_bracer("l"), item_id, item))
				attached += _equip_v3(avatar, "bracer_r", _gear_for_item(GearLibrary.guard_bracer("r"), item_id, item))
				attached += _equip_v3(avatar, "glove_l", _gear_for_item(GearLibrary.guard_glove("l"), item_id, item))
				attached += _equip_v3(avatar, "glove_r", _gear_for_item(GearLibrary.guard_glove("r"), item_id, item))
			"legs":
				attached += _equip_v3(avatar, "legs_l", _gear_for_item(GearLibrary.guard_leggings("l"), item_id, item))
				attached += _equip_v3(avatar, "legs_r", _gear_for_item(GearLibrary.guard_leggings("r"), item_id, item))
				attached += _equip_v3(avatar, "belt", _gear_for_item(GearLibrary.guard_belt(), item_id, item))
			"feet":
				attached += _equip_v3(avatar, "boot_l", _gear_for_item(GearLibrary.guard_boot("l"), item_id, item))
				attached += _equip_v3(avatar, "boot_r", _gear_for_item(GearLibrary.guard_boot("r"), item_id, item))
			"ring_1":
				attached += _equip_v3(avatar, "ring_l", _gear_for_item(GearLibrary.simple_ring("l"), item_id, item))
			"ring_2":
				attached += _equip_v3(avatar, "ring_r", _gear_for_item(GearLibrary.simple_ring("r"), item_id, item))
			"weapon":
				attached += _attach_v3_model(avatar, database, item_id, "weapon_main")
			"off_hand":
				attached += _attach_v3_model(avatar, database, item_id, "weapon_off")
			"amulet":
				attached += _attach_v3_amulet(avatar, item_id, item)
	return attached


static func _fitted_slots_for_item(game_slot: String, item: Dictionary) -> PackedStringArray:
	var model_ref := str(item.get("model", ""))
	if not model_ref.begins_with("cubeforge://models/"):
		return PackedStringArray()
	var authored := str(item.get("model_slots", "")).strip_edges()
	if not authored.is_empty():
		var result := PackedStringArray()
		for value in authored.split(",", false):
			var slot_id := value.strip_edges().to_lower()
			if not slot_id.is_empty() and slot_id not in result:
				result.append(slot_id)
		return result
	match game_slot:
		"head": return PackedStringArray(["helmet"])
		"chest": return PackedStringArray(["chest"])
		"hands": return PackedStringArray(["glove_l", "glove_r"])
		"legs": return PackedStringArray(["legs_l", "legs_r"])
		"feet": return PackedStringArray(["boot_l", "boot_r"])
		"ring_1": return PackedStringArray(["ring_l"])
		"ring_2": return PackedStringArray(["ring_r"])
	return PackedStringArray()


static func _equip_v3(avatar: Node3D, slot_id: String, gear: Dictionary) -> int:
	return 1 if EquipmentV3.equip(avatar, slot_id, gear) != null else 0


static func _gear_for_item(base: Dictionary, item_id: String, item: Dictionary) -> Dictionary:
	var gear := base.duplicate(true)
	gear["id"] = item_id
	gear["name"] = str(item.get("name", item_id))
	var palette: Dictionary = gear.get("palette", {}).duplicate(true)
	var armor_type := str(item.get("armor_type", "")).to_lower()
	var rarity := str(item.get("rarity", "common")).to_lower()
	if armor_type == "cloth":
		for role in palette.keys():
			if str(palette[role]) in ["metal", "metal_dark", "leather"]:
				palette[role] = "scarf_dark" if role != "trim" else "scarf"
	elif armor_type == "leather":
		for role in palette.keys():
			if str(palette[role]) in ["metal", "metal_dark"]:
				palette[role] = "leather"
	if rarity in ["rare", "epic", "legendary", "mystic"]:
		for role in palette.keys():
			if role == "trim":
				palette[role] = "gem" if rarity in ["legendary", "mystic"] else "accent"
	gear["palette"] = palette
	return gear


static func _attach_v3_model(avatar: Node3D, database: Node, item_id: String,
		slot_id: String) -> int:
	var shell: Dictionary = RigV3.slot_shell(slot_id, str(avatar.get_meta("race_id", "purrianie")))
	if shell.is_empty():
		return 0
	var socket := EquipmentV3.find_socket(avatar, str(shell.get("socket", "")))
	if socket == null:
		return 0
	var model: MeshInstance3D = database.create_item_model(
		item_id, float(avatar.get_meta("voxel_size", -1.0)))
	if model == null or model.mesh == null:
		if model != null:
			model.free()
		return 0
	model.name = "Equipped_%s" % slot_id
	model.set_meta("runtime_equipment", true)
	model.set_meta("equipment_slot", slot_id)
	socket.add_child(model)
	return 1


static func _attach_v3_fitted_model(avatar: Node3D, database: Node,
		item_id: String, slot_id: String) -> int:
	var race_id := str(avatar.get_meta("race_id", "purrianie"))
	var shell: Dictionary = RigV3.slot_shell(slot_id, race_id)
	if shell.is_empty():
		return 0
	var socket := EquipmentV3.find_socket(avatar, str(shell.get("socket", "")))
	if socket == null:
		return 0
	var model := database.create_item_model(item_id) as MeshInstance3D
	if model == null or model.mesh == null:
		if model != null:
			model.free()
		return 0
	var bounds := model.get_aabb()
	if bounds.size.x <= 0.0001 or bounds.size.y <= 0.0001 or bounds.size.z <= 0.0001:
		model.free()
		return 0
	var voxel_size := float(avatar.get_meta("voxel_size", RigV3.voxel_size(race_id)))
	var target_size: Vector3 = shell.size * voxel_size * 0.96
	var uniform_scale := minf(target_size.x / bounds.size.x,
		minf(target_size.y / bounds.size.y, target_size.z / bounds.size.z))
	if uniform_scale <= 0.0 or not is_finite(uniform_scale):
		model.free()
		return 0
	model.name = "Fitted_%s" % slot_id
	model.scale = Vector3.ONE * uniform_scale
	if slot_id.ends_with("_r"):
		model.scale.x *= -1.0
	var target_center: Vector3 = (shell.min + shell.size * 0.5) * voxel_size
	var source_center := bounds.position + bounds.size * 0.5
	model.position = target_center - Vector3(
		source_center.x * model.scale.x,
		source_center.y * model.scale.y,
		source_center.z * model.scale.z)
	model.set_meta("runtime_equipment", true)
	model.set_meta("equipment_slot", slot_id)
	model.set_meta("item_id", item_id)
	model.set_meta("fitted_asset", true)
	socket.add_child(model)
	return 1


static func _attach_v3_amulet(avatar: Node3D, item_id: String,
		_item: Dictionary) -> int:
	var socket := EquipmentV3.find_socket(avatar, "SOCKET_Chest")
	if socket == null:
		return 0
	var holder := Node3D.new()
	holder.name = "GuardianAmulet"
	holder.position = Vector3(0.0, 0.08, 0.22)
	holder.set_meta("runtime_equipment", true)
	holder.set_meta("equipment_slot", "amulet")
	holder.set_meta("item_id", item_id)
	socket.add_child(holder)
	_add_amulet_box(holder, "CordL", Vector3(0.045, 0.18, 0.035), Vector3(-0.07, 0.08, 0.0), Color("#5b3524"))
	_add_amulet_box(holder, "CordR", Vector3(0.045, 0.18, 0.035), Vector3(0.07, 0.08, 0.0), Color("#5b3524"))
	var frame := _add_amulet_box(holder, "Frame", Vector3(0.16, 0.16, 0.055), Vector3(0.0, -0.06, 0.0), Color("#e5b84d"))
	frame.rotation.z = PI * 0.25
	var core := _add_amulet_box(holder, "Core", Vector3(0.09, 0.09, 0.07), Vector3(0.0, -0.06, 0.04), Color("#68e0a2"), 1.1)
	core.rotation.z = PI * 0.25
	return 1


static func _add_amulet_box(parent: Node3D, node_name: String, size: Vector3,
		position: Vector3, color: Color, emission := 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	instance.material_override = material
	parent.add_child(instance)
	return instance


static func _clear_runtime_models(node: Node) -> void:
	for child in node.get_children():
		if child.has_meta("runtime_equipment"):
			node.remove_child(child)
			child.queue_free()
		else:
			_clear_runtime_models(child)


static func _authored_slot(game_slot: String, item_slot: String) -> String:
	if game_slot == "weapon":
		return item_slot if item_slot in ["main_hand", "two_hand"] else "main_hand"
	if game_slot == "off_hand":
		return "off_hand"
	if game_slot in ["ring_1", "ring_2"]:
		return "ring"
	return item_slot if not item_slot.is_empty() else game_slot
