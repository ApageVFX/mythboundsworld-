extends Node

const Text = preload("res://scripts/localization/game_text.gd")
const DungeonRuns = preload("res://scripts/world/dungeon_run_state.gd")

signal state_changed
signal message_requested(text: String)
signal item_added(item_id: String, count: int)
signal location_discovered(location_id: String)
signal player_class_changed(player_class: String, specialization_id: String)
signal boss_defeated(boss_id: String)
signal equipment_changed(slot_id: String, item_id: String)

const SAVE_PATH := "user://cubeforge_save.json"
const SAVE_VERSION := 10
const DEFENSE_MAX_POINTS := 300
const DEFENSE_XP_BASE := 8.0
const DEFENSE_XP_PER_POINT := 0.35
const DEFENSE_REDUCTION_PER_POINT := 0.04
const DEFAULT_PLAYER_CLASS := "warrior"
const EQUIPMENT_SLOTS := ["weapon", "off_hand", "head", "chest", "hands", "legs", "feet", "amulet", "ring_1", "ring_2"]
const DEFAULT_EQUIPPED := {
	"weapon": "drewniany_miecz",
	"off_hand": "",
	"head": "",
	"chest": "",
	"hands": "",
	"legs": "",
	"feet": "",
	"amulet": "",
	"ring_1": "",
	"ring_2": "",
}
const CLASS_SPECIALIZATIONS := {
	"warrior": ["warrior_guardian", "warrior_blademaster"],
	"shaman": ["shaman_spirit_caller", "shaman_storm_weaver"],
	"vulpin": ["vulpin_trickster", "vulpin_longshot"],
}
const DEFAULT_SPECIALIZATIONS := {
	"warrior": "warrior_blademaster",
	"shaman": "shaman_spirit_caller",
	"vulpin": "vulpin_trickster",
}

var save_path := SAVE_PATH

var level := 1
var xp := 0
var gold := 6
var inventory: Dictionary = {"drewniany_miecz": 1, "kostur_poczatkujacego": 1, "mikstura_leczenia": 2}
var equipped: Dictionary = DEFAULT_EQUIPPED.duplicate(true)
var weapon_skills: Dictionary = {"miecze": {"points": 1, "xp": 0.0}, "kostury": {"points": 1, "xp": 0.0}, "luki": {"points": 1, "xp": 0.0}}
var defense_skill: Dictionary = {"points": 1, "xp": 0.0}
var profession_skills: Dictionary = {
	"mining": 1,
	"herbalism": 1,
	"fishing": 1,
	"first_aid": 1,
	"alchemy": 1,
	"blacksmithing": 1,
}
var profession_state: Dictionary = {}
var player_class := DEFAULT_PLAYER_CLASS
var specialization := "warrior_blademaster"
var quest_state: Dictionary = {}
var world_state: Dictionary = {
	"seed": 70421,
	"discovered_locations": {},
	"defeated_bosses": {},
	"poi_instances": {},
	"chunk_diffs": {},
	"world_time": {"version": 1, "day": 1, "minute_of_day": 480.0},
	"placed_camps": {},
	"rest_encounters": {},
	"regional_resources": {},
	"dungeon_runs": {},
}
var player_position := Vector3.ZERO
var _database: Node

func initialize(database: Node) -> void:
	_database = database
	state_changed.emit()

func set_player_class(new_player_class: String, new_specialization: String = "") -> bool:
	var normalized := new_player_class.strip_edges().to_lower()
	if not CLASS_SPECIALIZATIONS.has(normalized):
		return false
	var next_specialization := str(DEFAULT_SPECIALIZATIONS[normalized])
	if not new_specialization.is_empty():
		var valid_specializations: Array = CLASS_SPECIALIZATIONS[normalized]
		if new_specialization not in valid_specializations:
			return false
		next_specialization = new_specialization
	var changed := player_class != normalized or specialization != next_specialization
	player_class = normalized
	specialization = next_specialization
	if changed:
		var equipment_was_sanitized := _sanitize_equipment_for_current_class()
		player_class_changed.emit(player_class, specialization)
		if equipment_was_sanitized:
			equipment_changed.emit("", "")
		state_changed.emit()
		autosave()
	return true

