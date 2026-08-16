class_name PurrianScoutBuilder
extends RefCounted

## Lekki, proceduralny NPC questowy. Model korzysta z tego samego zestawu
## wariantow co grywalny Purrianin, dlatego zachowuje wspolna skale i styl.

const AvatarFactory = preload("res://scripts/avatar/character_avatar_factory.gd")

const NPC_ID := "zwiadowczyni_mira"
const DISPLAY_NAME := "Scout Mira"
const QUEST_CHAIN_ID := "szlak_zwiadowczyni"
const DEFAULT_INTERACTION_RADIUS := 2.35


static func build(parent: Node3D = null, world_position: Vector3 = Vector3.ZERO, options: Dictionary = {}) -> Area3D:
	var npc := Area3D.new()
	npc.name = str(options.get("node_name", "PurrianScoutMira"))
	npc.position = world_position
	npc.collision_layer = int(options.get("collision_layer", 16))
	npc.collision_mask = int(options.get("collision_mask", 2))
	npc.monitoring = true
	npc.monitorable = true
	npc.add_to_group("npc")
	npc.add_to_group("quest_giver")
	npc.set_meta("npc_id", NPC_ID)
	npc.set_meta("display_name", DISPLAY_NAME)
	npc.set_meta("quest_chain_id", QUEST_CHAIN_ID)
	npc.set_meta("interaction_radius", float(options.get("interaction_radius", DEFAULT_INTERACTION_RADIUS)))
	if parent != null:
		parent.add_child(npc)

	var interaction_shape := CollisionShape3D.new()
	interaction_shape.name = "InteractionRadius"
	var sphere := SphereShape3D.new()
	sphere.radius = float(npc.get_meta("interaction_radius"))
	interaction_shape.shape = sphere
	interaction_shape.position.y = 0.95
	npc.add_child(interaction_shape)

	var avatar_options := {
		"name": "Avatar",
		"race": "purrianie",
		"body_type": int(options.get("body_type", 2)),
		"face_index": int(options.get("face_index", 7)),
		"hair_index": int(options.get("hair_index", 13)),
		"fur_color": options.get("fur_color", Color("#345c66")),
		"fur_light_color": options.get("fur_light_color", Color("#4a7a7e")),
		"eye_color": options.get("eye_color", Color("#f5d86e")),
		"scarf_color": options.get("scarf_color", Color("#c05a55")),
		"armor_color": options.get("armor_color", Color("#567d68")),
		"show_chest": true,
		"show_sword": false,
		"show_shield": false,
	}
	var database := npc.get_node_or_null("/root/KostkaDB") if npc.is_inside_tree() else null
	var avatar: Node3D = AvatarFactory.build_avatar(avatar_options, database)
	npc.add_child(avatar)
	_add_scout_accessories(npc)
	_add_nameplate(npc)
	_add_quest_markers(npc)
	set_marker_state(npc, "offer")
	return npc


static func set_marker_state(npc: Node, marker_state: String) -> bool:
	if npc == null:
		return false
	var markers := npc.get_node_or_null("QuestMarkers")
	if markers == null:
		return false
	var offer := markers.get_node_or_null("Offer")
	var turn_in := markers.get_node_or_null("TurnIn")
	if offer != null:
		offer.visible = marker_state == "offer"
	if turn_in != null:
		turn_in.visible = marker_state == "turn_in"
	npc.set_meta("quest_marker_state", marker_state)
	return true


static func _add_scout_accessories(npc: Node3D) -> void:
	var accessories := Node3D.new()
	accessories.name = "ScoutAccessories"
	npc.add_child(accessories)

	# Zwinieta mapa i torba odrozniaja Mire od wojownika bez nowego assetu.
	_add_box(accessories, "Satchel", Vector3(0.34, 0.32, 0.16), Vector3(-0.47, 0.72, -0.20), Color("#70503a"), Vector3(0, 0, deg_to_rad(-8)))
	_add_box(accessories, "SatchelFlap", Vector3(0.30, 0.10, 0.035), Vector3(-0.47, 0.83, -0.105), Color("#9a724d"), Vector3(0, 0, deg_to_rad(-8)))
	_add_box(accessories, "MapRoll", Vector3(0.16, 0.52, 0.16), Vector3(0.48, 0.78, -0.18), Color("#e4d39b"), Vector3(0, 0, deg_to_rad(12)))
	_add_box(accessories, "MapBand", Vector3(0.18, 0.09, 0.18), Vector3(0.48, 0.78, -0.18), Color("#81583b"), Vector3(0, 0, deg_to_rad(12)))


static func _add_nameplate(npc: Node3D) -> void:
	var label := Label3D.new()
	label.name = "Nameplate"
	label.text = DISPLAY_NAME
	label.position = Vector3(0, 2.72, 0)
	label.font_size = 24
	label.pixel_size = 0.0045
	label.outline_size = 8
	label.modulate = Color("#dcefd6")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	npc.add_child(label)


static func _add_quest_markers(npc: Node3D) -> void:
	var markers := Node3D.new()
	markers.name = "QuestMarkers"
	markers.position = Vector3(0, 3.15, 0)
	npc.add_child(markers)

	var offer := Node3D.new()
	offer.name = "Offer"
	markers.add_child(offer)
	_add_box(offer, "Stem", Vector3(0.13, 0.42, 0.13), Vector3(0, 0.10, 0), Color("#f2cf4a"))
	_add_box(offer, "Dot", Vector3(0.15, 0.15, 0.15), Vector3(0, -0.25, 0), Color("#fff0a1"))

	var turn_in := Node3D.new()
	turn_in.name = "TurnIn"
	markers.add_child(turn_in)
	_add_box(turn_in, "QuestionTop", Vector3(0.30, 0.13, 0.13), Vector3(0, 0.20, 0), Color("#72d77a"))
	_add_box(turn_in, "QuestionSide", Vector3(0.13, 0.26, 0.13), Vector3(0.09, 0.05, 0), Color("#72d77a"))
	_add_box(turn_in, "QuestionHook", Vector3(0.18, 0.13, 0.13), Vector3(0.025, -0.10, 0), Color("#72d77a"))
	_add_box(turn_in, "QuestionDot", Vector3(0.14, 0.14, 0.14), Vector3(0, -0.31, 0), Color("#b5f0ad"))


static func _add_box(parent: Node3D, node_name: String, size: Vector3, local_position: Vector3, color: Color, rotation_value: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	mesh.material = material
	instance.mesh = mesh
	instance.position = local_position
	instance.rotation = rotation_value
	parent.add_child(instance)
	return instance
