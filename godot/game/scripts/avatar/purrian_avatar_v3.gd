class_name PurrianAvatarV3
extends RefCounted

## Budowniczy awatara - data-driven, z rigiem i slotami. Obsluguje wszystkie
## rasy: build_avatar({"race": "krasnoludy"}). Domyslna rasa to Purrianie.
##
## Roznice wobec v2 (purrian_avatar_builder.gd):
##  1. Proporcje i wszystkie bryly siedza w JSON-ie, nie w kodzie.
##  2. Wszystko lezy na siatce VU - koniec z rozmiarami typu 0.0125,
##     ktore powodowaly z-fighting i efekt "naklejonej" twarzy.
##  3. Jest rig kosci -> model da sie animowac i pozowac.
##  4. Ekwipunek wiesza sie na socketach i sam ukrywa kolidujace czesci ciala.
##  5. Jedna wspoldzielona siatka + cache materialow zamiast ~100 osobnych.

const Rig := preload("res://scripts/avatar/purrian_rig.gd")

const HAIR_VARIANT_COUNT := 20
const FACE_VARIANT_COUNT := 20
const BODY_TYPES := [1, 2]

## body_type 2 jest smuklejszy i wyzszy - realizujemy to mnoznikami kosci,
## a nie recznym przepisywaniem wspolrzednych kazdej bryly.
const BODY_TYPE_TUNING := {
	1: {"limb_scale": 1.0, "torso_width": 1.0, "height": 1.0},
	2: {"limb_scale": 1.12, "torso_width": 0.92, "height": 1.05},
}


static func build_avatar(options: Dictionary = {}) -> Node3D:
	var race_id := str(options.get("race", Rig.DEFAULT_RACE))
	var spec := Rig.get_spec(race_id)
	if spec.is_empty():
		push_error("PurrianAvatarV3: brak specyfikacji rasy %s" % race_id)
		return Node3D.new()

	var body_type: int = clampi(int(options.get("body_type", 1)), 1, 2)
	var face_index: int = posmod(int(options.get("face_index", 0)), FACE_VARIANT_COUNT)
	var hair_index: int = posmod(int(options.get("hair_index", 0)), HAIR_VARIANT_COUNT)
	var scale_factor := float(options.get("scale", 1.0))
	var colors := resolve_palette(options)

	var rig: Dictionary = Rig.build_rig(scale_factor, race_id)
	var root := Node3D.new()
	root.name = str(options.get("name", "PurrianAvatar"))
	var rig_root: Node3D = rig["root"]
	root.add_child(rig_root)

	_apply_body_type(rig, body_type, scale_factor, race_id)
	_build_body_parts(rig, spec, colors, scale_factor, race_id)
	_build_face_variant(rig, spec, colors, face_index, scale_factor, race_id)
	_build_hair_variant(rig, spec, colors, hair_index, scale_factor, race_id)

	root.set_meta("cube_forge_avatar", true)
	root.set_meta("visual_id", "purrian_rigged_voxel_avatar_v3")
	root.set_meta("body_type", body_type)
	root.set_meta("face_index", face_index)
	root.set_meta("hair_index", hair_index)
	root.set_meta("race_id", race_id)
	root.set_meta("voxel_size", Rig.voxel_size(race_id) * scale_factor)
	root.set_meta("palette", colors)
	root.set_meta("bones", rig["bones"])
	root.set_meta("sockets", rig["sockets"])
	root.set_meta("equipped", {})
	root.set_meta("hidden_by_slot", {})
	if bool(options.get("bake", false)):
		bake(root)
	return root


## Scala bryly w jedna siatke na (kosc, grupa, rola koloru).
##
## Siatka jest gesta i krawedzie sa sciete schodkiem, wiec jedna logiczna
## bryla to kilka klockow - w pelni wyposazona postac ma ich kilkaset.
## Dla gracza to bez znaczenia, dla tlumu NPC-ow juz nie.
##
## WAZNE: wolaj to PO zalozeniu ekwipunku. Po scaleniu nie da sie juz chowac
## pojedynczych bryl po nazwie (grupy i role koloru dzialaja dalej), wiec
## awatar gracza - ten, ktory przebiera sie w kreatorze - zostaw niescalony.
static func bake(avatar: Node3D) -> Dictionary:
	var stats := Rig.bake_node(avatar)
	avatar.set_meta("baked", true)
	avatar.set_meta("bake_stats", stats)
	return stats


