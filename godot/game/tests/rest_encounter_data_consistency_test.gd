extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node_or_null("KostkaDB")
	_check(database != null and not database.project.is_empty(), "database is available")
	if database == null:
		_finish()
		return
	var data: Dictionary = database.project.get("data", {})
	var rows: Array = data.get("rest_encounters", [])
	_check(rows.size() == 2, "authoring data exposes two future rest outcomes")
	var animal := _row_by_id(rows, "meadow_animal_wakeup")
	var patrol := _row_by_id(rows, "wandering_class_patrol")
	_check(not animal.is_empty() and str(animal.get("outcome_type", "")) == "biome_animal", "meadow outcome is biome-animal driven")
	_check(not patrol.is_empty() and str(patrol.get("outcome_type", "")) == "class_patrol", "wandering outcome is class-patrol driven")
	for row in [animal, patrol]:
		_check(str(row.get("name_key", "")).begins_with("rest_encounter.") and str(row.get("description_key", "")).begins_with("rest_encounter."), "%s provides English runtime keys" % str(row.get("id", "")))
		_check(float(row.get("chance_weight", 0.0)) > 0.0, "%s has a positive selection weight" % str(row.get("id", "")))
		_check(float(row.get("spawn_radius", 0.0)) > 0.0, "%s has a positive spawn radius" % str(row.get("id", "")))
		_check(int(row.get("level_offset_min", 0)) <= int(row.get("level_offset_max", 0)), "%s has an ordered level-offset range" % str(row.get("id", "")))
		for biome_id in _csv_values(str(row.get("biomes", ""))):
			_check(database.has_entry("biomes", biome_id), "%s biome %s exists" % [str(row.get("id", "")), biome_id])
	var animal_pool := _weighted_rows(str(animal.get("creature_pool", "")))
	_check(animal_pool.size() == 1 and str(animal.get("class_pool", "")).is_empty(), "animal outcome uses only creature_pool")
	for member in animal_pool:
		var creature_id := str(member.id)
		_check(float(member.weight) > 0.0 and database.has_entry("creatures", creature_id), "animal pool member %s exists with a positive weight" % creature_id)
		var creature: Dictionary = database.get_entry("creatures", creature_id)
		_check(_overlaps(_csv_values(str(animal.get("biomes", ""))), _csv_values(str(creature.get("biomes", "")))), "animal pool member %s shares an encounter biome" % creature_id)
	var class_pool := _weighted_rows(str(patrol.get("class_pool", "")))
	_check(int(patrol.get("party_size", 0)) == 3, "class patrol always contains exactly three members")
	_check(class_pool.size() == 3 and str(patrol.get("creature_pool", "")).is_empty(), "class patrol uses only its three-class pool")
	var total_weight := 0.0
	for member in class_pool:
		var class_id := str(member.id)
		total_weight += float(member.weight)
		_check(float(member.weight) > 0.0 and database.has_entry("classes", class_id), "patrol class %s exists with a positive weight" % class_id)
	_check(is_equal_approx(total_weight, 100.0), "starter patrol class weights sum to 100")
	_check(str(patrol.get("tactic_profile", "")) == "coordinated_patrol", "class patrol selects the shared tactical controller")
	var loadouts := _patrol_loadouts(str(patrol.get("patrol_loadouts", "")))
	_check(loadouts.keys() == ["warrior", "hunter", "mage"], "loadouts preserve the deterministic Warrior, Hunter, Mage order")
	_check(str(loadouts.warrior.role) == "vanguard" and str(loadouts.hunter.role) == "skirmisher" and str(loadouts.mage.role) == "artillery", "each class owns a distinct combat role")
	_check((loadouts.warrior.abilities as PackedStringArray).has("shield_wall") and (loadouts.hunter.abilities as PackedStringArray).has("pinning_shot") and (loadouts.mage.abilities as PackedStringArray).has("arc_burst"), "every patrol class has a readable signature ability")
	_check(float(patrol.get("focus_range", 0.0)) == 18.0, "patrol shares an eighteen-metre focus range")
	_check(is_equal_approx(float(patrol.get("retreat_health_ratio", 0.0)), 0.28) and int(patrol.get("retreat_member_count", -1)) == 1, "retreat thresholds are explicitly authored")
	_check(float(patrol.get("retreat_timeout_seconds", 0.0)) == 8.0, "retreat has a bounded eight-second resolution")
	_finish()


func _row_by_id(rows: Array, id: String) -> Dictionary:
	for value in rows:
		var row: Dictionary = value
		if str(row.get("id", "")) == id:
			return row
	return {}


func _csv_values(value: String) -> PackedStringArray:
	var result := PackedStringArray()
	for part in value.split(",", false):
		var id := part.strip_edges()
		if not id.is_empty():
			result.append(id)
	return result


func _weighted_rows(value: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for line in value.split("\n", false):
		var parts := line.split(",", false)
		if parts.size() < 2:
			continue
		var id := parts[0].strip_edges()
		if not id.is_empty():
			result.append({"id": id, "weight": float(parts[1].strip_edges())})
	return result


func _patrol_loadouts(value: String) -> Dictionary:
	var result := {}
	for line in value.split("\n", false):
		var parts := line.split(",", false, 2)
		if parts.size() < 3:
			continue
		var class_id := parts[0].strip_edges()
		var abilities := PackedStringArray()
		for token in parts[2].split("|", false):
			abilities.append(token.strip_edges())
		result[class_id] = {"role": parts[1].strip_edges(), "abilities": abilities}
	return result


func _overlaps(left: PackedStringArray, right: PackedStringArray) -> bool:
	for value in left:
		if value in right:
			return true
	return false


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_REST_ENCOUNTER_DATA_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_REST_ENCOUNTER_DATA_FAILED: ", failures)
		quit(1)
