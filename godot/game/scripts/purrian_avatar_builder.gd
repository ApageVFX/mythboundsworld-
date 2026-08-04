class_name PurrianAvatarBuilder
extends RefCounted

## Proceduralny, przyjazny model Purrianina zbudowany z lekkich bryl voxelowych.
## Wszystkie wymiary sa w metrach Godot. Przod postaci wskazuje +Z.

const HAIR_VARIANT_COUNT := 20
const FACE_VARIANT_COUNT := 20
const BODY_TYPES := [1, 2]
const EQUIPMENT_SLOTS := [&"chest", &"sword", &"shield"]

const DEFAULT_FUR := Color("#345f68")
const DEFAULT_FUR_LIGHT := Color("#55919a")
const DEFAULT_EYES := Color("#ffd73d")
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
	root.set_meta("visual_id", "purrian_fine_voxel_avatar_v2")
	root.set_meta("detail_box_count", _count_meshes(root))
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
	var torso_width := 0.70 if slim else 0.80
	var torso_height := 0.74 if slim else 0.66
	var head_y := 1.62 if slim else 1.51
	var shoulder_y := 1.13 if slim else 1.04
	var foot_y := 0.18

	_add_box(parent, "Torso", Vector3(torso_width, torso_height, 0.48), Vector3(0, 0.83 if slim else 0.78, 0), fur)
	_add_box(parent, "Undertunic", Vector3(torso_width - 0.08, 0.40, 0.060), Vector3(0, 0.74 if slim else 0.70, 0.270), scarf.darkened(0.26))
	_add_box(parent, "TunicHem", Vector3(torso_width - 0.02, 0.090, 0.066), Vector3(0, 0.49 if slim else 0.47, 0.278), scarf.darkened(0.34))
	_add_box(parent, "Head", Vector3(0.84, 0.72, 0.66), Vector3(0, head_y, 0), fur)
	_add_box(parent, "HeadTopSoftStep", Vector3(0.66, 0.085, 0.52), Vector3(0, head_y + 0.405, -0.01), fur.lightened(0.03))
	_add_box(parent, "HeadForeheadStep", Vector3(0.50, 0.065, 0.060), Vector3(0, head_y + 0.245, 0.340), fur.lightened(0.05))
	_add_box(parent, "Muzzle", Vector3(0.52, 0.25, 0.046), Vector3(0, head_y - 0.19, 0.353), fur_light)
	_add_box(parent, "MuzzleLeftPad", Vector3(0.21, 0.145, 0.054), Vector3(-0.125, head_y - 0.185, 0.377), fur_light.lightened(0.05))
	_add_box(parent, "MuzzleRightPad", Vector3(0.21, 0.145, 0.054), Vector3(0.125, head_y - 0.185, 0.377), fur_light.lightened(0.05))
	_add_box(parent, "MuzzleLowerPixel", Vector3(0.34, 0.060, 0.026), Vector3(0, head_y - 0.320, 0.375), fur_light.darkened(0.05))
	for side in [-1.0, 1.0]:
		var cheek_prefix := "Left" if side < 0 else "Right"
		_add_box(parent, "%sSoftCheek" % cheek_prefix, Vector3(0.105, 0.12, 0.025), Vector3(side * 0.335, head_y - 0.115, 0.322), fur_light.lightened(0.05))
		_add_box(parent, "%sTemplePixel" % cheek_prefix, Vector3(0.075, 0.13, 0.026), Vector3(side * 0.425, head_y + 0.080, 0.155), fur.lightened(0.04))

	# Uszy sa trojstopniowe, przez co maja koci zarys bez ostrych, strasznych wypustek.
	for side in [-1.0, 1.0]:
		var prefix := "Left" if side < 0 else "Right"
		_add_box(parent, "%sEarBase" % prefix, Vector3(0.24, 0.25, 0.24), Vector3(side * 0.27, head_y + 0.39, -0.01), fur, Vector3(0, 0, side * deg_to_rad(11)))
		_add_box(parent, "%sEarMid" % prefix, Vector3(0.17, 0.22, 0.19), Vector3(side * 0.31, head_y + 0.58, -0.015), fur_light, Vector3(0, 0, side * deg_to_rad(15)))
		_add_box(parent, "%sEarTip" % prefix, Vector3(0.10, 0.14, 0.13), Vector3(side * 0.34, head_y + 0.73, -0.02), fur, Vector3(0, 0, side * deg_to_rad(18)))
		_add_box(parent, "%sEarInnerBase" % prefix, Vector3(0.090, 0.120, 0.018), Vector3(side * 0.275, head_y + 0.405, 0.124), fur_light.lightened(0.08), Vector3(0, 0, side * deg_to_rad(11)))
		_add_box(parent, "%sEarInnerTip" % prefix, Vector3(0.055, 0.085, 0.016), Vector3(side * 0.325, head_y + 0.575, 0.100), fur_light.lightened(0.12), Vector3(0, 0, side * deg_to_rad(15)))

	# Rece i dlonie sa czytelne, ale pozostaja zwarte jak w klasycznych voxel RPG.
	for side in [-1.0, 1.0]:
		var prefix := "Left" if side < 0 else "Right"
		_add_box(parent, "%sUpperArm" % prefix, Vector3(0.22, 0.46, 0.25), Vector3(side * (torso_width * 0.5 + 0.13), shoulder_y - 0.18, 0), fur)
		_add_box(parent, "%sHand" % prefix, Vector3(0.25, 0.25, 0.28), Vector3(side * (torso_width * 0.5 + 0.13), shoulder_y - 0.52, 0.03), fur_light)
		_add_box(parent, "%sWristCuff" % prefix, Vector3(0.265, 0.070, 0.295), Vector3(side * (torso_width * 0.5 + 0.13), shoulder_y - 0.350, 0.030), scarf.darkened(0.16))
		for finger in range(3):
			_add_box(parent, "%sFinger%02d" % [prefix, finger + 1], Vector3(0.049, 0.065, 0.050), Vector3(side * (torso_width * 0.5 + 0.040 + finger * 0.044), shoulder_y - 0.640, 0.195), fur_light.lightened(0.04))

	var leg_gap := 0.20 if slim else 0.22
	var leg_height := 0.52 if slim else 0.46
	for side in [-1.0, 1.0]:
		var prefix := "Left" if side < 0 else "Right"
		_add_box(parent, "%sLeg" % prefix, Vector3(0.29, leg_height, 0.34), Vector3(side * leg_gap, 0.40, 0), fur)
		_add_box(parent, "%sFoot" % prefix, Vector3(0.34, 0.27, 0.48), Vector3(side * leg_gap, foot_y, 0.08), fur_light)
		_add_box(parent, "%sKneePixel" % prefix, Vector3(0.225, 0.070, 0.035), Vector3(side * leg_gap, 0.500, 0.205), fur_light.lightened(0.07))
		_add_box(parent, "%sAnkleBand" % prefix, Vector3(0.315, 0.055, 0.360), Vector3(side * leg_gap, 0.285, 0.030), fur.darkened(0.08))
		for toe in range(3):
			_add_box(parent, "%sToe%02d" % [prefix, toe + 1], Vector3(0.058, 0.045, 0.080), Vector3(side * (leg_gap - 0.075 + toe * 0.075), foot_y - 0.105, 0.350), fur_light.lightened(0.06))

	# Warstwowy szal jest elementem rasy, nie zbroi, i pozostaje widoczny przy zmianie pancerza.
	_add_box(parent, "ScarfBack", Vector3(torso_width + 0.14, 0.22, 0.57), Vector3(0, shoulder_y + 0.08, -0.01), scarf)
	_add_box(parent, "ScarfFront", Vector3(torso_width - 0.06, 0.17, 0.055), Vector3(0, shoulder_y + 0.02, 0.315), scarf.lightened(0.08))
	_add_box(parent, "ScarfTail", Vector3(0.22, 0.50, 0.08), Vector3(0.22, shoulder_y - 0.30, -0.29), scarf.darkened(0.10), Vector3(deg_to_rad(5), 0, deg_to_rad(-8)))
	for fold in range(4):
		_add_box(parent, "ScarfFold%02d" % (fold + 1), Vector3(0.090, 0.050, 0.068), Vector3(-0.27 + fold * 0.18, shoulder_y + 0.085 - (fold % 2) * 0.035, 0.350), scarf.lightened(0.03 * fold))
	_add_box(parent, "ScarfTailTip", Vector3(0.160, 0.080, 0.085), Vector3(0.255, shoulder_y - 0.575, -0.325), scarf.darkened(0.18), Vector3(deg_to_rad(5), 0, deg_to_rad(-8)))

	# Ogon powstaje z segmentow i ma lagodny, czytelny luk.
	var tail_points := [
		Vector3(0.00, 0.65, -0.34), Vector3(0.12, 0.63, -0.50),
		Vector3(0.27, 0.69, -0.62), Vector3(0.40, 0.82, -0.67),
		Vector3(0.47, 0.98, -0.64), Vector3(0.46, 1.12, -0.55),
		Vector3(0.38, 1.22, -0.46), Vector3(0.27, 1.28, -0.38),
		Vector3(0.15, 1.30, -0.33),
	]
	for index in range(tail_points.size()):
		var scale_factor := 1.0 - index * 0.045
		_add_box(parent, "Tail%02d" % (index + 1), Vector3(0.18, 0.18, 0.22) * scale_factor, tail_points[index], fur if index % 2 == 0 else fur_light, Vector3(0, 0, deg_to_rad(-index * 7.0)))
		if index > 0 and index < tail_points.size() - 1:
			_add_box(parent, "TailHighlight%02d" % (index + 1), Vector3(0.055, 0.060, 0.045) * scale_factor, tail_points[index] + Vector3(-0.010, 0.040, 0.115), fur_light.lightened(0.08), Vector3(0, 0, deg_to_rad(-index * 7.0)))