# --------------------------------------------------------------- proporcje
static func _apply_body_type(rig: Dictionary, body_type: int, scale_factor: float,
		race_id := Rig.DEFAULT_RACE) -> void:
	var tuning: Dictionary = BODY_TYPE_TUNING.get(body_type, BODY_TYPE_TUNING[1])
	var vu := Rig.voxel_size(race_id) * scale_factor
	var limb: float = float(tuning["limb_scale"])
	var width: float = float(tuning["torso_width"])
	var bones: Dictionary = rig["bones"]

	# Smuklejsza sylwetka = dluzsze konczyny i wezszy rozstaw barkow/bioder.
	for id in ["ForearmL", "ForearmR", "HandL", "HandR", "ShinL", "ShinR", "FootL", "FootR"]:
		if bones.has(id):
			var n: Node3D = bones[id]
			n.position.y *= limb
	for id in ["ShoulderL", "ShoulderR", "ThighL", "ThighR"]:
		if bones.has(id):
			var n2: Node3D = bones[id]
			n2.position.x *= width
	if bones.has("Chest"):
		(bones["Chest"] as Node3D).position.y += (limb - 1.0) * 2.0 * vu


# ------------------------------------------------------------------ paleta
static func resolve_palette(options: Dictionary = {}) -> Dictionary:
	var spec := Rig.get_spec(str(options.get("race", Rig.DEFAULT_RACE)))
	var out: Dictionary = {}
	for key in spec.get("fixed_colors", {}).keys():
		out[key] = _as_color(spec["fixed_colors"][key], Color.MAGENTA)

	var palette_id := str(options.get("palette", ""))
	if palette_id.is_empty() and not spec.get("palettes", []).is_empty():
		palette_id = str(spec["palettes"][0].get("id", ""))
	for entry in spec.get("palettes", []):
		if str(entry.get("id", "")) != palette_id:
			continue
		for key in entry.keys():
			if key in ["id", "name"]:
				continue
			out[key] = _as_color(entry[key], Color.MAGENTA)
		break

	# Pochodne odcienie liczymy, zeby paleta w JSON-ie miala tylko 6 pol.
	var fur: Color = out.get("fur", Color("#2b4f5c"))
	out["fur_light"] = out.get("fur_light", fur.lightened(0.16))
	out["fur_dark"] = out.get("fur_dark", fur.darkened(0.28))
	out["belly"] = out.get("belly", fur.lightened(0.34))
	var scarf: Color = out.get("scarf", Color("#a94752"))
	out["scarf_light"] = scarf.lightened(0.18)
	out["scarf_dark"] = scarf.darkened(0.26)

	# Kolor oczu jest odciety od palety futra - gracz miesza je niezaleznie.
	# Kreator moze podac gotowy preset po ID albo surowy kolor.
	var eye_id := str(options.get("eye_color_id", ""))
	if not eye_id.is_empty():
		for preset in spec.get("eye_colors", []):
			if str(preset.get("id", "")) == eye_id:
				out["eye"] = _as_color(preset.get("color", "#ffd23d"), Color("#ffd23d"))
				break

	# Nadpisania per-postac (kreator postaci podaje je bezposrednio).
	# Nazwy zgodne z v2, zeby stary kod wywolujacy nie wymagal zmian.
	var overrides := {
		"fur_color": "fur", "fur_light_color": "fur_light", "fur_dark_color": "fur_dark",
		"eye_color": "eye", "scarf_color": "scarf", "armor_color": "metal",
		"belly_color": "belly",
	}
	for key in overrides.keys():
		if options.has(key):
			var role: String = overrides[key]
			out[role] = _as_color(options[key], out.get(role, Color.MAGENTA))
	if options.has("scarf_color"):
		out["scarf_light"] = out["scarf"].lightened(0.18)
		out["scarf_dark"] = out["scarf"].darkened(0.26)
	return out


# ------------------------------------------------------------------- bryly
static func _build_body_parts(
	rig: Dictionary, spec: Dictionary, colors: Dictionary, scale_factor: float,
	race_id := Rig.DEFAULT_RACE
) -> void:
	var bones: Dictionary = rig["bones"]
	var emissive: Dictionary = spec.get("emissive_roles", {})
	for p in spec.get("body_parts", []):
		var bone_id := str(p.get("bone", ""))
		if not bones.has(bone_id):
			push_warning("PurrianAvatarV3: bryla %s wskazuje na nieznana kosc %s" % [p.get("name"), bone_id])
			continue
		var role := str(p.get("color", "fur"))
		var mn: Array = p.get("min", [0, 0, 0])
		var sz: Array = p.get("size", [1, 1, 1])
		var mesh := Rig.add_voxel_box(
			bones[bone_id],
			str(p.get("name", "Part")),
			Vector3(float(mn[0]), float(mn[1]), float(mn[2])),
			Vector3(float(sz[0]), float(sz[1]), float(sz[2])),
			colors.get(role, Color.MAGENTA),
			float(emissive.get(role, 0.0)),
			scale_factor,
			race_id
		)
		mesh.set_meta("body_group", str(p.get("group", bone_id)))
		mesh.set_meta("color_role", role)