func xp_required() -> int:
	return roundi(100.0 * pow(1.16, level - 1))

func gain_xp(amount: int) -> void:
	xp += maxi(0, amount)
	while xp >= xp_required():
		xp -= xp_required()
		level += 1
		message_requested.emit("Level %d! Health and damage increased." % level)
	state_changed.emit()

func add_item(item_id: String, count: int = 1) -> void:
	if item_id.is_empty() or count <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	item_added.emit(item_id, count)
	message_requested.emit("Obtained: %s x%d" % [_item_name(item_id), count])
	state_changed.emit()
	autosave()

func discover_location(location_id: String) -> bool:
	if location_id.is_empty():
		return false
	var discovered: Dictionary = world_state.get("discovered_locations", {})
	if bool(discovered.get(location_id, false)):
		return false
	discovered[location_id] = true
	world_state["discovered_locations"] = discovered
	location_discovered.emit(location_id)
	state_changed.emit()
	autosave()
	return true

func has_discovered_location(location_id: String) -> bool:
	var discovered: Dictionary = world_state.get("discovered_locations", {})
	return bool(discovered.get(location_id, false))

func complete_unique_encounter(boss_id: String, xp_reward: int = 0, drops: Array[Dictionary] = [], gold_reward: int = 0) -> bool:
	if boss_id.is_empty():
		return false
	var defeated: Dictionary = world_state.get("defeated_bosses", {})
	if bool(defeated.get(boss_id, false)):
		return false
	defeated[boss_id] = true
	world_state["defeated_bosses"] = defeated
	if xp_reward > 0:
		gain_xp(xp_reward)
	gold += maxi(0, gold_reward)
	for drop in drops:
		var item_id := str(drop.get("item_id", ""))
		var count := maxi(0, int(drop.get("count", 0)))
		if item_id.is_empty() or count <= 0:
			continue
		inventory[item_id] = int(inventory.get(item_id, 0)) + count
		item_added.emit(item_id, count)
		message_requested.emit("Obtained: %s x%d" % [_item_name(item_id), count])
	boss_defeated.emit(boss_id)
	state_changed.emit()
	autosave()
	return true

func mark_boss_defeated(boss_id: String) -> bool:
	return complete_unique_encounter(boss_id)

func is_boss_defeated(boss_id: String) -> bool:
	var defeated: Dictionary = world_state.get("defeated_bosses", {})
	return bool(defeated.get(boss_id, false))


func ensure_dungeon_run(dungeon_id: String, region_context: Dictionary,
		dungeon_index: int = 0) -> Dictionary:
	return DungeonRuns.ensure_run(world_state, dungeon_id, region_context, dungeon_index)


func enter_dungeon_run(dungeon_id: String, region_context: Dictionary = {},
		dungeon_index: int = 0) -> Dictionary:
	var day := int((world_state.get("world_time", {}) as Dictionary).get("day", 1))
	var run := DungeonRuns.enter_run(world_state, dungeon_id, day, region_context, dungeon_index)
	if not run.is_empty():
		state_changed.emit()
	return run


func leave_dungeon_run(dungeon_id: String) -> bool:
	var day := int((world_state.get("world_time", {}) as Dictionary).get("day", 1))
	if not DungeonRuns.leave_run(world_state, dungeon_id, day):
		return false
	state_changed.emit()
	autosave()
	return true


func mark_dungeon_spawn_killed(dungeon_id: String, spawn_id: String) -> bool:
	if not DungeonRuns.mark_spawn_killed(world_state, dungeon_id, spawn_id):
		return false
	state_changed.emit()
	return true


