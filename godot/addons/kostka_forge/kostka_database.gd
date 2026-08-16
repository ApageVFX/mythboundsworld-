extends Node

## Runtime database for data exported by CubeForge.
const DEFAULT_DATA_PATH := "res://data/cubeforge_game_data.json"
const LEGACY_DATA_PATH := "res://data/kostka_forge_game_data.json"
const HUMANOID_RIG_PARTS: Array[String] = [
	"body", "head", "arm_l", "arm_r", "hand_l", "hand_r", "leg_l", "leg_r",
	"weapon", "shield", "tail", "sheath_back", "sheath_hip"
]
const EQUIPMENT_SOCKET_PARENTS := {
	"equipment_head": "head",
	"equipment_scarf": "body",
	"equipment_back": "body",
	"equipment_chest": "body",
	"equipment_waist": "body",
	"equipment_hands": "body",
	"equipment_legs": "body",
	"equipment_feet": "body",
	"equipment_ring": "body",
	"equipment_amulet": "body",
	"equipment_trinket": "body",
	"equipment_main_hand": "weapon",
	"equipment_off_hand": "shield",
	"equipment_sheath_back": "sheath_back",
	"equipment_sheath_hip": "sheath_hip"
}
const ITEM_SLOT_SOCKETS := {
	"head": "equipment_head",
	"scarf": "equipment_scarf",
	"back": "equipment_back",
	"chest": "equipment_chest",
	"waist": "equipment_waist",
	"hands": "equipment_hands",
	"legs": "equipment_legs",
	"feet": "equipment_feet",
	"ring": "equipment_ring",
	"amulet": "equipment_amulet",
	"trinket": "equipment_trinket",
	"main_hand": "equipment_main_hand",
	"off_hand": "equipment_off_hand",
	"two_hand": "equipment_main_hand"
}

var project: Dictionary = {}
var indexes: Dictionary = {}
var last_error: String = ""
var _loot_entries_cache: Dictionary = {}
var _model_mesh_cache: Dictionary = {}

func _ready() -> void:
	if FileAccess.file_exists(DEFAULT_DATA_PATH):
		load_database(DEFAULT_DATA_PATH)
	elif FileAccess.file_exists(LEGACY_DATA_PATH):
		load_database(LEGACY_DATA_PATH)
	else:
		push_warning("CubeForge: brak pliku %s (obsługiwany jest też stary %s)" % [DEFAULT_DATA_PATH, LEGACY_DATA_PATH])

func load_database(path: String = DEFAULT_DATA_PATH) -> bool:
	last_error = ""
	if not FileAccess.file_exists(path):
		return _fail("Nie znaleziono pliku danych: %s" % path)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _fail("Nie można otworzyć pliku danych: %s" % path)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return _fail("Plik nie zawiera poprawnego obiektu JSON.")
	if parsed.get("format", "") != "kostka-forge-project":
		return _fail("Nieobsługiwany format danych.")
	project = parsed
	_build_indexes()
	print("CubeForge: wczytano %d typów danych." % indexes.size())
	return true

func _build_indexes() -> void:
	indexes.clear()
	_loot_entries_cache.clear()
	_model_mesh_cache.clear()
	var data: Dictionary = project.get("data", {})
	for type_name in data:
		var by_id: Dictionary = {}
		var entries: Variant = data[type_name]
		if entries is Array:
			for entry in entries:
				if entry is Dictionary and not str(entry.get("id", "")).is_empty():
					by_id[str(entry.id)] = entry
		indexes[str(type_name)] = by_id

func get_entry(type_name: String, id: String) -> Dictionary:
	return indexes.get(type_name, {}).get(id, {})

func get_all(type_name: String) -> Array:
	var data: Dictionary = project.get("data", {})
	return data.get(type_name, [])

func has_entry(type_name: String, id: String) -> bool:
	return indexes.get(type_name, {}).has(id)

func csv_ids(value: Variant) -> Array[String]:
	var result: Array[String] = []
	for part in str(value).split(",", false):
		var clean := part.strip_edges()
		if not clean.is_empty():
			result.append(clean)
	return result

func apply_traits(base_stats: Dictionary, trait_ids: Array[String]) -> Dictionary:
	var stats := base_stats.duplicate(true)
	for trait_id in trait_ids:
		var trait_data := get_entry("traits", trait_id)
		if trait_data.is_empty():
			push_warning("CubeForge: brak traitu %s" % trait_id)
			continue
		var stat: String = str(trait_data.get("stat", ""))
		var value: float = float(trait_data.get("value", 0.0))
		match str(trait_data.get("operation", "add")):
			"multiply": stats[stat] = float(stats.get(stat, 0.0)) * value
			"override": stats[stat] = value
			_: stats[stat] = float(stats.get(stat, 0.0)) + value
	return stats

func xp_to_level(level: int) -> int:
	var settings: Dictionary = project.get("settings", {})
	var base := float(settings.get("xp_base", 100.0))
	var growth := float(settings.get("xp_growth", 1.16))
	var safe_level := maxi(1, level)
	if is_equal_approx(growth, 1.0):
		return roundi(base * (safe_level - 1))
	return roundi(base * (pow(growth, safe_level - 1) - 1.0) / (growth - 1.0))

