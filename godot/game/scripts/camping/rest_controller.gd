extends Node

## Rest, sleep-time flow and rest encounters (animals / class patrols).
## Extracted from game.gd. The Game node acts as a facade for shared spawners
## and state sync; this controller owns the resting state machine.

const PatrolEnemyScript = preload("res://scripts/encounters/patrol_enemy.gd")
const PatrolTacticsScript = preload("res://scripts/encounters/patrol_tactics_controller.gd")

var is_resting := false
var _rest_camp_type := ""
var _rest_elapsed_seconds := 0.0
var _rest_next_check_total_minute := 0.0
var _game: Node3D


func configure(game: Node3D) -> void:
	_game = game


func begin_rest(camp_type: String) -> bool:
	if is_resting or not is_instance_valid(_game.world_clock):
		return false
	var minute := float(_game.world_clock.minute_of_day)
	if minute >= 6.0 * 60.0 and minute < 18.0 * 60.0:
		GameState.message_requested.emit("Rest is available after dusk")
		return true
	is_resting = true
	_rest_camp_type = camp_type
	_rest_elapsed_seconds = 0.0
	var total_minute := _absolute_world_minute()
	_rest_next_check_total_minute = floor(total_minute / 90.0 + 1.0) * 90.0
	_game.world_clock.set_resting(true, 5.0)
	_game.player.velocity = Vector3.ZERO
	_game.player.set_physics_process(false)
	GameState.message_requested.emit("Resting in %s — time passes ×5. Press E or Esc to wake." % ("the tent" if camp_type == "tent" else "the bedroll"))
	return true


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if not is_resting or not is_instance_valid(_game.player) or not is_instance_valid(_game.world_clock):
		return
	_rest_elapsed_seconds += maxf(0.0, delta)
	_game.player.heal(delta * (3.0 if _rest_camp_type == "tent" else 1.5))
	var total_minute := _absolute_world_minute()
	while is_resting and total_minute >= _rest_next_check_total_minute:
		var sleep_check_index := int(floor(_rest_next_check_total_minute / 90.0))
		_rest_next_check_total_minute += 90.0
		if _resolve_rest_encounter_check(sleep_check_index):
			return
	var minute := float(_game.world_clock.minute_of_day)
	if minute >= 6.0 * 60.0 and minute < 8.0 * 60.0:
		end_rest("You wake at dawn")


func end_rest(message: String, sync_state: bool = true) -> void:
	if not is_resting:
		return
	is_resting = false
	_rest_camp_type = ""
	_rest_elapsed_seconds = 0.0
	_rest_next_check_total_minute = 0.0
	if is_instance_valid(_game.world_clock):
		_game.world_clock.set_resting(false)
	if is_instance_valid(_game.player):
		_game.player.set_physics_process(true)
	if not message.is_empty():
		GameState.message_requested.emit(message)
	if sync_state:
		_game._sync_runtime_state(true)


func _absolute_world_minute() -> float:
	if not is_instance_valid(_game.world_clock):
		return 0.0
	return float(maxi(1, int(_game.world_clock.day)) - 1) * 1440.0 + float(_game.world_clock.minute_of_day)


func _resolve_rest_encounter_check(sleep_check_index: int) -> bool:
	if not is_instance_valid(_game.rest_encounter_system):
		return false
	var seed_value := int(GameState.world_state.get("seed", _game.WORLD_SEED))
	var biome_id := _current_rest_biome_id()
	# The final First Hearth lesson is intentionally reliable: the first sleep
	# check after accepting it always creates the patrol the quest describes.
	if _game._has_active_quest("hearth_hold_the_night") and _game.get_tree().get_nodes_in_group("patrol_tactics_controller").is_empty():
		var patrol_definition := rest_encounter_definition("patrol", biome_id)
		var forced_result := {
			"success": true,
			"reason": "quest_encounter",
			"outcome": "patrol",
			"interrupted": true,
			"encounter_seed": absi(hash("first_hearth_watch:%d:%d" % [seed_value, sleep_check_index])),
		}
		if _handle_rest_encounter_result(forced_result, patrol_definition):
			return true
	if _game.rest_encounter_system.has_resolved_check(seed_value, biome_id, 1.0, _rest_camp_type, sleep_check_index):
		return false
	var result: Dictionary = _game.rest_encounter_system.resolve_sleep_check(seed_value, biome_id, 1.0, _rest_camp_type, sleep_check_index)
	GameState.world_state["rest_encounters"] = _game.rest_encounter_system.export_state()
	if not bool(result.get("success", false)) or not bool(result.get("interrupted", false)):
		return false
	var definition := rest_encounter_definition(str(result.get("outcome", "")), biome_id)
	return _handle_rest_encounter_result(result, definition)