func complete_dungeon_run(dungeon_id: String) -> bool:
	if not DungeonRuns.mark_cleared(world_state, dungeon_id):
		return false
	state_changed.emit()
	autosave()
	return true


func consume_item(item_id: String) -> bool:
	if int(inventory.get(item_id, 0)) <= 0:
		return false
	inventory[item_id] = int(inventory[item_id]) - 1
	if int(inventory[item_id]) <= 0:
		inventory.erase(item_id)
	state_changed.emit()
	return true


func has_items(costs: Dictionary) -> bool:
	for raw_item_id in costs:
		var item_id := str(raw_item_id)
		var required := maxi(0, int(costs.get(raw_item_id, 0)))
		if item_id.is_empty() or int(inventory.get(item_id, 0)) < required:
			return false
	return true


func consume_items(costs: Dictionary, autosave_after: bool = true) -> bool:
	if costs.is_empty() or not has_items(costs):
		return false
	for raw_item_id in costs:
		var item_id := str(raw_item_id)
		var remaining := int(inventory.get(item_id, 0)) - maxi(0, int(costs.get(raw_item_id, 0)))
		if remaining > 0:
			inventory[item_id] = remaining
		else:
			inventory.erase(item_id)
	state_changed.emit()
	if autosave_after:
		autosave()
	return true

func get_item_equipment_slot(item_id: String) -> String:
	if _database == null or item_id.is_empty():
		return ""
	var item: Dictionary = _database.get_entry("items", item_id)
	if item.is_empty() or str(item.get("kind", "")) not in ["weapon", "armor"]:
		return ""
	match str(item.get("slot", "none")):
		"main_hand", "two_hand":
			return "weapon"
		"off_hand":
			return "off_hand"
		"ring":
			return "ring_1" if str(equipped.get("ring_1", "")).is_empty() else "ring_2"
		var slot_id:
			return slot_id if slot_id in EQUIPMENT_SLOTS else ""

func _item_fits_slot(item: Dictionary, slot_id: String) -> bool:
	match str(item.get("slot", "none")):
		"main_hand", "two_hand":
			return slot_id == "weapon"
		"off_hand":
			return slot_id == "off_hand"
		"ring":
			return slot_id in ["ring_1", "ring_2"]
		var item_slot:
			return item_slot == slot_id and slot_id in EQUIPMENT_SLOTS

func can_equip_item(item_id: String) -> bool:
	var slot_id := get_item_equipment_slot(item_id)
	return can_equip_item_in_slot(item_id, slot_id)

func can_equip_item_in_slot(item_id: String, slot_id: String) -> bool:
	if int(inventory.get(item_id, 0)) <= 0 or slot_id not in EQUIPMENT_SLOTS:
		return false
	var item: Dictionary = _database.get_entry("items", item_id) if _database != null else {}
	if item.is_empty() or not _item_fits_slot(item, slot_id):
		return false
	if _database.has_method("can_equip_item") and not bool(_database.can_equip_item(player_class, item)):
		return false
	var equipped_copies := 0
	for equipped_slot in EQUIPMENT_SLOTS:
		if equipped_slot != slot_id and str(equipped.get(equipped_slot, "")) == item_id:
			equipped_copies += 1
	return equipped_copies < int(inventory.get(item_id, 0))

func equip_item(item_id: String, announce: bool = true, persist: bool = true) -> bool:
	var slot_id := get_item_equipment_slot(item_id)
	return equip_item_to_slot(item_id, slot_id, announce, persist)

func equip_item_to_slot(item_id: String, slot_id: String, announce: bool = true, persist: bool = true) -> bool:
	if not can_equip_item_in_slot(item_id, slot_id):
		if announce:
			message_requested.emit("Cannot equip: %s" % _item_name(item_id))
		return false
	if str(equipped.get(slot_id, "")) == item_id:
		return true
	equipped[slot_id] = item_id
	equipment_changed.emit(slot_id, item_id)
	if announce:
		message_requested.emit("Equipped: %s" % _item_name(item_id))
	state_changed.emit()
	if persist:
		autosave()
	return true

