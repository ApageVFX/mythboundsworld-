extends Node

## Runtime database for data exported by CubeForge.
const DEFAULT_DATA_PATH := "res://data/cubeforge_game_data.json"
const LEGACY_DATA_PATH := "res://data/kostka_forge_game_data.json"

var project: Dictionary = {}
var indexes: Dictionary = {}
var last_error: String = ""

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
		var trait := get_entry("traits", trait_id)
		if trait.is_empty():
			push_warning("CubeForge: brak traitu %s" % trait_id)
			continue
		var stat: String = str(trait.get("stat", ""))
		var value: float = float(trait.get("value", 0.0))
		match str(trait.get("operation", "add")):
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
	if specialization_active and not str(specialization.get("signature_ability", "")).is_empty():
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
	var entries := _parse_loot_entries(str(table.get("entries", "")))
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
