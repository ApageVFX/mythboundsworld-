class_name PurrianGearLibrary
extends RefCounted

## Startowy zestaw ekwipunku "Straz Purrian".
##
## Wszystkie wspolrzedne sa ZNORMALIZOWANE do skorupy slotu:
## 0.0 = dolna/lewa/tylna sciana, 1.0 = gorna/prawa/przednia.
## Wartosci spoza 0..1 celowo wystaja (grzebien helmu, klamra pasa).
##
## Zaden wpis nie zna wymiarow Purrianina. Dolozenie drugiej rasy = dopisanie
## jej fit-boxow w spec JSON; te same definicje zbroi zadzialaja bez zmian.

const _HELM_FACE_GAP := "Pasy y 0.32-0.72 z przodu zostaja puste - tam sa oczy i pysk."


## Segment zbroi. `chamfer` (w VU) scina narozniki schodkiem o `steps` stopni -
## bez tego plyty pancerza wygladalyby jak klocki doklejone do oblego ciala.
## `round_y` scina dodatkowo gore i dol; uzywane tam, gdzie element ma byc oble
## z kazdej strony (rekawice, naramienniki).
static func seg(
	name: String, x: Array, y: Array, z: Array, color: String,
	emission := 0.0, chamfer := 0.0, steps := 2, round_y := false
) -> Dictionary:
	return {
		"name": name, "x": x, "y": y, "z": z, "color": color, "emission": emission,
		"chamfer": chamfer, "steps": steps, "round_y": round_y,
	}


static func guard_helm() -> Dictionary:
	return {
		"id": "guard_helm", "slot": "helmet", "name": "Helm Strazy",
		"palette": {"primary": "metal", "secondary": "metal_dark", "trim": "accent"},
		"segments": [
			seg("Dome", [0.0, 1.0], [0.76, 1.0], [0.0, 1.0], "primary", 0.0, 0.5, 4, true),
			seg("Brim", [0.0, 1.0], [0.71, 0.77], [0.82, 1.0], "secondary"),
			seg("BackPlate", [0.0, 1.0], [0.28, 0.76], [0.0, 0.22], "primary", 0.0, 0.25, 4),
			seg("Nasal", [0.433, 0.567], [0.34, 0.74], [0.91, 1.03], "secondary"),
			seg("Crest", [0.417, 0.583], [1.0, 1.16], [0.15, 0.85], "trim", 0.0, 0.25, 2),
			seg("CheekL", [0.0, 0.15], [0.24, 0.76], [0.10, 0.94], "primary", 0.0, 0.25, 4),
			seg("CheekR", [0.85, 1.0], [0.24, 0.76], [0.10, 0.94], "primary", 0.0, 0.25, 4),
			seg("CheekTrimL", [-0.02, 0.17], [0.24, 0.32], [0.10, 0.94], "trim"),
			seg("CheekTrimR", [0.83, 1.02], [0.24, 0.32], [0.10, 0.94], "trim"),
		],
	}


static func guard_breastplate() -> Dictionary:
	return {
		"id": "guard_breastplate", "slot": "chest", "name": "Napiersnik Strazy",
		"palette": {"primary": "metal", "secondary": "metal_dark", "trim": "accent"},
		"segments": [
			seg("Front", [0.0, 1.0], [0.0, 1.0], [0.743, 1.0], "primary", 0.0, 0.5, 4),
			seg("Back", [0.044, 0.956], [0.044, 1.0], [0.0, 0.229], "secondary", 0.0, 0.5, 4),
			seg("Collar", [0.0, 1.0], [0.889, 1.0], [0.0, 1.0], "secondary", 0.0, 0.5, 4),
			seg("Skirt", [0.0, 1.0], [0.0, 0.10], [0.686, 1.014], "trim"),
			seg("Rib", [0.367, 0.633], [0.133, 0.844], [1.0, 1.10], "secondary"),
			seg("Gem", [0.422, 0.578], [0.667, 0.822], [1.057, 1.143], "gem", 1.6),
		],
	}


static func guard_belt() -> Dictionary:
	return {
		"id": "guard_belt", "slot": "belt", "name": "Pas Strazy",
		"palette": {"primary": "leather", "trim": "accent"},
		"segments": [
			seg("Strap", [0.0, 1.0], [0.0, 1.0], [0.0, 1.0], "primary", 0.0, 0.5, 4),
			seg("Buckle", [0.37, 0.629], [-0.1, 1.1], [1.0, 1.077], "trim"),
		],
	}


static func guard_pauldron(side: String) -> Dictionary:
	return {
		"id": "guard_pauldron_%s" % side, "slot": "shoulder_%s" % side,
		"name": "Naramiennik Strazy",
		"palette": {"primary": "metal", "trim": "accent"},
		"segments": [
			seg("Cap", [0.0, 1.0], [0.55, 1.0], [0.0, 1.0], "primary", 0.0, 0.25, 4, true),
			seg("Lower", [0.10, 0.90], [0.20, 0.575], [0.111, 0.889], "primary", 0.0, 0.25, 4),
			seg("Stud", [0.18, 0.82], [1.0, 1.175], [0.20, 0.80], "trim"),
		],
	}