func build_character(race_id: String, gender: String, class_id: String, specialization_id: String, level: int) -> Dictionary:
	var race := get_entry("races", race_id)
	var character_class := get_entry("classes", class_id)
	var specialization := get_entry("specializations", specialization_id)
	if race.is_empty() or character_class.is_empty():
		return {}
	var safe_level := maxi(1, level)
	var stats := {
		"health": float(race.get("base_health", 100.0)) + float(character_class.get("base_health_bonus", 0.0)) + (safe_level - 1) * 5.0,
		"speed": float(race.get("base_speed", 5.0)),
		"damage": 10.0 + float(character_class.get("base_damage_bonus", 0.0)) + (safe_level - 1) * 0.7,
		"armor": float(character_class.get("base_armor_bonus", 0.0)) + floori(safe_level / 4.0),
		"stamina": 100.0 + floori(safe_level / 2.0),
		"crit_chance": 0.05,
		"loot_luck": 0.0
	}
	var trait_ids: Array[String] = []
	_append_passive_trait(trait_ids, str(race.get("passive_ability", "")))
	_append_passive_trait(trait_ids, str(character_class.get("passive_ability", "")))
	var unlock_level := int(specialization.get("unlock_level", project.get("settings", {}).get("specialization_level", 10)))
	var specialization_active := not specialization.is_empty() and safe_level >= unlock_level
	if specialization_active:
		_append_passive_trait(trait_ids, str(specialization.get("passive_ability", "")))
	stats = apply_traits(stats, trait_ids)
	var model_key := "female_model" if gender == "female" else "male_model"
	var abilities := csv_ids(character_class.get("starting_abilities", ""))
	if specialization_active:
		for ability_id in csv_ids(specialization.get("abilities", "")):
			if ability_id not in abilities:
				abilities.append(ability_id)
		if abilities.size() <= 2 and not str(specialization.get("signature_ability", "")).is_empty():
			abilities.append(str(specialization.signature_ability))
	return {
		"race": race_id,
		"gender": gender,
		"class": class_id,
		"specialization": specialization_id if specialization_active else "",
		"level": safe_level,
		"model": race.get(model_key, ""),
		"animation_set": race.get("animation_set", ""),
		"stats": stats,
		"abilities": abilities,
		"trait_ids": trait_ids,
		"xp_total": xp_to_level(safe_level)
	}

func calculate_class_stats(race_id: String, class_id: String, level: int, core_stats: Dictionary, ratings: Dictionary = {}, equipment: Array[Dictionary] = []) -> Dictionary:
	var race := get_entry("races", race_id)
	var character_class := get_entry("classes", class_id)
	var profile := get_entry("stat_profiles", str(character_class.get("stat_profile", "")))
	if race.is_empty() or character_class.is_empty():
		return {}
	var total_core := {"strength": 0.0, "agility": 0.0, "intellect": 0.0, "stamina": 0.0, "spirit": 0.0}
	var total_ratings := {"crit_rating": 0.0, "haste_rating": 0.0, "mastery_rating": 0.0, "versatility_rating": 0.0}
	for stat in total_core:
		total_core[stat] = float(core_stats.get(stat, 0.0))
	for stat in total_ratings:
		total_ratings[stat] = float(ratings.get(stat, 0.0))
	var armor := float(character_class.get("base_armor_bonus", 0.0))
	for item in equipment:
		if not can_equip_item(class_id, item):
			continue
		armor += float(item.get("armor", 0.0))
		for stat in total_core:
			total_core[stat] += float(item.get(stat, 0.0))
		for stat in total_ratings:
			total_ratings[stat] += float(item.get(stat, 0.0))
	var safe_level := maxi(1, level)
	var speed_bonus := minf(0.10, total_core.agility * 0.0002)
	var rating_base := 200.0 + safe_level * 15.0
	return {
		"core": total_core,
		"ratings": total_ratings,
		"primary_stat": str(profile.get("primary_stat", "strength")),
		"class_power": total_core.strength * float(profile.get("strength_weight", 0.0)) + total_core.agility * float(profile.get("agility_weight", 0.0)) + total_core.intellect * float(profile.get("intellect_weight", 0.0)),
		"health": float(race.get("base_health", 100.0)) + float(character_class.get("base_health_bonus", 0.0)) + (safe_level - 1) * 5.0 + total_core.stamina * float(profile.get("stamina_health", 5.0)),
		"movement_speed": float(race.get("base_speed", 5.0)) * (1.0 + speed_bonus),
		"movement_bonus": speed_bonus,
		"dodge_chance": total_core.agility * 0.0001,
		"carry_capacity": 20.0 + total_core.strength * 0.2,
		"resource_max": 100.0 + (total_core.intellect * 2.0 if str(character_class.get("resource", "")) == "mana" else floorf(safe_level / 2.0)),
		"resource_regen": total_core.spirit * float(profile.get("spirit_regen", 0.08)),
		"armor": armor,
		"crit_chance": 0.05 + total_ratings.crit_rating / rating_base,
		"haste": total_ratings.haste_rating / rating_base,
		"mastery": total_ratings.mastery_rating / (220.0 + safe_level * 15.0),
		"versatility": total_ratings.versatility_rating / (250.0 + safe_level * 15.0)
	}