func equip_if_slot_empty(item_id: String, persist: bool = true) -> bool:
	var slot_id := get_item_equipment_slot(item_id)
	if slot_id.is_empty() or not str(equipped.get(slot_id, "")).is_empty():
		return false
	return equip_item(item_id, true, persist)

func unequip_slot(slot_id: String, announce: bool = true, persist: bool = true) -> String:
	if slot_id not in EQUIPMENT_SLOTS:
		return ""
	var item_id := str(equipped.get(slot_id, ""))
	if item_id.is_empty():
		return ""
	equipped[slot_id] = ""
	equipment_changed.emit(slot_id, "")
	if announce:
		message_requested.emit("Unequipped: %s" % _item_name(item_id))
	state_changed.emit()
	if persist:
		autosave()
	return item_id

func cycle_equipment_slot(slot_id: String) -> String:
	if slot_id not in EQUIPMENT_SLOTS:
		return ""
	var candidates := PackedStringArray()
	for raw_item_id in inventory.keys():
		var item_id := str(raw_item_id)
		var item: Dictionary = _database.get_entry("items", item_id) if _database != null else {}
		if int(inventory.get(item_id, 0)) > 0 and _item_fits_slot(item, slot_id) and can_equip_item_in_slot(item_id, slot_id):
			candidates.append(item_id)
	candidates.sort()
	if candidates.is_empty():
		message_requested.emit("No item available for slot: %s" % slot_id)
		return ""
	var current := str(equipped.get(slot_id, ""))
	var next_index := 0
	var current_index := candidates.find(current)
	if current_index >= 0:
		next_index = (current_index + 1) % candidates.size()
	var selected := str(candidates[next_index])
	return selected if equip_item_to_slot(selected, slot_id) else ""

func get_equipped_items() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _database == null:
		return result
	var used_counts: Dictionary = {}
	for slot_id in EQUIPMENT_SLOTS:
		var item_id := str(equipped.get(slot_id, ""))
		var next_count := int(used_counts.get(item_id, 0)) + 1
		if item_id.is_empty() or next_count > int(inventory.get(item_id, 0)):
			continue
		var item: Dictionary = _database.get_entry("items", item_id)
		if not item.is_empty() and _item_fits_slot(item, slot_id) and bool(_database.can_equip_item(player_class, item)):
			result.append(item)
			used_counts[item_id] = next_count
	return result

func apply_quest_reward(reward: Dictionary) -> void:
	gold += maxi(0, int(reward.get("gold", 0)))
	gain_xp(maxi(0, int(reward.get("xp", 0))))
	for raw_item in reward.get("items", []):
		if not raw_item is Dictionary:
			continue
		var item: Dictionary = raw_item
		var item_id := str(item.get("item_id", ""))
		var count := maxi(0, int(item.get("count", 0)))
		if item_id.is_empty() or count <= 0:
			continue
		inventory[item_id] = int(inventory.get(item_id, 0)) + count
		item_added.emit(item_id, count)
		message_requested.emit("Obtained: %s ×%d" % [_item_name(item_id), count])
	state_changed.emit()

func equip_first_weapon() -> String:
	for item_id in inventory:
		var item: Dictionary = _database.get_entry("items", str(item_id)) if _database != null else {}
		if str(item.get("kind", "")) == "weapon" and can_equip_item(str(item_id)):
			if equip_item(str(item_id)):
				return str(item_id)
	message_requested.emit("No compatible weapon in the backpack")
	return ""