# ----------------------------------------------------------- warianty twarzy
## Warianty NIE zmieniaja geometrii glowy - modyfikuja tylko oczy i znaczenia.
## Dzieki temu kazdy helm pasuje do kazdej twarzy bez wyjatkow.
static func _build_face_variant(
	rig: Dictionary, _spec: Dictionary, colors: Dictionary, face_index: int,
	scale_factor: float, race_id := Rig.DEFAULT_RACE
) -> void:
	var head: Node3D = rig["bones"].get("Head")
	if head == null:
		return
	var group := face_index / 5
	var variant := face_index % 5
	var eye_scale: float = [1.0, 1.08, 0.92, 1.04, 0.96][variant]
	var eye_lift: float = [0.0, 0.15, -0.1, 0.25, 0.05][variant]

	for child in head.get_children():
		if not (child is MeshInstance3D):
			continue
		if not str(child.name).begins_with("Eye"):
			continue
		var m: MeshInstance3D = child
		m.scale.x *= eye_scale
		m.scale.y *= eye_scale
		m.position.y += eye_lift * Rig.voxel_size(race_id) * scale_factor

	var marks := Node3D.new()
	marks.name = "FaceMarks"
	head.add_child(marks)
	match group:
		1:
			for sgn in [-1.0, 1.0]:
				Rig.add_voxel_range(marks, "Freckle%s" % ("L" if sgn < 0 else "R"),
					Vector2(sgn * 3.9 - 0.8, sgn * 3.9 + 0.8), Vector2(3.0, 3.6),
					Vector2(4.4, 4.7), colors["fur_dark"], 0.0, scale_factor, race_id)
		2:
			Rig.add_voxel_range(marks, "Blaze", Vector2(-0.9, 0.9), Vector2(6.6, 8.9),
				Vector2(4.3, 4.6), colors["belly"], 0.0, scale_factor, race_id)
		3:
			for sgn in [-1.0, 1.0]:
				Rig.add_voxel_range(marks, "WarPaint%s" % ("L" if sgn < 0 else "R"),
					Vector2(sgn * 2.75 - 1.5, sgn * 2.75 + 1.5), Vector2(3.6, 4.2),
					Vector2(4.4, 4.7), colors["scarf"], 0.0, scale_factor, race_id)
		4:
			Rig.add_voxel_range(marks, "MaskPatch", Vector2(-4.6, 4.6), Vector2(3.9, 6.9),
				Vector2(4.2, 4.45), colors["fur_dark"], 0.0, scale_factor, race_id)


# ---------------------------------------------------------- warianty fryzur
## Fryzura zawsze siedzi w rodzinie "Hair", zeby helm mogl ja ukryc jednym
## wpisem w spec (hides: ["Hair.*"]).
static func _build_hair_variant(
	rig: Dictionary, _spec: Dictionary, colors: Dictionary, hair_index: int,
	scale_factor: float, race_id := Rig.DEFAULT_RACE
) -> void:
	var head: Node3D = rig["bones"].get("Head")
	if head == null:
		return
	var hair := Node3D.new()
	hair.name = "Hair"
	head.add_child(hair)

	var family := hair_index / 5
	var detail := hair_index % 5
	var base: Color = colors["fur_dark"].lightened(0.06 + family * 0.05)
	var top := 9.0  # gorna plaszczyzna glowy w VU

	match family:
		0:  # kepki miedzy uszami
			for i in range(2 + detail):
				var x := (i - (1 + detail) * 0.5) * 1.2
				Rig.add_voxel_range(hair, "Tuft%02d" % i, Vector2(x - 0.5, x + 0.5),
					Vector2(top, top + 0.9 + (i % 2) * 0.5), Vector2(-1.4, 1.4),
					base, 0.0, scale_factor, race_id)
		1:  # grzywka opadajaca na czolo, nigdy na oczy
			Rig.add_voxel_range(hair, "HairCap", Vector2(-5.5, 5.5), Vector2(top - 0.6, top + 0.7),
				Vector2(-4.5, 4.5), base, 0.0, scale_factor, race_id)
			for i in range(3 + detail / 2):
				var bx := (i - 1.5) * 1.4
				Rig.add_voxel_range(hair, "Bang%02d" % i, Vector2(bx - 0.65, bx + 0.65),
					Vector2(6.9 - (i % 2) * 0.5, top), Vector2(4.4, 4.9),
					base.lightened(i * 0.03), 0.0, scale_factor, race_id)
		2:  # niski grzebien wzdluz czaszki
			for i in range(3 + detail):
				var z := -3.6 + i * 1.1
				Rig.add_voxel_range(hair, "Crest%02d" % i, Vector2(-0.7, 0.7),
					Vector2(top, top + 1.0 + (i % 3) * 0.35), Vector2(z, z + 1.0),
					base.lightened((i % 2) * 0.06), 0.0, scale_factor, race_id)
		_:  # boczne kosmyki + kitka z tylu
			Rig.add_voxel_range(hair, "TopHair", Vector2(-5.0, 5.0), Vector2(top - 0.5, top + 0.6),
				Vector2(-4.2, 3.4), base, 0.0, scale_factor, race_id)
			for sgn in [-1.0, 1.0]:
				var pre := "L" if sgn < 0 else "R"
				var x0: float = sgn * 5.5
				Rig.add_voxel_range(hair, "SideLock%s" % pre,
					Vector2(minf(x0, x0 - sgn * 0.9), maxf(x0, x0 - sgn * 0.9)),
					Vector2(top - 3.4 - detail * 0.3, top), Vector2(-2.4, 1.6),
					base, 0.0, scale_factor, race_id)
			for i in range(2 + detail / 2):
				Rig.add_voxel_range(hair, "BackLock%02d" % i, Vector2(-1.1, 1.1),
					Vector2(top - 1.4 - i * 1.5, top + 0.2 - i * 1.5),
					Vector2(-5.4 - i * 0.6, -4.2 - i * 0.6),
					base.darkened(i * 0.05), 0.0, scale_factor, race_id)