static func _build_face(parent: Node3D, body_type: int, face_index: int, eyes: Color) -> void:
	var head_y := 1.62 if body_type == 2 else 1.51
	var group := face_index / 5
	var variant := face_index % 5
	var eye_radius: float = [0.180, 0.188, 0.196, 0.184, 0.192][variant]
	var eye_gap: float = [0.185, 0.195, 0.180, 0.205][group]
	var eye_y: float = head_y + [0.065, 0.080, 0.095, 0.055, 0.085][variant]
	for side in [-1.0, 1.0]:
		var prefix := "Left" if side < 0 else "Right"
		_build_glowing_voxel_eye(parent, prefix, Vector3(side * eye_gap, eye_y, 0.352), eye_radius, eyes)
		if group == 1 or group == 3:
			_add_box(parent, "%sEyeShade" % prefix, Vector3(eye_radius * 1.16, 0.020, 0.010), Vector3(side * eye_gap, eye_y + eye_radius * 0.70, 0.362), Color("#10252c"))
		if group >= 2:
			_add_box(parent, "%sCheek" % prefix, Vector3(0.09, 0.035, 0.010), Vector3(side * 0.285, head_y - 0.14, 0.354), Color("#cb7678"))
		for whisker in range(2):
			_add_box(parent, "%sWhisker%02d" % [prefix, whisker + 1], Vector3(0.115, 0.012, 0.010), Vector3(side * (0.315 + whisker * 0.035), head_y - 0.195 - whisker * 0.034, 0.366), Color("#10252c"), Vector3(0, 0, side * deg_to_rad(5 + whisker * 7)))
	# Minimalny nos i pyszczek; brak wystajacych zebow, brwi i realistycznych oczu.
	_add_box(parent, "NoseBridge", Vector3(0.044, 0.070, 0.012), Vector3(0, head_y - 0.105, 0.385), Color("#10252c"))
	_add_box(parent, "Nose", Vector3(0.092, 0.058, 0.018), Vector3(0, head_y - 0.148, 0.394), Color("#0c1b21"))
	_add_box(parent, "NoseHighlight", Vector3(0.026, 0.014, 0.019), Vector3(-0.020, head_y - 0.137, 0.406), Color("#315863"))
	_add_box(parent, "MouthCenter", Vector3(0.024, 0.070, 0.012), Vector3(0, head_y - 0.218, 0.398), Color("#10252c"))
	_add_box(parent, "MouthLeftCurve", Vector3(0.074, 0.018, 0.012), Vector3(-0.052, head_y - 0.256, 0.399), Color("#10252c"), Vector3(0, 0, deg_to_rad(-12)))
	_add_box(parent, "MouthRightCurve", Vector3(0.074, 0.018, 0.012), Vector3(0.052, head_y - 0.256, 0.399), Color("#10252c"), Vector3(0, 0, deg_to_rad(12)))
	if variant >= 3:
		_add_box(parent, "Smile", Vector3(0.095, 0.014, 0.012), Vector3(0, head_y - 0.292, 0.400), Color("#173039"))
	else:
		_add_box(parent, "MouthPixel", Vector3(0.050, 0.012, 0.012), Vector3(0, head_y - 0.292, 0.400), Color("#173039"))