func can_equip_item(class_id: String, item: Dictionary) -> bool:
	var allowed_classes := csv_ids(item.get("allowed_classes", ""))
	if not allowed_classes.is_empty() and not allowed_classes.has(class_id):
		return false
	if str(item.get("kind", "")) != "armor" or str(item.get("armor_type", "none")) == "none":
		return true
	var character_class := get_entry("classes", class_id)
	return csv_ids(character_class.get("allowed_armor", "")).has(str(item.get("armor_type", "none")))

func get_model_asset(model_ref: String) -> Dictionary:
	var assets: Dictionary = project.get("assets", {})
	var models: Variant = assets.get("models", [])
	if not models is Array:
		return {}
	var model_id := model_ref.trim_prefix("cubeforge://models/")
	for asset in models:
		if asset is Dictionary and (str(asset.get("id", "")) == model_id or str(asset.get("ref", "")) == model_ref):
			return asset
	return {}

func get_character_part(race_id: String, part_type: String, variant: int = 1, gender: String = "all", body_type: String = "all") -> Dictionary:
	var assets: Dictionary = project.get("assets", {})
	var parts: Variant = assets.get("character_parts", [])
	if not parts is Array:
		return {}
	for part in parts:
		if not part is Dictionary or str(part.get("race_id", "")) != race_id or str(part.get("part_type", "")) != part_type:
			continue
		if part_type == "body":
			if str(part.get("gender", "all")) == gender and str(part.get("body_type", "all")) == body_type:
				return part
		elif int(part.get("variant", 0)) == variant:
			return part
	return {}

func find_character_rig(race_id: String, gender: String, body_type: String, rig_profile: String = "humanoid") -> Dictionary:
	var best_match: Dictionary = {}
	var best_score := -1
	for value in get_all("character_rigs"):
		if not value is Dictionary:
			continue
		var rig: Dictionary = value
		if str(rig.get("race_id", "")) != race_id or str(rig.get("rig_profile", "humanoid")) != rig_profile:
			continue
		var rig_gender := str(rig.get("gender", "all"))
		var rig_body_type := str(rig.get("body_type", "all"))
		if rig_gender != gender and rig_gender != "all":
			continue
		if rig_body_type != body_type and rig_body_type != "all":
			continue
		var score := (2 if rig_gender == gender else 0) + (1 if rig_body_type == body_type else 0)
		if score > best_score:
			best_match = rig
			best_score = score
	return best_match

func create_character_rig_model(rig_id: String, voxel_scale: float = -1.0) -> Node3D:
	var root := Node3D.new()
	var rig := get_entry("character_rigs", rig_id)
	root.name = str(rig.get("name", rig_id))
	if rig.is_empty():
		return root
	var rig_profile := str(rig.get("rig_profile", "humanoid"))
	var rig_scale := clampf(float(rig.get("scale", 1.0)), 0.1, 4.0)
	var parts_value: Variant = rig.get("parts", {})
	var parts: Dictionary = parts_value if parts_value is Dictionary else {}
	var effective_voxel_scale := _resolve_rig_voxel_scale(parts, voxel_scale)
	root.scale = Vector3.ONE * rig_scale
	root.set_meta("character_rig", rig_id)
	root.set_meta("rig_profile", rig_profile)
	root.set_meta("race_id", str(rig.get("race_id", "")))
	root.set_meta("gender", str(rig.get("gender", "all")))
	root.set_meta("body_type", str(rig.get("body_type", "all")))
	root.set_meta("voxel_scale", effective_voxel_scale)
	if rig_profile == "humanoid":
		for part_name in HUMANOID_RIG_PARTS:
			_ensure_rig_anchor(root, part_name)
	for raw_part_name in parts:
		var part_name := str(raw_part_name)
		var config_value: Variant = parts[raw_part_name]
		var config: Dictionary = config_value if config_value is Dictionary else {}
		var anchor := _ensure_rig_anchor(root, part_name)
		anchor.position = _vector3_value(config.get("offset", []), Vector3.ZERO) * effective_voxel_scale
		anchor.rotation_degrees = _vector3_value(config.get("rotation", []), Vector3.ZERO)
		anchor.scale = _safe_part_scale(_vector3_value(config.get("scale", []), Vector3.ONE))
		var model_ref := str(config.get("model", ""))
		if model_ref.is_empty():
			continue
		var instance := MeshInstance3D.new()
		instance.name = "Visual"
		var asset := get_model_asset(model_ref)
		if not asset.is_empty():
			instance.mesh = build_voxel_mesh(asset, effective_voxel_scale)
		else:
			var resource_path := model_ref if model_ref.begins_with("res://") else "res://" + model_ref
			if ResourceLoader.exists(resource_path):
				var resource := load(resource_path)
				if resource is Mesh:
					instance.mesh = resource
		if instance.mesh != null:
			anchor.add_child(instance)
	_ensure_equipment_sockets(root)
	return root

