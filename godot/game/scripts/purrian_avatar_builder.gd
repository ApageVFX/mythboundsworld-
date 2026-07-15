class_name PurrianAvatarBuilder
extends RefCounted

## Proceduralny, przyjazny model Purrianina zbudowany z lekkich bryl voxelowych.
## Wszystkie wymiary sa w metrach Godot. Przod postaci wskazuje +Z.

const HAIR_VARIANT_COUNT := 20
const FACE_VARIANT_COUNT := 20
const BODY_TYPES := [1, 2]
const EQUIPMENT_SLOTS := [&"chest", &"sword", &"shield"]

const DEFAULT_FUR := Color("#294f5b")
const DEFAULT_FUR_LIGHT := Color("#376b72")
const DEFAULT_EYES := Color("#f5d86e")
const DEFAULT_SCARF := Color("#a94752")
const DEFAULT_ARMOR := Color("#487080")
const DEFAULT_METAL := Color("#d8e3df")
const DEFAULT_LEATHER := Color("#6b4931")


static func build_avatar(options: Dictionary = {}) -> Node3D:
	var body_type: int = clampi(int(options.get("body_type", 1)), 1, 2)
	var face_index: int = posmod(int(options.get("face_index", 0)), FACE_VARIANT_COUNT)
	var hair_index: int = posmod(int(options.get("hair_index", 0)), HAIR_VARIANT_COUNT)
	var fur: Color = _as_color(options.get("fur_color", DEFAULT_FUR), DEFAULT_FUR)
	var fur_light: Color = _as_color(options.get("fur_light_color", DEFAULT_FUR_LIGHT), DEFAULT_FUR_LIGHT)
	var eyes: Color = _as_color(options.get("eye_color", DEFAULT_EYES), DEFAULT_EYES)
	var scarf: Color = _as_color(options.get("scarf_color", DEFAULT_SCARF), DEFAULT_SCARF)
	var armor: Color = _as_color(options.get("armor_color", DEFAULT_ARMOR), DEFAULT_ARMOR)
	var root := Node3D.new()
	root.name = str(options.get("name", "PurrianAvatar"))
	root.set_meta("cube_forge_avatar", true)
	root.set_meta("race_id", "purrianie")
	root.set_meta("body_type", body_type)
	root.set_meta("face_index", face_index)
	root.set_meta("hair_index", hair_index)

	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var face := Node3D.new()
	face.name = "Face"
	root.add_child(face)
	var hair := Node3D.new()
	hair.name = "Hair"
	root.add_child(hair)
	var equipment := Node3D.new()
	equipment.name = "Equipment"
	root.add_child(equipment)

	_build_body(body, body_type, fur, fur_light, scarf)
	_build_face(face, body_type, face_index, eyes)
	_build_hair(hair, body_type, hair_index, fur_light)
	_build_equipment(equipment, body_type, armor)
	set_equipment(root, &"chest", bool(options.get("show_chest", true)))
	set_equipment(root, &"sword", bool(options.get("show_sword", true)))
	set_equipment(root, &"shield", bool(options.get("show_shield", false)))
	return root


static func set_equipment(avatar: Node, slot: StringName, enabled: bool) -> bool:
	if avatar == null or slot not in EQUIPMENT_SLOTS:
		return false
	var equipment := avatar.get_node_or_null("Equipment")
	if equipment == null:
		return false
	var part := equipment.get_node_or_null(_slot_node_name(slot))
	if part == null:
		return false
	part.visible = enabled
	avatar.set_meta("equipment_%s" % String(slot), enabled)
	return true


static func get_equipment(avatar: Node, slot: StringName) -> bool:
	if avatar == null:
		return false
	return bool(avatar.get_meta("equipment_%s" % String(slot), false))


static func get_supported_options() -> Dictionary:
	return {
		"race_id": "purrianie",
		"body_types": BODY_TYPES.duplicate(),
		"face_variants": FACE_VARIANT_COUNT,
		"hair_variants": HAIR_VARIANT_COUNT,
		"equipment_slots": EQUIPMENT_SLOTS.duplicate(),
	}