func _handle_rest_encounter_result(result: Dictionary, definition: Dictionary) -> bool:
	if definition.is_empty() or not bool(result.get("interrupted", false)) or _rest_elapsed_seconds < float(definition.get("minimum_rest_seconds", 0.0)):
		return false
	end_rest("You are awakened by danger!", false)
	spawn_rest_encounter(result, definition)
	GameState.world_state["rest_encounters"] = _game.rest_encounter_system.export_state()
	_game._sync_runtime_state(true)
	return true


func _current_rest_biome_id() -> String:
	# The current vertical slice is the Purrian Meadow. Keeping this as a stable
	# data ID makes the resolver ready for a future chunk-to-biome lookup.
	return "purrian_meadow"


func rest_encounter_definition(outcome: String, biome_id: String) -> Dictionary:
	var expected_type := "class_patrol" if outcome == "patrol" else "biome_animal" if outcome == "animal" else ""
	if expected_type.is_empty():
		return {}
	for value in KostkaDB.get_all("rest_encounters"):
		if not value is Dictionary:
			continue
		var entry: Dictionary = value
		if str(entry.get("enabled", "yes")) == "no" or str(entry.get("outcome_type", "")) != expected_type:
			continue
		var biomes := _parse_csv_ids(str(entry.get("biomes", "")))
		if biome_id in biomes:
			return entry.duplicate(true)
	return {}


func spawn_rest_encounter(result: Dictionary, definition: Dictionary) -> void:
	var outcome := str(result.get("outcome", ""))
	if outcome == "animal":
		_spawn_rest_animal_encounter(result, definition)
	elif outcome == "patrol":
		_spawn_rest_class_patrol(result, definition)