func create_character_rig_for(race_id: String, gender: String, body_type: String, voxel_scale: float = -1.0) -> Node3D:
	var rig := find_character_rig(race_id, gender, body_type)
	return create_character_rig_model(str(rig.get("id", "")), voxel_scale)

func attach_item_to_character_rig(rig_root: Node3D, item_id: String, slot_override: String = "") -> MeshInstance3D:
	var item := get_entry("items", item_id)
	if item.is_empty():
		return null
	var slot := slot_override if not slot_override.is_empty() else str(item.get("slot", "none"))
	var socket_name := str(ITEM_SLOT_SOCKETS.get(slot, ""))
	if socket_name.is_empty():
		return null
	var socket := rig_root.find_child(socket_name, true, false) as Node3D
	if socket == null:
		return null
	var effective_voxel_scale := float(rig_root.get_meta("voxel_scale", -1.0))
	var instance := create_item_model(item_id, effective_voxel_scale)
	if instance.mesh == null:
		return null
	instance.name = "Equipped_%s" % slot
	instance.set_meta("equipment_slot", slot)
	socket.add_child(instance)
	return instance

func _ensure_rig_anchor(root: Node3D, part_name: String) -> Node3D:
	var existing := root.get_node_or_null(NodePath(part_name))
	if existing is Node3D:
		return existing
	var anchor := Node3D.new()
	anchor.name = part_name
	anchor.set_meta("rig_part", part_name)
	root.add_child(anchor)
	return anchor

func _ensure_equipment_sockets(root: Node3D) -> void:
	for raw_socket_name in EQUIPMENT_SOCKET_PARENTS:
		var socket_name := str(raw_socket_name)
		if root.find_child(socket_name, true, false) != null:
			continue
		var parent_name := str(EQUIPMENT_SOCKET_PARENTS[raw_socket_name])
		var parent := _ensure_rig_anchor(root, parent_name)
		var socket := Node3D.new()
		socket.name = socket_name
		socket.set_meta("equipment_socket", socket_name)
		parent.add_child(socket)

func _resolve_rig_voxel_scale(parts: Dictionary, requested_scale: float) -> float:
	if requested_scale > 0.0:
		return maxf(0.001, requested_scale)
	var ordered_parts: Array[String] = ["body"]
	for raw_part_name in parts:
		var part_name := str(raw_part_name)
		if part_name != "body":
			ordered_parts.append(part_name)
	for part_name in ordered_parts:
		var config_value: Variant = parts.get(part_name, {})
		if not config_value is Dictionary:
			continue
		var asset := get_model_asset(str(config_value.get("model", "")))
		if not asset.is_empty():
			return maxf(0.001, float(asset.get("voxel_scale", 0.1)))
	return 0.1

func _vector3_value(value: Variant, fallback: Vector3) -> Vector3:
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	if value is Dictionary:
		return Vector3(float(value.get("x", fallback.x)), float(value.get("y", fallback.y)), float(value.get("z", fallback.z)))
	return fallback

func _safe_part_scale(value: Vector3) -> Vector3:
	return Vector3(
		maxf(0.001, absf(value.x)),
		maxf(0.001, absf(value.y)),
		maxf(0.001, absf(value.z))
	)

func resolve_character_look(look_id: String) -> Dictionary:
	var look := get_entry("character_looks", look_id)
	if look.is_empty():
		return {}
	var result := look.duplicate(true)
	var race_id := str(look.get("race", ""))
	var gender := str(look.get("gender", "male"))
	var body_type := str(look.get("body_type", "body_type_1"))
	if str(result.get("body_model", "")).is_empty():
		result.body_model = str(get_character_part(race_id, "body", 1, gender, body_type).get("model_ref", ""))
	if str(result.get("face_model", "")).is_empty():
		result.face_model = str(get_character_part(race_id, "face", int(look.get("face_slot", 1))).get("model_ref", ""))
	if str(result.get("hair_model", "")).is_empty():
		result.hair_model = str(get_character_part(race_id, "hair", int(look.get("hair_slot", 1))).get("model_ref", ""))
	if str(result.get("character_rig", "")).is_empty():
		var rig := find_character_rig(race_id, gender, body_type)
		result.character_rig = str(rig.get("id", ""))
	return result

func create_character_look_model(look_id: String, voxel_scale: float = -1.0) -> Node3D:
	var root := Node3D.new()
	var look := resolve_character_look(look_id)
	root.name = str(look.get("name", look_id))
	var complete_ref := str(look.get("complete_model", ""))
	var rig_id := str(look.get("character_rig", ""))
	if complete_ref.is_empty() and not rig_id.is_empty() and has_entry("character_rigs", rig_id):
		root.free()
		root = create_character_rig_model(rig_id, voxel_scale)
		root.name = str(look.get("name", look_id))
		root.set_meta("character_look", look_id)
		return root
	var refs := [{"name": "Complete", "ref": complete_ref}] if not complete_ref.is_empty() else [
		{"name": "Body", "ref": str(look.get("body_model", ""))},
		{"name": "Face", "ref": str(look.get("face_model", ""))},
		{"name": "Hair", "ref": str(look.get("hair_model", ""))}
	]
	for definition in refs:
		var model_ref := str(definition.ref)
		if model_ref.is_empty():
			continue
		var instance := MeshInstance3D.new()
		instance.name = str(definition.name)
		var asset := get_model_asset(model_ref)
		if not asset.is_empty():
			instance.mesh = build_voxel_mesh(asset, voxel_scale)
		else:
			var resource_path := model_ref if model_ref.begins_with("res://") else "res://" + model_ref
			if ResourceLoader.exists(resource_path):
				var resource := load(resource_path)
				if resource is Mesh:
					instance.mesh = resource
		if instance.mesh == null:
			continue
		root.add_child(instance)
	return root