func record_weapon_use(skill_id: String, successful_hits: int = 1) -> void:
	var current: Dictionary = weapon_skills.get(skill_id, {"points": 1, "xp": 0.0})
	if _database != null and _database.has_method("advance_skill") and _database.has_entry("weapon_skills", skill_id):
		var result: Dictionary = _database.advance_skill("weapon_skills", skill_id, int(current.points), float(current.xp), successful_hits)
		weapon_skills[skill_id] = {"points": result.points, "xp": result.xp}
		if int(result.gained) > 0:
			message_requested.emit("%s skill increased to %d" % [skill_id.replace("_", " ").capitalize(), int(result.points)])
	else:
		current.xp = float(current.xp) + successful_hits
		if float(current.xp) >= 10.0 + int(current.points) * 0.2:
			current.xp = 0.0
			current.points = int(current.points) + 1
		weapon_skills[skill_id] = current
	state_changed.emit()

func defense_reduction_percent(points_override: int = -1) -> float:
	var points := int(defense_skill.get("points", 1)) if points_override < 0 else points_override
	return clampf(float(maxi(1, points) - 1) * DEFENSE_REDUCTION_PER_POINT, 0.0, 12.0)

func get_defense_snapshot() -> Dictionary:
	var points := clampi(int(defense_skill.get("points", 1)), 1, DEFENSE_MAX_POINTS)
	var xp_value := maxf(0.0, float(defense_skill.get("xp", 0.0)))
	return {
		"points": points,
		"xp": xp_value,
		"xp_required": DEFENSE_XP_BASE + float(points) * DEFENSE_XP_PER_POINT,
		"reduction_percent": defense_reduction_percent(points),
	}

func record_defense_use(incoming_damage: float, reduced_damage: float) -> void:
	if incoming_damage < 2.0 or reduced_damage <= 0.0:
		return
	var current: Dictionary = _normalize_defense_skill(defense_skill)
	var points := int(current.points)
	if points >= DEFENSE_MAX_POINTS:
		current.xp = 0.0
		defense_skill = current
		state_changed.emit()
		return
	current.xp = float(current.xp) + clampf(reduced_damage / 12.0, 1.0, 5.0)
	var gained := 0
	while points < DEFENSE_MAX_POINTS and float(current.xp) >= DEFENSE_XP_BASE + float(points) * DEFENSE_XP_PER_POINT:
		current.xp = float(current.xp) - (DEFENSE_XP_BASE + float(points) * DEFENSE_XP_PER_POINT)
		points += 1
		gained += 1
	current.points = points
	if gained > 0:
		message_requested.emit("Defense increased to %d" % points)
	defense_skill = current
	state_changed.emit()

func save_game(position: Vector3 = player_position) -> bool:
	player_position = position
	var payload := export_state()
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		message_requested.emit("Could not save the game")
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	message_requested.emit("Game saved")
	return true

func export_state() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"level": level,
		"xp": xp,
		"gold": gold,
		"inventory": inventory.duplicate(true),
		"equipped": equipped.duplicate(true),
		"weapon_skills": weapon_skills.duplicate(true),
		"defense_skill": defense_skill.duplicate(true),
		"profession_skills": profession_skills.duplicate(true),
		"profession_state": profession_state.duplicate(true),
		"player_class": player_class,
		"specialization": specialization,
		"quest_state": quest_state.duplicate(true),
		"world_state": world_state.duplicate(true),
		"player_position": [player_position.x, player_position.y, player_position.z],
	}

func autosave() -> void:
	save_game(player_position)

