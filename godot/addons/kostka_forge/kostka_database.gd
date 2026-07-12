extends Node

## Runtime database for data exported by Kostka Forge.
const DEFAULT_DATA_PATH := "res://data/kostka_forge_game_data.json"

var project: Dictionary = {}
var indexes: Dictionary = {}
var last_error: String = ""

func _ready() -> void:
	if FileAccess.file_exists(DEFAULT_DATA_PATH):
		load_database(DEFAULT_DATA_PATH)
	else:
		push_warning("Kostka Forge: brak pliku %s" % DEFAULT_DATA_PATH)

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
	print("Kostka Forge: wczytano %d typów danych." % indexes.size())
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
			push_warning("Kostka Forge: brak traitu %s" % trait_id)
			continue
		var stat: String = str(trait.get("stat", ""))
		var value: float = float(trait.get("value", 0.0))
		match str(trait.get("operation", "add")):
			"multiply": stats[stat] = float(stats.get(stat, 0.0)) * value
			"override": stats[stat] = value
			_: stats[stat] = float(stats.get(stat, 0.0)) + value
	return stats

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
	push_error("Kostka Forge: %s" % message)
	return false