func get_item_use_action(item_id: String) -> Dictionary:
	var item := get_entry("items", item_id)
	if item.is_empty() or str(item.get("kind", "")) != "consumable":
		return {}
	return {
		"item_id": item_id,
		"type": str(item.get("consumable_type", "potion")),
		"use_time": maxf(0.0, float(item.get("use_time", 0.0))),
		"can_move": _value_is_yes(item.get("can_move_while_using", "no")),
		"interrupt_on_damage": _value_is_yes(item.get("interrupt_on_damage", "yes")),
		"duration": maxf(0.0, float(item.get("effect_duration", 0.0))),
		"cooldown": maxf(0.0, float(item.get("cooldown", 0.0))),
		"effect": {
			"stat": str(item.get("effect_stat", "health")),
			"operation": str(item.get("effect_operation", "restore")),
			"value": float(item.get("effect_value", 0.0))
		}
	}

func create_item_model(item_id: String, voxel_scale: float = -1.0) -> MeshInstance3D:
	var item := get_entry("items", item_id)
	var instance := MeshInstance3D.new()
	instance.name = str(item.get("name", item_id))
	var asset := get_model_asset(str(item.get("model", "")))
	if not asset.is_empty():
		var color_overrides := parse_item_color_map(item.get("color_map", {}))
		instance.mesh = build_voxel_mesh(asset, voxel_scale, color_overrides)
		instance.set_meta("base_item", str(item.get("base_item", item_id)))
		instance.set_meta("palette", str(item.get("palette", "")))
	return instance

func parse_item_color_map(value: Variant) -> Dictionary:
	var source: Variant = value
	if value is String and not str(value).strip_edges().is_empty():
		source = JSON.parse_string(str(value))
	if not source is Dictionary:
		return {}
	var result: Dictionary = {}
	for raw_color in source:
		var from_color := str(raw_color).strip_edges().to_lower()
		var to_color := str(source[raw_color]).strip_edges().to_lower()
		if from_color.is_empty() or to_color.is_empty():
			continue
		result[from_color] = to_color
	return result

func build_voxel_mesh(asset: Dictionary, voxel_scale: float = -1.0, color_overrides: Dictionary = {}) -> ArrayMesh:
	var asset_id := str(asset.get("id", asset.get("ref", "")))
	var requested_scale := voxel_scale if voxel_scale > 0.0 else maxf(0.001, float(asset.get("voxel_scale", 0.1)))
	var cache_key := "%s@%.6f|%s" % [asset_id, requested_scale, _color_map_cache_key(color_overrides)]
	if not asset_id.is_empty() and _model_mesh_cache.has(cache_key):
		return _model_mesh_cache[cache_key]
	var mesh := ArrayMesh.new()
	var effective_voxel_scale := requested_scale
	var source: Variant = asset.get("voxels", [])
	if not source is Array or source.is_empty():
		return mesh
	var precomputed_quads: Variant = asset.get("greedy_quads", [])
	var encoded_bounds: Variant = asset.get("bounds", {})
	if precomputed_quads is Array and not precomputed_quads.is_empty() and encoded_bounds is Dictionary:
		var encoded_minimum: Variant = encoded_bounds.get("min", [])
		var encoded_maximum: Variant = encoded_bounds.get("max", [])
		if encoded_minimum is Array and encoded_minimum.size() >= 3 and encoded_maximum is Array and encoded_maximum.size() >= 3:
			var minimum := Vector3i(int(encoded_minimum[0]), int(encoded_minimum[1]), int(encoded_minimum[2]))
			var maximum := Vector3i(int(encoded_maximum[0]), int(encoded_maximum[1]), int(encoded_maximum[2]))
			var colors := PackedStringArray()
			for raw_quad in precomputed_quads:
				if raw_quad is Array and raw_quad.size() >= 7 and not colors.has(str(raw_quad[6])):
					colors.append(str(raw_quad[6]))
			var origin := Vector3((minimum.x + maximum.x + 1) * 0.5, minimum.y, (minimum.z + maximum.z + 1) * 0.5)
			_build_precomputed_voxel_mesh(mesh, precomputed_quads, colors, origin, effective_voxel_scale, color_overrides)
			if not asset_id.is_empty():
				_model_mesh_cache[cache_key] = mesh
			return mesh
	var voxels: Array[Dictionary] = []
	var occupied: Dictionary = {}
	var colors := PackedStringArray()
	var minimum := Vector3i(2147483647, 2147483647, 2147483647)
	var maximum := Vector3i(-2147483648, -2147483648, -2147483648)
	for raw_voxel in source:
		if not raw_voxel is Dictionary:
			continue
		var raw_position: Variant = raw_voxel.get("position", [])
		if not raw_position is Array or raw_position.size() < 3:
			continue
		var position := Vector3i(int(raw_position[0]), int(raw_position[1]), int(raw_position[2]))
		var color := str(raw_voxel.get("color", "#ffffff"))
		voxels.append({"position": position, "color": color})
		occupied[_voxel_key(position)] = true
		if not colors.has(color):
			colors.append(color)
		minimum = Vector3i(mini(minimum.x, position.x), mini(minimum.y, position.y), mini(minimum.z, position.z))
		maximum = Vector3i(maxi(maximum.x, position.x), maxi(maximum.y, position.y), maxi(maximum.z, position.z))
	if voxels.is_empty():
		return mesh
	var origin := Vector3((minimum.x + maximum.x + 1) * 0.5, minimum.y, (minimum.z + maximum.z + 1) * 0.5)
	for color in colors:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var added_vertices := 0
		var material := StandardMaterial3D.new()
		material.albedo_color = _vivid_color(_mapped_voxel_color(str(color), color_overrides))
		material.vertex_color_use_as_albedo = true
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		surface.set_material(material)
		added_vertices = _add_greedy_color(surface, voxels, occupied, str(color), origin, effective_voxel_scale)
		if added_vertices > 0:
			surface.commit(mesh)
	if not asset_id.is_empty():
		_model_mesh_cache[cache_key] = mesh
	return mesh