static func guard_bracer(side: String) -> Dictionary:
	return {
		"id": "guard_bracer_%s" % side, "slot": "bracer_%s" % side,
		"name": "Karwasz Strazy",
		"palette": {"primary": "metal_dark", "trim": "accent"},
		"segments": [
			seg("Plate", [0.0, 1.0], [0.0, 1.0], [0.0, 1.0], "primary", 0.0, 0.25, 4),
			seg("Rim", [-0.043, 1.043], [0.844, 1.0], [-0.043, 1.043], "trim"),
		],
	}


static func guard_glove(side: String) -> Dictionary:
	return {
		"id": "guard_glove_%s" % side, "slot": "glove_%s" % side,
		"name": "Rekawica Strazy",
		"palette": {"primary": "leather", "trim": "metal_dark"},
		"segments": [
			seg("Mitt", [0.0, 1.0], [0.0, 1.0], [0.0, 1.0], "primary", 0.0, 0.25, 4, true),
			seg("Cuff", [-0.033, 1.033], [0.80, 1.0], [-0.033, 1.033], "trim"),
		],
	}


static func guard_boot(side: String) -> Dictionary:
	return {
		"id": "guard_boot_%s" % side, "slot": "boot_%s" % side,
		"name": "But Strazy",
		"palette": {"primary": "leather", "secondary": "metal_dark", "trim": "accent"},
		"segments": [
			seg("Shaft", [0.0, 1.0], [0.169, 0.862], [0.092, 0.862], "primary", 0.0, 0.25, 4),
			seg("Sole", [0.0, 1.0], [0.0, 0.169], [0.0, 1.0], "secondary", 0.0, 0.25, 4),
			seg("Toe", [0.067, 0.933], [0.169, 0.40], [0.754, 1.0], "secondary", 0.0, 0.25, 2),
			seg("Cuff", [-0.044, 1.044], [0.862, 1.0], [0.062, 0.892], "trim"),
		],
	}


static func guard_leggings(side: String) -> Dictionary:
	return {
		"id": "guard_leggings_%s" % side, "slot": "legs_%s" % side,
		"name": "Nogawica Strazy",
		"palette": {"primary": "leather", "secondary": "metal_dark", "trim": "accent"},
		"segments": [
			seg("ThighWrap", [0.0, 1.0], [0.0, 1.0], [0.0, 1.0], "primary", 0.0, 0.25, 3, true),
			seg("TopRim", [-0.04, 1.04], [0.80, 1.0], [-0.04, 1.04], "secondary"),
			seg("KneeMark", [0.18, 0.82], [0.0, 0.25], [0.86, 1.04], "trim"),
		],
	}


static func guard_cloak() -> Dictionary:
	return {
		"id": "guard_cloak", "slot": "back", "name": "Plaszcz Strazy",
		"palette": {"primary": "scarf_dark", "trim": "scarf"},
		"segments": [
			seg("Cloth", [0.0, 1.0], [0.0, 1.0], [0.0, 1.0], "primary"),
			seg("Collar", [-0.04, 1.04], [0.929, 1.0], [-0.8, 1.4], "trim"),
		],
	}


static func simple_ring(side: String) -> Dictionary:
	return {
		"id": "signet_ring_%s" % side, "slot": "ring_%s" % side, "name": "Sygnet",
		"palette": {"primary": "accent"},
		"segments": [seg("Band", [0.0, 1.0], [0.0, 1.0], [0.0, 1.0], "primary", 0.0, 0.25, 2, true)],
	}


## Kompletny zestaw startowy gotowy do PurrianEquipment.equip_set().
static func guard_set() -> Dictionary:
	return {
		"helmet": guard_helm(),
		"chest": guard_breastplate(),
		"belt": guard_belt(),
		"shoulder_l": guard_pauldron("l"),
		"shoulder_r": guard_pauldron("r"),
		"bracer_l": guard_bracer("l"),
		"bracer_r": guard_bracer("r"),
		"glove_l": guard_glove("l"),
		"glove_r": guard_glove("r"),
		"boot_l": guard_boot("l"),
		"boot_r": guard_boot("r"),
		"back": guard_cloak(),
		"ring_l": simple_ring("l"),
		"ring_r": simple_ring("r"),
	}


## Wariant kolorystyczny bez zmiany geometrii - tak robi sie tiery przedmiotow.
## retint(guard_set(), {"metal": "accent"}) da "zlota" wersje calego kompletu.
static func retint(set_def: Dictionary, mapping: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for slot_id in set_def.keys():
		var gear: Dictionary = (set_def[slot_id] as Dictionary).duplicate(true)
		var palette: Dictionary = gear.get("palette", {})
		for role in palette.keys():
			var target := str(palette[role])
			if mapping.has(target):
				palette[role] = str(mapping[target])
		gear["palette"] = palette
		out[slot_id] = gear
	return out