static func _build_glowing_voxel_eye(parent: Node3D, prefix: String, center: Vector3, radius: float, color: Color) -> void:
	var glow := color.lightened(0.08)
	var core := Color("#ffe86d")
	var shade := color.darkened(0.18)
	var pixel := radius * 0.24
	var thin := 0.014
	var points := [
		{"suffix": "Center", "offset": Vector2.ZERO, "scale": 1.04, "color": core, "energy": 2.05},
		{"suffix": "Top", "offset": Vector2(0, -1), "scale": 1.00, "color": glow, "energy": 1.80},
		{"suffix": "Bottom", "offset": Vector2(0, 1), "scale": 0.96, "color": shade, "energy": 1.40},
		{"suffix": "Left", "offset": Vector2(-1, 0), "scale": 1.00, "color": glow, "energy": 1.72},
		{"suffix": "Right", "offset": Vector2(1, 0), "scale": 1.00, "color": glow, "energy": 1.72},
		{"suffix": "TopLeft", "offset": Vector2(-1, -1), "scale": 0.86, "color": glow, "energy": 1.55},
		{"suffix": "TopRight", "offset": Vector2(1, -1), "scale": 0.86, "color": glow, "energy": 1.55},
		{"suffix": "BottomLeft", "offset": Vector2(-1, 1), "scale": 0.78, "color": shade, "energy": 1.28},
		{"suffix": "BottomRight", "offset": Vector2(1, 1), "scale": 0.78, "color": shade, "energy": 1.28},
		{"suffix": "TopCap", "offset": Vector2(0, -2), "scale": 0.82, "color": glow, "energy": 1.55},
		{"suffix": "TopCapLeft", "offset": Vector2(-1, -2), "scale": 0.68, "color": glow, "energy": 1.34},
		{"suffix": "TopCapRight", "offset": Vector2(1, -2), "scale": 0.68, "color": glow, "energy": 1.34},
		{"suffix": "BottomCap", "offset": Vector2(0, 2), "scale": 0.72, "color": shade, "energy": 1.18},
		{"suffix": "BottomCapLeft", "offset": Vector2(-1, 2), "scale": 0.58, "color": shade, "energy": 1.08},
		{"suffix": "BottomCapRight", "offset": Vector2(1, 2), "scale": 0.58, "color": shade, "energy": 1.08},
		{"suffix": "LeftCap", "offset": Vector2(-2, 0), "scale": 0.78, "color": glow, "energy": 1.45},
		{"suffix": "LeftTop", "offset": Vector2(-2, -1), "scale": 0.62, "color": glow, "energy": 1.28},
		{"suffix": "LeftBottom", "offset": Vector2(-2, 1), "scale": 0.56, "color": shade, "energy": 1.08},
		{"suffix": "RightCap", "offset": Vector2(2, 0), "scale": 0.78, "color": glow, "energy": 1.45},
		{"suffix": "RightTop", "offset": Vector2(2, -1), "scale": 0.62, "color": glow, "energy": 1.28},
		{"suffix": "RightBottom", "offset": Vector2(2, 1), "scale": 0.56, "color": shade, "energy": 1.08},
	]
	for point in points:
		var offset: Vector2 = point.get("offset", Vector2.ZERO)
		var scale := float(point.get("scale", 1.0))
		var pos := center + Vector3(offset.x * pixel * 0.96, -offset.y * pixel * 0.96, 0.002 + abs(offset.x) * 0.001 + abs(offset.y) * 0.001)
		var suffix := str(point.get("suffix", "Pixel"))
		var node_name := "%sEye" % prefix if suffix == "Center" else "%sEye%s" % [prefix, suffix]
		_add_emissive_box(parent, node_name, Vector3(pixel * scale, pixel * scale, thin), pos, point.get("color", glow), float(point.get("energy", 1.2)))
	_add_emissive_box(parent, "%sEyeSpark" % prefix, Vector3(pixel * 0.46, pixel * 0.38, thin), center + Vector3(-pixel * 0.58, pixel * 0.62, 0.012), Color("#fff3a0"), 2.15)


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
			_add_box(parent, "TuftTip%02d" % index, Vector3(0.060, 0.055, 0.090), Vector3(x, head_y + 0.485 + (index % 2) * 0.045, 0.110), hair_color.lightened(0.06), Vector3(0, 0, deg_to_rad((index - 2) * 5)))
	elif family == 1:
		# Lagodna grzywka zachodzaca na czolo, ale nie na oczy.
		_add_box(parent, "HairCap", Vector3(0.66, 0.18, 0.56), Vector3(0, head_y + 0.30, -0.01), hair_color)
		for index in range(3 + detail / 2):
			_add_box(parent, "Bang%02d" % index, Vector3(0.13, 0.16 + (index % 2) * 0.06, 0.035), Vector3((index - 1.5) * 0.13, head_y + 0.18, 0.326), hair_color.lightened(index * 0.025))
			_add_box(parent, "BangTip%02d" % index, Vector3(0.070, 0.050, 0.028), Vector3((index - 1.5) * 0.13, head_y + 0.075, 0.344), hair_color.lightened(0.04 + index * 0.025))
	elif family == 2:
		# Irokez/pasek futra, przyjazny i niski.
		for index in range(3 + detail):
			_add_box(parent, "Crest%02d" % index, Vector3(0.13, 0.16 + (index % 3) * 0.04, 0.14), Vector3(0, head_y + 0.38, -0.23 + index * 0.10), hair_color.lightened((index % 2) * 0.06))
			_add_box(parent, "CrestTip%02d" % index, Vector3(0.065, 0.055, 0.075), Vector3(0, head_y + 0.49 + (index % 3) * 0.025, -0.23 + index * 0.10), hair_color.lightened(0.08 + (index % 2) * 0.04))
	else:
		# Boczne kosmyki i tylna kitka.
		_add_box(parent, "TopHair", Vector3(0.64, 0.16, 0.54), Vector3(0, head_y + 0.31, -0.03), hair_color)
		for side in [-1.0, 1.0]:
			var prefix := "Left" if side < 0 else "Right"
			_add_box(parent, "%sSideLock" % prefix, Vector3(0.12, 0.30 + detail * 0.035, 0.16), Vector3(side * 0.35, head_y + 0.08, -0.01), hair_color)
			_add_box(parent, "%sSideLockTip" % prefix, Vector3(0.075, 0.080, 0.115), Vector3(side * 0.36, head_y - 0.110 - detail * 0.012, 0.015), hair_color.lightened(0.05))
		for index in range(2 + detail / 2):
			_add_box(parent, "BackLock%02d" % index, Vector3(0.18, 0.18, 0.20), Vector3(0, head_y + 0.18 - index * 0.14, -0.36 - index * 0.06), hair_color.darkened(index * 0.04))
			_add_box(parent, "BackLockTip%02d" % index, Vector3(0.100, 0.075, 0.120), Vector3(0, head_y + 0.075 - index * 0.14, -0.405 - index * 0.06), hair_color.darkened(index * 0.04).lightened(0.04))