func _mapped_voxel_color(color: String, color_overrides: Dictionary) -> String:
	var normalized := color.strip_edges().to_lower()
	return str(color_overrides.get(normalized, color))

func _color_map_cache_key(color_overrides: Dictionary) -> String:
	if color_overrides.is_empty():
		return "base"
	var pairs := PackedStringArray()
	for source_color in color_overrides:
		pairs.append("%s>%s" % [str(source_color).to_lower(), str(color_overrides[source_color]).to_lower()])
	pairs.sort()
	return ";".join(pairs)

func _build_precomputed_voxel_mesh(mesh: ArrayMesh, quads: Array, colors: PackedStringArray, origin: Vector3, scale: float, color_overrides: Dictionary = {}) -> void:
	for color in colors:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var material := StandardMaterial3D.new()
		material.albedo_color = _vivid_color(_mapped_voxel_color(str(color), color_overrides))
		material.vertex_color_use_as_albedo = true
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		surface.set_material(material)
		var added_vertices := 0
		for raw_quad in quads:
			if not raw_quad is Array or raw_quad.size() < 7 or str(raw_quad[6]) != color:
				continue
			added_vertices += _emit_greedy_quad(
				surface,
				int(raw_quad[0]),
				int(raw_quad[1]),
				Vector2i(int(raw_quad[2]), int(raw_quad[3])),
				int(raw_quad[4]),
				int(raw_quad[5]),
				origin,
				scale
			)
		if added_vertices > 0:
			surface.commit(mesh)

func _add_greedy_color(surface: SurfaceTool, voxels: Array[Dictionary], occupied: Dictionary, color: String, origin: Vector3, scale: float) -> int:
	var offsets := [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i.BACK, Vector3i.FORWARD]
	var added_vertices := 0
	for face_index in range(6):
		var planes: Dictionary = {}
		for voxel in voxels:
			if str(voxel.color) != color:
				continue
			var position: Vector3i = voxel.position
			if occupied.has(_voxel_key(position + offsets[face_index])):
				continue
			var plane := 0
			var cell := Vector2i.ZERO
			match face_index:
				0: plane = position.x + 1; cell = Vector2i(position.z, position.y)
				1: plane = position.x; cell = Vector2i(position.z, position.y)
				2: plane = position.y + 1; cell = Vector2i(position.x, position.z)
				3: plane = position.y; cell = Vector2i(position.x, position.z)
				4: plane = position.z + 1; cell = Vector2i(position.x, position.y)
				_: plane = position.z; cell = Vector2i(position.x, position.y)
			if not planes.has(plane):
				planes[plane] = {}
			planes[plane][cell] = true
		var plane_keys: Array = planes.keys()
		plane_keys.sort()
		for plane_key in plane_keys:
			var cells: Dictionary = planes[plane_key]
			var ordered_cells: Array = cells.keys()
			ordered_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
				return a.y < b.y or (a.y == b.y and a.x < b.x)
			)
			for start_variant in ordered_cells:
				var start: Vector2i = start_variant
				if not cells.has(start):
					continue
				var width := 1
				while cells.has(Vector2i(start.x + width, start.y)):
					width += 1
				var height := 1
				while true:
					var complete_row := true
					for offset_u in range(width):
						if not cells.has(Vector2i(start.x + offset_u, start.y + height)):
							complete_row = false
							break
					if not complete_row:
						break
					height += 1
				for offset_u in range(width):
					for offset_v in range(height):
						cells.erase(Vector2i(start.x + offset_u, start.y + offset_v))
				added_vertices += _emit_greedy_quad(surface, face_index, int(plane_key), start, width, height, origin, scale)
	return added_vertices