static func _build_body(parent: Node3D, body_type: int, fur: Color, fur_light: Color, scarf: Color) -> void:
	var slim := body_type == 2
	var torso_width := 0.72 if slim else 0.84
	var torso_height := 0.76 if slim else 0.68
	var head_y := 1.62 if slim else 1.51
	var shoulder_y := 1.13 if slim else 1.04
	var foot_y := 0.18

	_add_box(parent, "Torso", Vector3(torso_width, torso_height, 0.48), Vector3(0, 0.83 if slim else 0.78, 0), fur)
	_add_box(parent, "Belly", Vector3(torso_width - 0.10, 0.22, 0.055), Vector3(0, 0.68, 0.268), fur_light)
	_add_box(parent, "Head", Vector3(0.78, 0.68, 0.62), Vector3(0, head_y, 0), fur)
	_add_box(parent, "Muzzle", Vector3(0.42, 0.20, 0.035), Vector3(0, head_y - 0.18, 0.327), fur_light)

	# Uszy sa trojstopniowe, przez co maja koci zarys bez ostrych, strasznych wypustek.
	for side in [-1.0, 1.0]:
		var prefix := "Left" if side < 0 else "Right"
		_add_box(parent, "%sEarBase" % prefix, Vector3(0.24, 0.25, 0.24), Vector3(side * 0.27, head_y + 0.39, -0.01), fur, Vector3(0, 0, side * deg_to_rad(11)))
		_add_box(parent, "%sEarMid" % prefix, Vector3(0.17, 0.22, 0.19), Vector3(side * 0.31, head_y + 0.58, -0.015), fur_light, Vector3(0, 0, side * deg_to_rad(15)))
		_add_box(parent, "%sEarTip" % prefix, Vector3(0.10, 0.14, 0.13), Vector3(side * 0.34, head_y + 0.73, -0.02), fur, Vector3(0, 0, side * deg_to_rad(18)))

	# Rece i dlonie sa czytelne, ale pozostaja zwarte jak w klasycznych voxel RPG.
	for side in [-1.0, 1.0]:
		var prefix := "Left" if side < 0 else "Right"
		_add_box(parent, "%sUpperArm" % prefix, Vector3(0.25, 0.48, 0.28), Vector3(side * (torso_width * 0.5 + 0.14), shoulder_y - 0.18, 0), fur)
		_add_box(parent, "%sHand" % prefix, Vector3(0.27, 0.27, 0.30), Vector3(side * (torso_width * 0.5 + 0.14), shoulder_y - 0.52, 0.03), fur_light)

	var leg_gap := 0.20 if slim else 0.22
	var leg_height := 0.52 if slim else 0.46
	for side in [-1.0, 1.0]:
		var prefix := "Left" if side < 0 else "Right"
		_add_box(parent, "%sLeg" % prefix, Vector3(0.29, leg_height, 0.34), Vector3(side * leg_gap, 0.40, 0), fur)
		_add_box(parent, "%sFoot" % prefix, Vector3(0.34, 0.27, 0.48), Vector3(side * leg_gap, foot_y, 0.08), fur_light)

	# Warstwowy szal jest elementem rasy, nie zbroi, i pozostaje widoczny przy zmianie pancerza.
	_add_box(parent, "ScarfBack", Vector3(torso_width + 0.14, 0.22, 0.57), Vector3(0, shoulder_y + 0.08, -0.01), scarf)
	_add_box(parent, "ScarfFront", Vector3(torso_width - 0.06, 0.17, 0.055), Vector3(0, shoulder_y + 0.02, 0.315), scarf.lightened(0.08))
	_add_box(parent, "ScarfTail", Vector3(0.22, 0.50, 0.08), Vector3(0.22, shoulder_y - 0.30, -0.29), scarf.darkened(0.10), Vector3(deg_to_rad(5), 0, deg_to_rad(-8)))

	# Ogon powstaje z segmentow i ma lagodny, czytelny luk.
	var tail_points := [
		Vector3(0.00, 0.65, -0.34), Vector3(0.12, 0.63, -0.50),
		Vector3(0.27, 0.69, -0.62), Vector3(0.40, 0.82, -0.67),
		Vector3(0.47, 0.98, -0.64), Vector3(0.46, 1.12, -0.55),
		Vector3(0.38, 1.22, -0.46),
	]
	for index in range(tail_points.size()):
		var scale_factor := 1.0 - index * 0.055
		_add_box(parent, "Tail%02d" % (index + 1), Vector3(0.18, 0.18, 0.22) * scale_factor, tail_points[index], fur if index % 2 == 0 else fur_light, Vector3(0, 0, deg_to_rad(-index * 7.0)))