static func _build_equipment(parent: Node3D, body_type: int, armor: Color) -> void:
	var slim := body_type == 2
	var torso_width := 0.72 if slim else 0.84
	var shoulder_y := 1.13 if slim else 1.04
	var chest := Node3D.new()
	chest.name = "Chest"
	parent.add_child(chest)
	_add_box(chest, "PaddedTunic", Vector3(torso_width + 0.12, 0.58, 0.120), Vector3(0, 0.79 if slim else 0.73, 0.300), armor.darkened(0.16))
	_add_box(chest, "Breastplate", Vector3(torso_width + 0.02, 0.50, 0.112), Vector3(0, 0.88 if slim else 0.82, 0.372), armor)
	_add_box(chest, "ChestTrimTop", Vector3(torso_width - 0.08, 0.070, 0.030), Vector3(0, 1.10 if slim else 1.02, 0.438), DEFAULT_METAL.darkened(0.18))
	_add_box(chest, "ChestTrimBottom", Vector3(torso_width - 0.03, 0.075, 0.030), Vector3(0, 0.66 if slim else 0.61, 0.438), DEFAULT_METAL.darkened(0.22))
	_add_box(chest, "CentralPlate", Vector3(0.180, 0.350, 0.035), Vector3(0, 0.86 if slim else 0.80, 0.455), armor.lightened(0.09))
	_add_box(chest, "CentralPlateGem", Vector3(0.085, 0.085, 0.040), Vector3(0, 0.86 if slim else 0.80, 0.482), Color("#5ad9c7"), Vector3(0, 0, deg_to_rad(45)))
	_add_box(chest, "Belt", Vector3(torso_width + 0.06, 0.12, 0.58), Vector3(0, 0.54, 0), DEFAULT_LEATHER)
	_add_box(chest, "Buckle", Vector3(0.15, 0.13, 0.044), Vector3(0, 0.54, 0.324), DEFAULT_METAL)
	_add_box(chest, "ArmorSkirt", Vector3(torso_width - 0.06, 0.19, 0.110), Vector3(0, 0.39, 0.270), armor.darkened(0.22))
	for side in [-1.0, 1.0]:
		var prefix := "Left" if side < 0 else "Right"
		_add_box(chest, "%sShoulder" % prefix, Vector3(0.32, 0.18, 0.42), Vector3(side * (torso_width * 0.5 + 0.13), shoulder_y, 0), armor.lightened(0.08))
		_add_box(chest, "%sShoulderTrim" % prefix, Vector3(0.255, 0.048, 0.435), Vector3(side * (torso_width * 0.5 + 0.13), shoulder_y + 0.090, 0.010), DEFAULT_METAL.darkened(0.20))

	var sword := Node3D.new()
	sword.name = "Sword"
	parent.add_child(sword)
	sword.position = Vector3(0.60 if slim else 0.66, 0.72, 0.03)
	sword.rotation.z = deg_to_rad(-14)
	_add_box(sword, "Blade", Vector3(0.13, 0.92, 0.08), Vector3(0, 0.30, 0), DEFAULT_METAL)
	_add_box(sword, "BladeTip", Vector3(0.09, 0.14, 0.06), Vector3(0, 0.83, 0), DEFAULT_METAL.lightened(0.08), Vector3(0, 0, deg_to_rad(45)))
	_add_box(sword, "BladeEdge", Vector3(0.035, 0.760, 0.087), Vector3(0.050, 0.330, 0.004), DEFAULT_METAL.lightened(0.18))
	_add_box(sword, "Guard", Vector3(0.34, 0.09, 0.13), Vector3(0, -0.20, 0), DEFAULT_LEATHER.lightened(0.08))
	_add_box(sword, "Grip", Vector3(0.10, 0.30, 0.11), Vector3(0, -0.38, 0), DEFAULT_LEATHER.darkened(0.18))
	_add_box(sword, "Pommel", Vector3(0.135, 0.075, 0.135), Vector3(0, -0.555, 0), DEFAULT_METAL.darkened(0.08))

	var shield := Node3D.new()
	shield.name = "Shield"
	parent.add_child(shield)
	shield.position = Vector3(-0.62 if slim else -0.68, 0.78, 0.16)
	_add_box(shield, "ShieldCore", Vector3(0.10, 0.62, 0.58), Vector3.ZERO, armor.darkened(0.10), Vector3(0, deg_to_rad(6), 0))
	_add_box(shield, "ShieldBandTop", Vector3(0.035, 0.10, 0.60), Vector3(0.065, 0.22, 0), DEFAULT_METAL.darkened(0.10))
	_add_box(shield, "ShieldBandBottom", Vector3(0.035, 0.10, 0.60), Vector3(0.065, -0.22, 0), DEFAULT_METAL.darkened(0.10))
	_add_box(shield, "ShieldBoss", Vector3(0.055, 0.20, 0.20), Vector3(0.09, 0, 0), DEFAULT_METAL)
	for rivet in range(4):
		var y := -0.210 if rivet < 2 else 0.210
		var z := -0.170 if rivet % 2 == 0 else 0.170
		_add_box(shield, "ShieldRivet%02d" % (rivet + 1), Vector3(0.067, 0.050, 0.050), Vector3(0.112, y, z), DEFAULT_METAL.lightened(0.08))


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


static func _add_emissive_box(parent: Node3D, node_name: String, size: Vector3, position: Vector3, color: Color, emission_energy := 1.2) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = emission_energy
	material.roughness = 0.55
	mesh.material = material
	instance.mesh = mesh
	instance.position = position
	parent.add_child(instance)
	return instance


static func _slot_node_name(slot: StringName) -> String:
	match slot:
		&"chest": return "Chest"
		&"sword": return "Sword"
		&"shield": return "Shield"
	return ""


static func _count_meshes(node: Node) -> int:
	var count := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		count += _count_meshes(child)
	return count


static func _as_color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		return value
	if value is String and Color.from_string(value, Color.TRANSPARENT) != Color.TRANSPARENT:
		return Color(value)
	return fallback