func _emit_greedy_quad(surface: SurfaceTool, face_index: int, plane: int, start: Vector2i, width: int, height: int, origin: Vector3, scale: float) -> int:
	var u := float(start.x)
	var v := float(start.y)
	var w := float(width)
	var h := float(height)
	var normal := Vector3.ZERO
	var corners: Array[Vector3] = []
	match face_index:
		0:
			normal = Vector3.RIGHT
			corners = [Vector3(plane, v, u), Vector3(plane, v, u + w), Vector3(plane, v + h, u + w), Vector3(plane, v + h, u)]
		1:
			normal = Vector3.LEFT
			corners = [Vector3(plane, v, u + w), Vector3(plane, v, u), Vector3(plane, v + h, u), Vector3(plane, v + h, u + w)]
		2:
			normal = Vector3.UP
			corners = [Vector3(u, plane, v), Vector3(u + w, plane, v), Vector3(u + w, plane, v + h), Vector3(u, plane, v + h)]
		3:
			normal = Vector3.DOWN
			corners = [Vector3(u, plane, v + h), Vector3(u + w, plane, v + h), Vector3(u + w, plane, v), Vector3(u, plane, v)]
		4:
			normal = Vector3.BACK
			corners = [Vector3(u + w, v, plane), Vector3(u, v, plane), Vector3(u, v + h, plane), Vector3(u + w, v + h, plane)]
		_:
			normal = Vector3.FORWARD
			corners = [Vector3(u, v, plane), Vector3(u + w, v, plane), Vector3(u + w, v + h, plane), Vector3(u, v + h, plane)]
	var face_shade := _face_shade(face_index)
	for vertex_index in [0, 1, 2, 0, 2, 3]:
		surface.set_color(face_shade)
		surface.set_normal(normal)
		surface.add_vertex((corners[vertex_index] - origin) * scale)
	return 6

func _face_shade(face_index: int) -> Color:
	match face_index:
		2: return Color(1.0, 1.0, 1.0)
		3: return Color(0.55, 0.55, 0.55)
		0, 1: return Color(0.86, 0.86, 0.86)
	return Color(0.78, 0.78, 0.78)

func _vivid_color(raw: String) -> Color:
	var parsed := Color.html(raw) if Color.html_is_valid(raw) else Color.WHITE
	parsed.s = minf(1.0, parsed.s * 1.18)
	parsed.v = minf(1.0, parsed.v * 1.05)
	return parsed

func _voxel_key(position: Vector3i) -> String:
	return "%d,%d,%d" % [position.x, position.y, position.z]

func _value_is_yes(value: Variant) -> bool:
	if value is bool:
		return value
	return str(value).to_lower() in ["yes", "true", "1"]

func _append_passive_trait(target: Array[String], ability_id: String) -> void:
	if ability_id.is_empty():
		return
	var ability := get_entry("abilities", ability_id)
	var trait_id := str(ability.get("granted_trait", ""))
	if not trait_id.is_empty():
		target.append(trait_id)

