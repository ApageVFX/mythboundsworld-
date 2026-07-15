extends SceneTree

var failures := PackedStringArray()
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node_or_null("KostkaDB")
	_check(database != null, "runtime database is available")
	if database == null:
		quit(1)
		return
	var regions: Array = database.get_all("danger_regions")
	var resources: Array = database.get_all("world_resources")
	_check(regions.size() == 4, "four danger rings are authored")
	_check(resources.size() == 6, "four herbs, one spring and one village well are authored")
	var previous_max := -1.0
	for region in regions:
		_check(float(region.distance_min) >= previous_max, "%s starts after the previous ring" % region.id)
		_check(int(region.level_max) >= int(region.level_min), "%s has ordered levels" % region.id)
		previous_max = float(region.distance_max)
	for resource in resources:
		_check(str(resource.display_name) != "", "%s has an English display name" % resource.id)
		_check(float(resource.spawn_chance) >= 0.0 and float(resource.spawn_chance) <= 1.0, "%s has a valid spawn chance" % resource.id)
		for region_id in _csv(str(resource.get("danger_regions", ""))):
			_check(database.has_entry("danger_regions", region_id), "%s references region %s" % [resource.id, region_id])
		var profession_id := str(resource.get("required_profession", ""))
		if not profession_id.is_empty():
			_check(database.has_entry("professions", profession_id), "%s profession exists" % resource.id)
		for yield_line in str(resource.yields).split("\n", false):
			var item_id := yield_line.split(",", false)[0].strip_edges()
			_check(database.has_entry("items", item_id), "%s yield %s exists" % [resource.id, item_id])
	var well: Dictionary = database.get_entry("world_resources", "first_hearth_well")
	_check(str(well.required_items).begins_with("pusta_fiolka") and bool(well.consume_required_items), "well consumes one empty flask")
	_check("fiolka_wody" in str(well.yields), "well fills the flask with water")
	_finish()


func _csv(value: String) -> PackedStringArray:
	var result := PackedStringArray()
	for part in value.split(",", false):
		if not part.strip_edges().is_empty(): result.append(part.strip_edges())
	return result


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition: failures.append(label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_WORLD_RESOURCE_DATA_OK checks=%d" % checks)
		quit(0)
	else:
		for failure in failures: push_error(failure)
		quit(1)