func _spawn_rest_animal_encounter(result: Dictionary, definition: Dictionary) -> void:
	var party_size := clampi(int(definition.get("party_size", 1)), 1, 4)
	var radius := maxf(5.0, float(definition.get("spawn_radius", 12.0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(result.get("encounter_seed", 1))
	var creature_id := _first_weighted_id(str(definition.get("creature_pool", "")), "kamienny_zuk")
	for index in range(party_size):
		var angle := rng.randf_range(0.0, TAU) + float(index) * TAU / float(party_size)
		var position: Vector3 = _game._grounded_position(_game.player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius)
		position.y += 0.25
		if creature_id == "kamienny_zuk":
			_game._spawn_stone_beetle(position, false)
		else:
			_game._spawn_slime(position, false)
	GameState.message_requested.emit("Wild creatures disturbed your camp!")


func _spawn_rest_class_patrol(result: Dictionary, definition: Dictionary) -> void:
	var party_size := clampi(int(definition.get("party_size", 3)), 1, 3)
	var radius := maxf(7.0, float(definition.get("spawn_radius", 16.0)))
	var classes := _weighted_ids(str(definition.get("class_pool", "")))
	if classes.is_empty():
		classes = ["warrior", "hunter", "mage"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(result.get("encounter_seed", 1))
	var angle := rng.randf_range(0.0, TAU)
	var anchor: Vector3 = _game._grounded_position(_game.player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius)
	var formation := [Vector3(0, 0, 0), Vector3(-1.4, 0, 1.0), Vector3(1.4, 0, 1.0)]
	var group_id := "rest_patrol_%d" % int(result.get("encounter_seed", 0))
	var loadouts := _parse_patrol_loadouts(str(definition.get("patrol_loadouts", "")))
	var controller: Node = PatrolTacticsScript.new()
	controller.name = "PatrolTactics_%s" % group_id
	controller.configure({
		"group_id": group_id,
		"tactic_profile": str(definition.get("tactic_profile", "coordinated_patrol")),
		"retreat_health_ratio": float(definition.get("retreat_health_ratio", 0.28)),
		"retreat_member_count": int(definition.get("retreat_member_count", 1)),
		"retreat_timeout_seconds": float(definition.get("retreat_timeout_seconds", 8.0)),
		"focus_range": float(definition.get("focus_range", 18.0)),
	})
	_game.add_child(controller)
	controller.retreat_started.connect(_game._on_patrol_retreat_started)
	controller.encounter_resolved.connect(_game._on_patrol_encounter_resolved)
	for index in range(party_size):
		var class_id := str(classes[index % classes.size()])
		var loadout: Dictionary = loadouts.get(class_id, {})
		var member: CharacterBody3D = PatrolEnemyScript.new()
		member.configure({
			"stable_id": "%s_%d" % [group_id, index],
			"class_id": class_id,
			"role": "leader" if index == 0 else "ranged" if class_id == "hunter" else "caster",
			"tactical_role": str(loadout.get("role", "")),
			"ability_loadout": loadout.get("abilities", PackedStringArray()),
			"group_id": group_id,
			"member_index": index,
			"formation_offset": formation[index],
		})
		member.set_encounter_anchor(anchor)
		_game.add_child(member)
		member.global_position = _game._grounded_position(anchor + formation[index]) + Vector3(0, 0.25, 0)
		member.set_meta("creature_id", "wandering_class_patrol")
		member.refresh_scaled_stats(_roll_patrol_level(rng, _game._danger_level_for(member.global_position)))
		member.defeated.connect(_game._on_rest_patrol_member_defeated)
		controller.register_member(member)
	controller.activate(_game.player, anchor)
	GameState.message_requested.emit("A wandering class patrol found your camp!")


func _parse_csv_ids(raw: String) -> PackedStringArray:
	var result := PackedStringArray()
	for token in raw.replace("\n", ",").split(",", false):
		var value := token.strip_edges()
		if not value.is_empty() and value not in result:
			result.append(value)
	return result


func _weighted_ids(raw: String) -> PackedStringArray:
	var result := PackedStringArray()
	for line in raw.replace(";", "\n").split("\n", false):
		var parts := line.split(",", false)
		var id := str(parts[0]).strip_edges() if not parts.is_empty() else ""
		if not id.is_empty() and id not in result:
			result.append(id)
	return result


func _parse_patrol_loadouts(raw: String) -> Dictionary:
	var result := {}
	for line in raw.replace(";", "\n").split("\n", false):
		var parts := line.split(",", false, 2)
		if parts.size() < 3:
			continue
		var class_id := str(parts[0]).strip_edges().to_lower()
		var role := str(parts[1]).strip_edges().to_lower()
		var abilities := PackedStringArray()
		for token in str(parts[2]).replace(",", "|").split("|", false):
			var ability_id := str(token).strip_edges().to_lower()
			if not ability_id.is_empty() and ability_id not in abilities:
				abilities.append(ability_id)
		if not class_id.is_empty() and not role.is_empty() and not abilities.is_empty():
			result[class_id] = {"role": role, "abilities": abilities}
	return result


func _first_weighted_id(raw: String, fallback: String) -> String:
	var values := _weighted_ids(raw)
	return str(values[0]) if not values.is_empty() else fallback


func _roll_patrol_level(rng: RandomNumberGenerator, base_level: int) -> int:
	# Patrole maja celowo szeroka wariancje sily: od latwych celow po smiertelne
	# spotkania. Kolor zagrozenia nad glowa komunikuje wynik graczowi.
	var roll := rng.randf()
	var offset := 5
	if roll < 0.16:
		offset = -2
	elif roll < 0.36:
		offset = -1
	elif roll < 0.60:
		offset = 0
	elif roll < 0.76:
		offset = 1
	elif roll < 0.87:
		offset = 2
	elif roll < 0.96:
		offset = 3
	return maxi(1, base_level + offset)