func roll_loot(table_id: String, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var table := get_entry("loot_tables", table_id)
	if table.is_empty():
		return []
	var random := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		random.randomize()
	var entries: Array[Dictionary]
	if _loot_entries_cache.has(table_id):
		entries = _loot_entries_cache[table_id]
	else:
		entries = _parse_loot_entries(str(table.get("entries", "")))
		_loot_entries_cache[table_id] = entries
	var result: Array[Dictionary] = []
	for _roll in range(maxi(0, int(table.get("rolls", 1)))):
		var total_weight := 0.0
		for entry in entries:
			total_weight += float(entry.weight)
		if total_weight <= 0.0:
			continue
		var cursor := random.randf_range(0.0, total_weight)
		for entry in entries:
			cursor -= float(entry.weight)
			if cursor <= 0.0:
				result.append({"item_id": entry.item_id, "count": random.randi_range(entry.min, entry.max)})
				break
	return result

func advance_skill(definition_type: String, skill_id: String, points: int, stored_xp: float, successful_uses: int = 1) -> Dictionary:
	var definition := get_entry(definition_type, skill_id)
	if definition.is_empty():
		return {"points": points, "xp": stored_xp, "gained": 0}
	var maximum := maxi(1, int(definition.get("max_skill", 300)))
	var gain_per_use := float(definition.get("xp_per_use", definition.get("skill_xp_base", 1.0)))
	var xp_per_level := maxf(1.0, float(definition.get("xp_per_level", 10.0)))
	var new_points := clampi(points, 0, maximum)
	var xp := maxf(0.0, stored_xp) + maxi(0, successful_uses) * gain_per_use
	var gained := 0
	while new_points < maximum:
		var required := xp_per_level * (1.0 + new_points * 0.02)
		if xp < required:
			break
		xp -= required
		new_points += 1
		gained += 1
	return {"points": new_points, "xp": xp, "gained": gained}

func weapon_skill_bonuses(skill_id: String, points: int) -> Dictionary:
	var definition := get_entry("weapon_skills", skill_id)
	return {
		"damage_percent": points * float(definition.get("damage_per_point", 0.0)),
		"accuracy_percent": points * float(definition.get("accuracy_per_point", 0.0))
	}

func recipe_ingredients(recipe_id: String) -> Array[Dictionary]:
	var recipe := get_entry("recipes", recipe_id)
	var result: Array[Dictionary] = []
	for line in str(recipe.get("ingredients", "")).split("\n", false):
		var parts := line.split(",", false)
		if parts.is_empty() or parts[0].strip_edges().is_empty():
			continue
		result.append({"item_id": parts[0].strip_edges(), "count": maxi(1, int(parts[1].strip_edges()) if parts.size() > 1 else 1)})
	return result

func can_craft(recipe_id: String, inventory: Dictionary, profession_skills: Dictionary) -> bool:
	var recipe := get_entry("recipes", recipe_id)
	if recipe.is_empty() or str(recipe.get("result_item", "")).is_empty():
		return false
	var profession_id := str(recipe.get("profession", ""))
	if not profession_id.is_empty() and int(profession_skills.get(profession_id, 0)) < int(recipe.get("required_skill", 1)):
		return false
	for ingredient in recipe_ingredients(recipe_id):
		if int(inventory.get(ingredient.item_id, 0)) < int(ingredient.count):
			return false
	return true

func craft_recipe(recipe_id: String, inventory: Dictionary, profession_skills: Dictionary) -> Dictionary:
	if not can_craft(recipe_id, inventory, profession_skills):
		return {"success": false, "inventory": inventory}
	var updated := inventory.duplicate(true)
	for ingredient in recipe_ingredients(recipe_id):
		updated[ingredient.item_id] = int(updated.get(ingredient.item_id, 0)) - int(ingredient.count)
	var recipe := get_entry("recipes", recipe_id)
	var result_id := str(recipe.get("result_item", ""))
	updated[result_id] = int(updated.get(result_id, 0)) + maxi(1, int(recipe.get("result_count", 1)))
	return {"success": true, "inventory": updated, "item_id": result_id, "count": maxi(1, int(recipe.get("result_count", 1)))}

func roll_item_variant(item_id: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var base_item := get_entry("items", item_id)
	if base_item.is_empty():
		return {}
	var result := base_item.duplicate(true)
	result["base_item_id"] = item_id
	result["rolled_affixes"] = []
	if str(base_item.get("random_mode", "fixed")) != "affixes":
		return result
	var pool := get_entry("affix_pools", str(base_item.get("affix_pool", "")))
	if pool.is_empty():
		return result
	var random := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		random.randomize()
	var available: Array[Dictionary] = []
	var item_tags := csv_ids(base_item.get("tags", ""))
	for affix_id in csv_ids(pool.get("affixes", "")):
		var affix := get_entry("affixes", affix_id)
		if affix.is_empty() or int(affix.get("min_level", 1)) > int(base_item.get("item_level", 1)):
			continue
		var allowed := csv_ids(affix.get("allowed_item_tags", ""))
		if not allowed.is_empty() and not allowed.any(func(tag): return item_tags.has(tag)):
			continue
		available.append(affix)
	var minimum := maxi(0, int(pool.get("min_rolls", 1)))
	var maximum := maxi(minimum, int(pool.get("max_rolls", minimum)))
	var rolls := mini(available.size(), random.randi_range(minimum, maximum))
	var prefixes := PackedStringArray()
	var suffixes := PackedStringArray()
	for _roll in range(rolls):
		var total_weight := 0.0
		for affix in available:
			total_weight += maxf(0.0, float(affix.get("weight", 1.0)))
		var cursor := random.randf_range(0.0, total_weight)
		var selected_index := 0
		for index in range(available.size()):
			cursor -= maxf(0.0, float(available[index].get("weight", 1.0)))
			if cursor <= 0.0:
				selected_index = index
				break
		var selected := available.pop_at(selected_index)
		var value := random.randf_range(float(selected.get("min_value", 0.0)), float(selected.get("max_value", 0.0)))
		var stat := str(selected.get("stat", ""))
		if str(selected.get("operation", "add")) == "multiply":
			result[stat] = float(result.get(stat, 0.0)) * (1.0 + value)
		else:
			result[stat] = float(result.get(stat, 0.0)) + value
		result.rolled_affixes.append({"id": selected.id, "value": value})
		if str(selected.get("position", "prefix")) == "suffix":
			suffixes.append(str(selected.get("name", selected.id)))
		else:
			prefixes.append(str(selected.get("name", selected.id)))
	var name_parts := PackedStringArray()
	name_parts.append_array(prefixes)
	name_parts.append(str(base_item.get("name", item_id)))
	name_parts.append_array(suffixes)
	result["name"] = " ".join(name_parts)
	return result

func _parse_loot_entries(text: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for line in text.split("\n", false):
		var parts := line.split(",", false)
		if parts.size() < 2:
			continue
		var minimum := int(parts[2].strip_edges()) if parts.size() > 2 else 1
		var maximum := int(parts[3].strip_edges()) if parts.size() > 3 else minimum
		result.append({
			"item_id": parts[0].strip_edges(),
			"weight": maxf(0.0, float(parts[1].strip_edges())),
			"min": mini(minimum, maximum),
			"max": maxi(minimum, maximum)
		})
	return result

func _fail(message: String) -> bool:
	last_error = message
	push_error("CubeForge: %s" % message)
	return false