static func _build_face(parent: Node3D, body_type: int, face_index: int, eyes: Color) -> void:
	var head_y := 1.62 if body_type == 2 else 1.51
	var group := face_index / 5
	var variant := face_index % 5
	var eye_width: float = [0.105, 0.12, 0.135, 0.115, 0.125][variant]
	var eye_height: float = [0.15, 0.13, 0.16, 0.12, 0.145][group]
	var eye_gap: float = [0.17, 0.18, 0.16, 0.19][group]
	var eye_y: float = head_y + [-0.015, 0.0, 0.015, -0.025, 0.01][variant]
	for side in [-1.0, 1.0]:
		var prefix := "Left" if side < 0 else "Right"
		# Glebokosc 0.012 daje plaski piksel koloru zamiast wypuklej galki ocznej.
		_add_box(parent, "%sEye" % prefix, Vector3(eye_width, eye_height, 0.012), Vector3(side * eye_gap, eye_y, 0.318), eyes)
		if group == 1 or group == 3:
			_add_box(parent, "%sEyeShade" % prefix, Vector3(eye_width, 0.025, 0.010), Vector3(side * eye_gap, eye_y + eye_height * 0.42, 0.326), eyes.darkened(0.45))
		if group >= 2:
			_add_box(parent, "%sCheek" % prefix, Vector3(0.09, 0.035, 0.010), Vector3(side * 0.26, head_y - 0.14, 0.326), Color("#cb7678"))
	# Minimalny nos i pyszczek; brak wystajacych zebow, brwi i realistycznych oczu.
	_add_box(parent, "Nose", Vector3(0.055, 0.035, 0.011), Vector3(0, head_y - 0.11, 0.347), Color("#172d34"))
	if variant >= 3:
		_add_box(parent, "Smile", Vector3(0.10, 0.018, 0.010), Vector3(0, head_y - 0.20, 0.348), Color("#173039"))


static func _build_hair(parent: Node3D, body_type: int, hair_index: int, base: Color) -> void:
	var head_y := 1.62 if body_type == 2 else 1.51
	var family := hair_index / 5
	var detail := hair_index % 5
	var hair_color := base.darkened(0.08 + family * 0.055)
	if family == 0:
		# Krotkie czubki miedzy uszami.
		for index in range(2 + detail):
			var x := (index - (1 + detail) * 0.5) * 0.12
			_add_box(parent, "Tuft%02d" % index, Vector3(0.11, 0.15 + (index % 2) * 0.05, 0.18), Vector3(x, head_y + 0.39 + (index % 2) * 0.035, 0.09), hair_color, Vector3(0, 0, deg_to_rad((index - 2) * 5)))
	elif family == 1:
		# Lagodna grzywka zachodzaca na czolo, ale nie na oczy.
		_add_box(parent, "HairCap", Vector3(0.66, 0.18, 0.56), Vector3(0, head_y + 0.30, -0.01), hair_color)
		for index in range(3 + detail / 2):
			_add_box(parent, "Bang%02d" % index, Vector3(0.13, 0.16 + (index % 2) * 0.06, 0.035), Vector3((index - 1.5) * 0.13, head_y + 0.18, 0.326), hair_color.lightened(index * 0.025))
	elif family == 2:
		# Irokez/pasek futra, przyjazny i niski.
		for index in range(3 + detail):
			_add_box(parent, "Crest%02d" % index, Vector3(0.13, 0.16 + (index % 3) * 0.04, 0.14), Vector3(0, head_y + 0.38, -0.23 + index * 0.10), hair_color.lightened((index % 2) * 0.06))
	else:
		# Boczne kosmyki i tylna kitka.
		_add_box(parent, "TopHair", Vector3(0.64, 0.16, 0.54), Vector3(0, head_y + 0.31, -0.03), hair_color)
		for side in [-1.0, 1.0]:
			var prefix := "Left" if side < 0 else "Right"
			_add_box(parent, "%sSideLock" % prefix, Vector3(0.12, 0.30 + detail * 0.035, 0.16), Vector3(side * 0.35, head_y + 0.08, -0.01), hair_color)
		for index in range(2 + detail / 2):
			_add_box(parent, "BackLock%02d" % index, Vector3(0.18, 0.18, 0.20), Vector3(0, head_y + 0.18 - index * 0.14, -0.36 - index * 0.06), hair_color.darkened(index * 0.04))


