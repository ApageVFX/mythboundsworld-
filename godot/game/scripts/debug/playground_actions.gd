extends RefCounted

## Developer console actions for the Playground build (F1 panel).
## Extracted from game.gd so gameplay orchestration stays free of debug tooling.
## The owning Game node is treated as a facade: state fields and shared
## helpers (_spawn_slime, _grounded_position, ...) live there.

var _game: Node3D


func _init(game: Node3D) -> void:
	_game = game


func execute(action_id: String) -> String:
	if not is_instance_valid(_game.player):
		return "Player is not ready."
	match action_id:
		"teleport_trailhead":
			return _playground_teleport(_game.spawn_point, "Trailhead")
		"teleport_village":
			return _playground_teleport(_playground_village_position(), "First Hearth")
		"teleport_dungeon":
			var entrance: Vector3 = _game.DUNGEON_ORIGIN + Vector3(0.0, 0.0, 14.0)
			if is_instance_valid(_game.dungeon_root):
				var marker: Marker3D = _game.dungeon_root.get_node_or_null("EntranceMarker") as Marker3D
				if is_instance_valid(marker):
					entrance = marker.global_position + Vector3(0.0, 0.0, 2.5)
			return _playground_teleport(entrance, "Forgotten Grove")
		"teleport_camp":
			return _playground_teleport(Vector3(-14.0, 0.0, -14.0), "Camp test spot")
		"time_dawn":
			return _playground_time(360.0, "Dawn 06:00")
		"time_day":
			return _playground_time(720.0, "Day 12:00")
		"time_dusk":
			return _playground_time(1140.0, "Dusk 19:00")
		"time_night":
			return _playground_time(1380.0, "Night 23:00")
		"toggle_fog":
			if not is_instance_valid(_game.world_environment) or _game.world_environment.environment == null:
				return "Environment is not ready."
			var enabled: bool = not _game.world_environment.environment.fog_enabled
			_game.world_environment.environment.fog_enabled = enabled
			_game._playground_fog_override = 1 if enabled else 0
			return "Distance fog: %s" % ("ON" if enabled else "OFF")
		"class_warrior":
			return _playground_set_class("warrior", "warrior_blademaster")
		"class_shaman":
			return _playground_set_class("shaman", "shaman_spirit_caller")
		"class_vulpin":
			return _playground_set_class("vulpin", "vulpin_trickster")
		"full_heal":
			_game.player.respawn(_game.player.global_position)
			return "Health and stamina restored."
		"starter_kit":
			_playground_add_starter_kit()
			return "Starter test kit added (+250 gold)."
		"spawn_slime":
			var slime: CharacterBody3D = _game._spawn_slime(_playground_spawn_position(Vector3(-2.0, 0.0, -5.0)), false)
			slime.set_meta("playground_spawn", true)
			return "Forest Slime spawned."
		"spawn_beetle":
			var beetle: CharacterBody3D = _game._spawn_stone_beetle(_playground_spawn_position(Vector3(2.0, 0.0, -5.0)), false)
			beetle.set_meta("playground_spawn", true)
			return "Stone Beetle spawned."
		"spawn_patrol":
			return _playground_spawn_patrol()
		"clear_test_enemies":
			return "Removed %d playground enemies." % _playground_clear_test_enemies()
		"toggle_invincibility":
			_game._playground_invincible = not _game._playground_invincible
			_game.player.set_meta("playground_invincible", _game._playground_invincible)
			return "Invincibility: %s" % ("ON" if _game._playground_invincible else "OFF")
		"capture_screenshot":
			return _playground_capture_screenshot()
		"save_playground":
			_game._sync_runtime_state(false)
			GameState.save_game(_game.player.global_position)
			return "Playground save written."
	return "Unknown playground action: %s" % action_id


func _playground_teleport(target: Vector3, label: String) -> String:
	if _game._resting:
		_game._end_rest("", false)
	var grounded: Vector3 = _game._grounded_position(target)
	grounded.y += 0.45
	_game.player.respawn(grounded)
	GameState.player_position = grounded
	if is_instance_valid(_game.chunk_world) and _game.chunk_world.has_method("process_pending"):
		_game.chunk_world.process_pending(12)
	return "Teleported to %s." % label


func _playground_village_position() -> Vector3:
	var encoded: Array = _game.settlement_instance_data.get("world_position", _game.settlement_instance_data.get("position", [8.0, 0.0, 8.0]))
	if encoded.size() < 3:
		return Vector3(8.0, 0.0, 8.0)
	return Vector3(float(encoded[0]), float(encoded[1]), float(encoded[2]))


func _playground_time(minute: float, label: String) -> String:
	if not is_instance_valid(_game.world_clock):
		return "World clock is not ready."
	_game.world_clock.import_data({"version": 1, "day": _game.world_clock.day, "minute_of_day": minute})
	return "World time: %s." % label


func _playground_set_class(class_id: String, specialization_id: String) -> String:
	if not GameState.set_player_class(class_id, specialization_id):
		return "Could not set class."
	if _game.player.has_method("reconfigure_class"):
		_game.player.reconfigure_class()
	return "Class set to %s." % class_id.capitalize()


func _playground_add_starter_kit() -> void:
	var kit := {
		"campfire_kit": 3,
		"travel_bedroll": 2,
		"trail_tent": 2,
		"firewood": 30,
		"loose_stone": 30,
		"material_lniany": 30,
		"ruda_zlota": 15,
		"mikstura_leczenia": 10,
		"bandaz_lniany": 10,
		"fiolka_wody": 10,
		"luk_poczatkujacego": 1,
	}
	for item_id in kit:
		GameState.inventory[item_id] = int(GameState.inventory.get(item_id, 0)) + int(kit[item_id])
	GameState.gold += 250
	GameState.state_changed.emit()
	GameState.autosave()


func _playground_spawn_position(offset: Vector3) -> Vector3:
	var basis_offset: Vector3 = _game.player.global_transform.basis * offset
	var result: Vector3 = _game._grounded_position(_game.player.global_position + Vector3(basis_offset.x, 0.0, basis_offset.z))
	result.y += 0.25
	return result


func _playground_spawn_patrol() -> String:
	var existing: Dictionary = {}
	for value in _game.get_tree().get_nodes_in_group("class_patrol_enemy"):
		existing[value.get_instance_id()] = true
	var definition: Dictionary = _game._rest_encounter_definition("patrol", "purrian_meadow")
	if definition.is_empty():
		return "No class patrol definition is available."
	_game._spawn_rest_encounter({"outcome": "patrol", "encounter_seed": Time.get_ticks_msec()}, definition)
	var added := 0
	for value in _game.get_tree().get_nodes_in_group("class_patrol_enemy"):
		if not existing.has(value.get_instance_id()):
			value.set_meta("playground_spawn", true)
			added += 1
	return "Spawned a %d-member class patrol." % added


func _playground_clear_test_enemies() -> int:
	var removed := 0
	for value in _game.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(value) and bool(value.get_meta("playground_spawn", false)):
			value.queue_free()
			removed += 1
	return removed


func _playground_capture_screenshot() -> String:
	var timestamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "user://mythbounds_playground_%s.png" % timestamp
	var error: int = _game.get_viewport().get_texture().get_image().save_png(path)
	if error != OK:
		return "Screenshot failed (error %d)." % error
	return "Screenshot saved: %s" % ProjectSettings.globalize_path(path)