func import_state(payload: Dictionary) -> bool:
	var previous_class := player_class
	var previous_specialization := specialization
	var parsed := _migrate_save_payload(payload)
	level = maxi(1, int(parsed.get("level", 1)))
	xp = maxi(0, int(parsed.get("xp", 0)))
	gold = maxi(0, int(parsed.get("gold", 0)))
	inventory = parsed.get("inventory", {}).duplicate(true)
	equipped = _normalize_equipped(parsed.get("equipped", {}))
	weapon_skills = parsed.get("weapon_skills", {}).duplicate(true)
	defense_skill = _normalize_defense_skill(parsed.get("defense_skill", {}))
	profession_skills = parsed.get("profession_skills", {}).duplicate(true)
	profession_state = parsed.get("profession_state", {}).duplicate(true)
	player_class = str(parsed.get("player_class", DEFAULT_PLAYER_CLASS))
	specialization = str(parsed.get("specialization", DEFAULT_SPECIALIZATIONS[player_class]))
	_sanitize_equipment_for_current_class()
	quest_state = parsed.get("quest_state", {}).duplicate(true)
	world_state = parsed.get("world_state", {
		"seed": 70421,
		"discovered_locations": {},
		"defeated_bosses": {},
		"poi_instances": {},
		"chunk_diffs": {},
		"world_time": {"version": 1, "day": 1, "minute_of_day": 480.0},
		"placed_camps": {},
		"rest_encounters": {},
		"regional_resources": {},
		"dungeon_runs": {},
	}).duplicate(true)
	var position: Array = parsed.get("player_position", [0.0, 0.0, 0.0])
	if position.size() >= 3:
		player_position = Vector3(float(position[0]), float(position[1]), float(position[2]))
	if player_class != previous_class or specialization != previous_specialization:
		player_class_changed.emit(player_class, specialization)
	equipment_changed.emit("", "")
	state_changed.emit()
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		message_requested.emit("No save game found")
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not parsed is Dictionary:
		message_requested.emit("The save game is corrupted")
		return false
	import_state(parsed)
	message_requested.emit("Save game loaded")
	return true

func reset_progress() -> void:
	var previous_class := player_class
	var previous_specialization := specialization
	level = 1
	xp = 0
	gold = 6
	inventory = {"drewniany_miecz": 1, "kostur_poczatkujacego": 1, "mikstura_leczenia": 2}
	equipped = DEFAULT_EQUIPPED.duplicate(true)
	weapon_skills = {"miecze": {"points": 1, "xp": 0.0}, "kostury": {"points": 1, "xp": 0.0}, "luki": {"points": 1, "xp": 0.0}}
	defense_skill = {"points": 1, "xp": 0.0}
	profession_skills = {
		"mining": 1,
		"herbalism": 1,
		"fishing": 1,
		"first_aid": 1,
		"alchemy": 1,
		"blacksmithing": 1,
	}
	profession_state = {}
	player_class = DEFAULT_PLAYER_CLASS
	specialization = "warrior_blademaster"
	quest_state = {}
	world_state = {
		"seed": 70421,
		"discovered_locations": {},
		"defeated_bosses": {},
		"poi_instances": {},
		"chunk_diffs": {},
		"world_time": {"version": 1, "day": 1, "minute_of_day": 480.0},
		"placed_camps": {},
		"rest_encounters": {},
		"regional_resources": {},
		"dungeon_runs": {},
	}
	player_position = Vector3.ZERO
	if player_class != previous_class or specialization != previous_specialization:
		player_class_changed.emit(player_class, specialization)
	equipment_changed.emit("", "")
	state_changed.emit()