static func _build_equipment(parent: Node3D, body_type: int, armor: Color) -> void:
	var slim := body_type == 2
	var torso_width := 0.72 if slim else 0.84
	var shoulder_y := 1.13 if slim else 1.04
	var chest := Node3D.new()
	chest.name = "Chest"
	parent.add_child(chest)
	_add_box(chest, "Breastplate", Vector3(torso_width + 0.08, 0.48, 0.10), Vector3(0, 0.86 if slim else 0.80, 0.30), armor)
	_add_box(chest, "ChestTrim", Vector3(torso_width - 0.04, 0.08, 0.025), Vector3(0, 0.69, 0.365), DEFAULT_METAL.darkened(0.18))
	_add_box(chest, "Belt", Vector3(torso_width + 0.03, 0.12, 0.55), Vector3(0, 0.54, 0), DEFAULT_LEATHER)
	_add_box(chest, "Buckle", Vector3(0.15, 0.13, 0.035), Vector3(0, 0.54, 0.302), DEFAULT_METAL)
	for side in [-1.0, 1.0]:
		var prefix := "Left" if side < 0 else "Right"
		_add_box(chest, "%sShoulder" % prefix, Vector3(0.32, 0.18, 0.42), Vector3(side * (torso_width * 0.5 + 0.13), shoulder_y, 0), armor.lightened(0.08))

	var sword := Node3D.new()
	sword.name = "Sword"
	parent.add_child(sword)
	sword.position = Vector3(0.60 if slim else 0.66, 0.72, 0.03)
	sword.rotation.z = deg_to_rad(-14)
	_add_box(sword, "Blade", Vector3(0.13, 0.92, 0.08), Vector3(0, 0.30, 0), DEFAULT_METAL)
	_add_box(sword, "BladeTip", Vector3(0.09, 0.14, 0.06), Vector3(0, 0.83, 0), DEFAULT_METAL.lightened(0.08), Vector3(0, 0, deg_to_rad(45)))
	_add_box(sword, "Guard", Vector3(0.34, 0.09, 0.13), Vector3(0, -0.20, 0), DEFAULT_LEATHER.lightened(0.08))
	_add_box(sword, "Grip", Vector3(0.10, 0.30, 0.11), Vector3(0, -0.38, 0), DEFAULT_LEATHER.darkened(0.18))

	var shield := Node3D.new()
	shield.name = "Shield"
	parent.add_child(shield)
	shield.position = Vector3(-0.62 if slim else -0.68, 0.78, 0.16)
	_add_box(shield, "ShieldCore", Vector3(0.10, 0.62, 0.58), Vector3.ZERO, armor.darkened(0.10), Vector3(0, deg_to_rad(6), 0))
	_add_box(shield, "ShieldBandTop", Vector3(0.035, 0.10, 0.60), Vector3(0.065, 0.22, 0), DEFAULT_METAL.darkened(0.10))
	_add_box(shield, "ShieldBandBottom", Vector3(0.035, 0.10, 0.60), Vector3(0.065, -0.22, 0), DEFAULT_METAL.darkened(0.10))
	_add_box(shield, "ShieldBoss", Vector3(0.055, 0.20, 0.20), Vector3(0.09, 0, 0), DEFAULT_METAL)


static func _add_box(parent: Node3D, node_name: String, size: Vector3, position: Vector3, color: Color, rotation_value: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.84
	mesh.material = material
	instance.mesh = mesh
	instance.position = position
	instance.rotation = rotation_value
	parent.add_child(instance)
	return instance


static func _slot_node_name(slot: StringName) -> String:
	match slot:
		&"chest": return "Chest"
		&"sword": return "Sword"
		&"shield": return "Shield"
	return ""


static func _as_color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		return value
	if value is String and Color.from_string(value, Color.TRANSPARENT) != Color.TRANSPARENT:
		return Color(value)
	return fallback