# ------------------------------------------------- customizacja w kreatorze
## Podmienia kolor oczu na zywym awatarze, bez przebudowy modelu.
## Kreator postaci moze to wolac na kazdy ruch suwaka.
##
## Rola "eye" jest uzywana WYLACZNIE przez bryly oczu, wiec ta funkcja nie
## rusza niczego innego - futro, szal i zbroja zostaja nietkniete.
static func set_eye_color(avatar: Node3D, color: Variant) -> int:
	if avatar == null:
		return 0
	var target := _as_color(color, Color("#ffd23d"))
	var energy := float(Rig.get_spec(str(avatar.get_meta("race_id", Rig.DEFAULT_RACE)))
		.get("emissive_roles", {}).get("eye", 1.6))
	var material := Rig.get_material(target, energy)
	var changed := _recolor_role(avatar, "eye", material)
	var palette: Dictionary = avatar.get_meta("palette", {})
	palette["eye"] = target
	avatar.set_meta("palette", palette)
	avatar.set_meta("eye_color", target)
	return changed


## To samo dla dowolnej roli koloru (futro, szal, poduszeczki lap...).
static func set_role_color(avatar: Node3D, role: String, color: Variant) -> int:
	if avatar == null:
		return 0
	var target := _as_color(color, Color.MAGENTA)
	var energy := float(Rig.get_spec(str(avatar.get_meta("race_id", Rig.DEFAULT_RACE)))
		.get("emissive_roles", {}).get(role, 0.0))
	var changed := _recolor_role(avatar, role, Rig.get_material(target, energy))
	var palette: Dictionary = avatar.get_meta("palette", {})
	palette[role] = target
	avatar.set_meta("palette", palette)
	return changed


static func _recolor_role(node: Node, role: String, material: StandardMaterial3D) -> int:
	var changed := 0
	if node is MeshInstance3D and str(node.get_meta("color_role", "")) == role:
		(node as MeshInstance3D).material_override = material
		changed += 1
	for child in node.get_children():
		changed += _recolor_role(child, role, material)
	return changed


## Gotowe swatche do UI kreatora: [{id, name, color}, ...]
static func get_eye_color_presets(race_id := Rig.DEFAULT_RACE) -> Array:
	return Rig.get_spec(race_id).get("eye_colors", [])


## Presety palety futra: [{id, name, fur, eye, scarf, ...}, ...]
static func get_palette_presets(race_id := Rig.DEFAULT_RACE) -> Array:
	return Rig.get_spec(race_id).get("palettes", [])


## Lista wszystkich ras do kreatora postaci.
static func get_races() -> Array:
	return Rig.get_races()


static func _as_color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		return value
	if value is String:
		var parsed := Color.from_string(String(value), Color.TRANSPARENT)
		if parsed != Color.TRANSPARENT:
			return parsed
	return fallback


static func get_supported_options(race_id := Rig.DEFAULT_RACE) -> Dictionary:
	var spec := Rig.get_spec(race_id)
	var palettes := PackedStringArray()
	for p in spec.get("palettes", []):
		palettes.append(str(p.get("id", "")))
	return {
		"race_id": str(spec.get("race_id", "purrianie")),
		"body_types": BODY_TYPES.duplicate(),
		"face_variants": FACE_VARIANT_COUNT,
		"hair_variants": HAIR_VARIANT_COUNT,
		"equipment_slots": Rig.slot_ids(race_id),
		"palettes": palettes,
		"voxel_size": Rig.voxel_size(race_id),
	}