func _migrate_save_payload(payload: Dictionary) -> Dictionary:
	var migrated := payload.duplicate(true)
	var source_version := int(migrated.get("version", 1))
	var loaded_specialization := str(migrated.get("specialization", "warrior_blademaster"))
	var loaded_class := str(migrated.get("player_class", "")).strip_edges().to_lower()
	if source_version < 4 or not CLASS_SPECIALIZATIONS.has(loaded_class):
		loaded_class = _class_for_specialization(loaded_specialization)
	if not CLASS_SPECIALIZATIONS.has(loaded_class):
		loaded_class = DEFAULT_PLAYER_CLASS
	var valid_specializations: Array = CLASS_SPECIALIZATIONS[loaded_class]
	if loaded_specialization not in valid_specializations:
		loaded_specialization = str(DEFAULT_SPECIALIZATIONS[loaded_class])
	migrated["player_class"] = loaded_class
	migrated["specialization"] = loaded_specialization
	var migrated_world: Dictionary = migrated.get("world_state", {}).duplicate(true)
	if not migrated_world.has("seed"):
		migrated_world["seed"] = 70421
	if not migrated_world.has("discovered_locations"):
		migrated_world["discovered_locations"] = {}
	if not migrated_world.has("defeated_bosses"):
		migrated_world["defeated_bosses"] = {}
	if not migrated_world.has("poi_instances"):
		migrated_world["poi_instances"] = {}
	if not migrated_world.has("chunk_diffs"):
		migrated_world["chunk_diffs"] = {}
	if not migrated_world.has("world_time"):
		migrated_world["world_time"] = {"version": 1, "day": 1, "minute_of_day": 480.0}
	if not migrated_world.has("placed_camps"):
		migrated_world["placed_camps"] = {}
	if not migrated_world.has("rest_encounters"):
		migrated_world["rest_encounters"] = {}
	if not migrated_world.has("regional_resources"):
		migrated_world["regional_resources"] = {}
	if not migrated_world.has("dungeon_runs"):
		migrated_world["dungeon_runs"] = {}
	migrated["world_state"] = migrated_world
	var migrated_equipped := _normalize_equipped(migrated.get("equipped", {}))
	if source_version < 6:
		var migrated_inventory: Dictionary = migrated.get("inventory", {})
		var preferred_weapon := "kostur_poczatkujacego" if loaded_class == "shaman" else "drewniany_miecz"
		if int(migrated_inventory.get(preferred_weapon, 0)) > 0:
			migrated_equipped.weapon = preferred_weapon
	migrated["equipped"] = migrated_equipped
	migrated["defense_skill"] = _normalize_defense_skill(migrated.get("defense_skill", {}))
	migrated["version"] = SAVE_VERSION
	return migrated

func _normalize_defense_skill(raw_defense: Variant) -> Dictionary:
	if not raw_defense is Dictionary:
		return {"points": 1, "xp": 0.0}
	var source: Dictionary = raw_defense
	return {
		"points": clampi(int(source.get("points", 1)), 1, DEFENSE_MAX_POINTS),
		"xp": maxf(0.0, float(source.get("xp", 0.0))),
	}

func _normalize_equipped(raw_equipped: Variant) -> Dictionary:
	var normalized: Dictionary = DEFAULT_EQUIPPED.duplicate(true)
	if not raw_equipped is Dictionary:
		return normalized
	var source: Dictionary = raw_equipped
	for slot_id in EQUIPMENT_SLOTS:
		if source.has(slot_id):
			normalized[slot_id] = str(source.get(slot_id, ""))
	if source.has("armor") and not str(source.get("armor", "")).is_empty() and str(normalized.chest).is_empty():
		normalized.chest = str(source.armor)
	return normalized

func _sanitize_equipment_for_current_class() -> bool:
	if _database == null:
		return false
	var changed := false
	for slot_id in EQUIPMENT_SLOTS:
		var item_id := str(equipped.get(slot_id, ""))
		if item_id.is_empty():
			continue
		var item: Dictionary = _database.get_entry("items", item_id)
		if not item.is_empty() and _database.has_method("can_equip_item") and not bool(_database.can_equip_item(player_class, item)):
			equipped[slot_id] = ""
			changed = true
	return changed

func _class_for_specialization(specialization_id: String) -> String:
	for class_id in CLASS_SPECIALIZATIONS:
		var specializations: Array = CLASS_SPECIALIZATIONS[class_id]
		if specialization_id in specializations:
			return str(class_id)
	return DEFAULT_PLAYER_CLASS

func _item_name(item_id: String) -> String:
	if _database == null:
		return Text.get_text("item.%s.name" % item_id, item_id)
	var item: Dictionary = _database.get_entry("items", item_id)
	return Text.get_text("item.%s.name" % item_id, str(item.get("name", item_id)))
