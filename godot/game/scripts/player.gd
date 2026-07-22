extends CharacterBody3D

const PurrianBuilder = preload("res://scripts/purrian_avatar_builder.gd")
const WarriorAbilities = preload("res://scripts/warrior_abilities.gd")
const ShamanAbilities = preload("res://scripts/shaman_abilities.gd")
const ProjectileVFX = preload("res://scripts/visuals/projectile_vfx.gd")

const JUMP_VELOCITY := 5.4
const JUMP_BUFFER_SECONDS := 0.14
const COYOTE_TIME_SECONDS := 0.12
const SPRINT_MULTIPLIER := 1.55
const SPRINT_STAMINA_PER_SECOND := 14.0
const STAMINA_REGEN_PER_SECOND := 20.0
const DODGE_STAMINA_COST := 25.0
const CLIMB_SPEED := 3.2
const CLIMB_FORWARD_SPEED := 1.6
const CLIMB_STAMINA_PER_SECOND := 16.0
const CLIMB_REACH := 0.9
const CLIMB_EDGE_GRACE_SECONDS := 0.18
const CLIMB_MAX_NORMAL_Y := 0.35
const MAX_STEP_HEIGHT := 0.6
const STEP_FORWARD_THRESHOLD := 0.72
const CLASS_POWER_MAX_CHARGE_SECONDS := 1.2

signal stats_changed(health: float, max_health: float, stamina: float, max_stamina: float)
signal abilities_changed(snapshot: Dictionary)
signal died

var move_speed := 5.6
var max_health := 120.0
var health := 120.0
var max_stamina := 100.0
var stamina := 100.0
var damage := 18.0
var armor := 0.0
var class_power := 0.0
var versatility := 0.0
var health_regen := 0.0
var equipment_stats: Dictionary = {}
var attack_cooldown := 0.0
var dodge_time := 0.0
var invulnerable_time := 0.0
var _jump_buffer_time := 0.0
var _coyote_time := 0.0
var _sprinting := false
var _climbing := false
var _climb_edge_grace_time := 0.0
var _class_power_charge_time := 0.0
var _class_power_charging := false
var _last_move := Vector3.FORWARD
var _camera_rig: Node3D
var _camera_pitch: Node3D
var _visual: Node3D
var _sword: Node3D
var _staff: Node3D
var _amulet_visual: Node3D
var _wearables: Node3D
var ability_controller: Node
var _gravity := 9.8

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	floor_snap_length = MAX_STEP_HEIGHT + 0.08
	floor_max_angle = deg_to_rad(48.0)
	_build_collision()
	_build_purrian_placeholder()
	_build_camera()
	if not GameState.equipment_changed.is_connected(_on_equipment_changed):
		GameState.equipment_changed.connect(_on_equipment_changed)
	_apply_database_stats()
	_setup_abilities()
	_try_use_published_purrian()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	stats_changed.emit(health, max_health, stamina, max_stamina)

func _physics_process(delta: float) -> void:
	var game_root := get_parent()
	var camp_preview_active := game_root != null and game_root.has_method("is_camp_preview_active") and bool(game_root.call("is_camp_preview_active"))
	var gameplay_input_active := not camp_preview_active and (_accepts_gameplay_mouse_mode(Input.mouse_mode) or DisplayServer.get_name() == "headless")
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	invulnerable_time = maxf(0.0, invulnerable_time - delta)
	if health > 0.0 and health < max_health and health_regen > 0.0:
		health = minf(max_health, health + health_regen * delta)
	var grounded_before_move := is_on_floor()
	if grounded_before_move:
		_coyote_time = COYOTE_TIME_SECONDS
	else:
		_coyote_time = maxf(0.0, _coyote_time - delta)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis := Basis(Vector3.UP, _camera_rig.rotation.y)
	var direction := (basis * Vector3(input.x, 0.0, input.y)).normalized()
	if not direction.is_zero_approx():
		_last_move = direction
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), minf(1.0, delta * 12.0))
	var climb_requested := gameplay_input_active and dodge_time <= 0.0 and stamina > 0.0 and not direction.is_zero_approx() and Input.is_action_pressed("climb")
	if climb_requested:
		if _has_climbable_wall(direction):
			_climb_edge_grace_time = CLIMB_EDGE_GRACE_SECONDS
		else:
			_climb_edge_grace_time = maxf(0.0, _climb_edge_grace_time - delta)
		_climbing = _climb_edge_grace_time > 0.0
	else:
		_climbing = false
		_climb_edge_grace_time = 0.0
	if gameplay_input_active and not _climbing and Input.is_action_just_pressed("jump"):
		_jump_buffer_time = JUMP_BUFFER_SECONDS
	else:
		_jump_buffer_time = maxf(0.0, _jump_buffer_time - delta)
	var jumped_this_frame := false
	if _climbing:
		_jump_buffer_time = 0.0
		_coyote_time = 0.0
		velocity.y = CLIMB_SPEED
	elif gameplay_input_active and dodge_time <= 0.0 and _jump_buffer_time > 0.0 and _coyote_time > 0.0:
		velocity.y = JUMP_VELOCITY
		_jump_buffer_time = 0.0
		_coyote_time = 0.0
		jumped_this_frame = true
	if not _climbing and not grounded_before_move and not jumped_this_frame:
		velocity.y -= _gravity * delta
	elif not _climbing and not jumped_this_frame:
		velocity.y = -0.1
	_sprinting = gameplay_input_active and not _climbing and dodge_time <= 0.0 and grounded_before_move and not direction.is_zero_approx() and Input.is_action_pressed("sprint") and stamina > 0.0
	if gameplay_input_active and not _climbing and Input.is_action_just_pressed("dodge") and stamina >= DODGE_STAMINA_COST and dodge_time <= 0.0:
		stamina -= DODGE_STAMINA_COST
		dodge_time = 0.28
		invulnerable_time = 0.38
		_sprinting = false
		_animate_dodge_roll()
		GameState.message_requested.emit("Dodge roll")
	if _climbing:
		stamina = maxf(0.0, stamina - CLIMB_STAMINA_PER_SECOND * delta)
	elif _sprinting:
		stamina = maxf(0.0, stamina - SPRINT_STAMINA_PER_SECOND * delta)
	elif dodge_time <= 0.0:
		stamina = minf(max_stamina, stamina + STAMINA_REGEN_PER_SECOND * delta)
	if dodge_time > 0.0:
		dodge_time -= delta
		velocity.x = _last_move.x * 12.0
		velocity.z = _last_move.z * 12.0
	elif _climbing:
		velocity.x = direction.x * CLIMB_FORWARD_SPEED
		velocity.z = direction.z * CLIMB_FORWARD_SPEED
	else:
		var target_speed := move_speed * (SPRINT_MULTIPLIER if _sprinting else 1.0)
		velocity.x = move_toward(velocity.x, direction.x * target_speed, 24.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * target_speed, 24.0 * delta)
	if not camp_preview_active and Input.is_action_just_pressed("attack"):
		attack()
	if gameplay_input_active and not camp_preview_active and Input.is_action_just_pressed("class_power"):
		_class_power_charging = true
		_class_power_charge_time = 0.0
	if _class_power_charging and Input.is_action_pressed("class_power"):
		_class_power_charge_time = minf(CLASS_POWER_MAX_CHARGE_SECONDS, _class_power_charge_time + delta)
	if _class_power_charging and Input.is_action_just_released("class_power"):
		_use_class_power_action()
	if not camp_preview_active and Input.is_action_just_pressed("ability_1"):
		_use_ability_slot(0)
	if not camp_preview_active and Input.is_action_just_pressed("ability_2"):
		_use_ability_slot(1)
	if not camp_preview_active and Input.is_action_just_pressed("ability_3"):
		_use_ability_slot(2)
	if not camp_preview_active and Input.is_action_just_pressed("ability_4"):
		_use_ability_slot(3)
	if not camp_preview_active and Input.is_action_just_pressed("interact"):
		var interaction_handled := false
		if game_root != null and game_root.has_method("try_interact"):
			interaction_handled = bool(game_root.call("try_interact", self))
		if not interaction_handled:
			use_or_equip()
	_move_and_step(delta, grounded_before_move and not jumped_this_frame and dodge_time <= 0.0 and not _climbing)
	_animate_movement(delta)
	_camera_rig.global_position = global_position + Vector3(0.0, 1.55, 0.0)
	GameState.player_position = global_position
	stats_changed.emit(health, max_health, stamina, max_stamina)


func is_sprinting() -> bool:
	return _sprinting


func is_climbing() -> bool:
	return _climbing


func _accepts_gameplay_mouse_mode(mouse_mode: int) -> bool:
	return mouse_mode == Input.MOUSE_MODE_CAPTURED


func _has_climbable_wall(direction: Vector3) -> bool:
	var horizontal_direction := Vector3(direction.x, 0.0, direction.z).normalized()
	if horizontal_direction.is_zero_approx() or get_world_3d() == null:
		return false
	var space_state := get_world_3d().direct_space_state
	for height in [0.5, 1.15]:
		var ray_start := global_position + Vector3.UP * float(height)
		var query := PhysicsRayQueryParameters3D.create(ray_start, ray_start + horizontal_direction * CLIMB_REACH, 1, [get_rid()])
		query.collide_with_areas = false
		var hit := space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		var normal: Vector3 = hit.get("normal", Vector3.UP)
		if absf(normal.y) <= CLIMB_MAX_NORMAL_Y:
			return true
	return false


func _move_and_step(delta: float, can_step: bool) -> bool:
	var start_position := global_position
	var intended_horizontal := Vector3(velocity.x, 0.0, velocity.z) * delta
	move_and_slide()
	if not can_step or intended_horizontal.length_squared() < 0.000001:
		return false
	var moved_horizontal := global_position - start_position
	moved_horizontal.y = 0.0
	var forward_progress := moved_horizontal.dot(intended_horizontal.normalized())
	if forward_progress >= intended_horizontal.length() * STEP_FORWARD_THRESHOLD:
		return false
	var hit_wall := false
	for collision_index in range(get_slide_collision_count()):
		var collision := get_slide_collision(collision_index)
		if collision.get_normal().y < 0.25:
			hit_wall = true
			break
	if not hit_wall:
		return false
	var start_transform := global_transform
	start_transform.origin = start_position
	var up_motion := Vector3.UP * MAX_STEP_HEIGHT
	var step_forward_motion := intended_horizontal + intended_horizontal.normalized() * 0.22
	if test_move(start_transform, up_motion):
		return false
	var elevated_transform := start_transform.translated(up_motion)
	if test_move(elevated_transform, step_forward_motion):
		return false
	global_position = start_position
	move_and_collide(up_motion)
	move_and_collide(step_forward_motion)
	move_and_collide(Vector3.DOWN * (MAX_STEP_HEIGHT + floor_snap_length + 0.06))
	apply_floor_snap()
	velocity.y = -0.1
	return true


func get_aim_ground_direction() -> Vector3:
	if not is_instance_valid(_camera_rig):
		return Vector3.FORWARD
	var direction := Basis(Vector3.UP, _camera_rig.rotation.y) * Vector3(0.0, 0.0, -1.0)
	direction.y = 0.0
	return direction.normalized() if not direction.is_zero_approx() else Vector3.FORWARD

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_camera_rig.rotation.y -= event.relative.x * 0.0028
		_camera_pitch.rotation.x = clampf(_camera_pitch.rotation.x - event.relative.y * 0.0024, deg_to_rad(-55.0), deg_to_rad(25.0))
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func attack() -> void:
	var game_root := get_parent()
	if game_root != null and game_root.has_method("is_remote_client_world_locked") and bool(game_root.call("is_remote_client_world_locked")):
		GameState.message_requested.emit("Co-op Alpha: shared combat is not enabled yet.")
		return
	if attack_cooldown > 0.0 or dodge_time > 0.0:
		return
	var weapon_skill := _current_weapon_skill()
	if weapon_skill.is_empty():
		GameState.message_requested.emit("Equip a weapon to perform a basic attack.")
		return
	if weapon_skill == "kostury":
		_shaman_basic_attack()
		return
	attack_cooldown = 0.48
	var hit := false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var offset: Vector3 = enemy.global_position - global_position
		if offset.length() > 2.45:
			continue
		var facing := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		if facing.dot(offset.normalized()) < 0.12:
			continue
		var multiplier := 1.0
		if is_instance_valid(ability_controller) and ability_controller.has_method("get_outgoing_damage_multiplier"):
			multiplier = float(ability_controller.call("get_outgoing_damage_multiplier"))
		enemy.take_damage((damage + GameState.level * 1.5) * _weapon_skill_damage_multiplier() * multiplier, global_position)
		hit = true
	if hit:
		GameState.record_weapon_use(weapon_skill, 1)
		if GameState.player_class == "warrior" and is_instance_valid(ability_controller) and ability_controller.has_method("record_basic_hit"):
			ability_controller.call("record_basic_hit", 1)
		GameState.message_requested.emit("Hit! Weapon skill increased.")
	_animate_current_weapon()


func _current_weapon_skill() -> String:
	var weapon_id := str(GameState.equipped.get("weapon", ""))
	if weapon_id.is_empty() or not is_instance_valid(KostkaDB):
		return ""
	if not GameState.can_equip_item_in_slot(weapon_id, "weapon"):
		return ""
	return str(KostkaDB.get_entry("items", weapon_id).get("weapon_skill", ""))

func get_weapon_skill_combat_snapshot() -> Dictionary:
	var skill_id := _current_weapon_skill()
	if skill_id.is_empty() or not is_instance_valid(KostkaDB):
		return {"skill_id": "", "points": 0, "damage_percent": 0.0, "accuracy_percent": 0.0, "damage_multiplier": 1.0}
	var state: Dictionary = GameState.weapon_skills.get(skill_id, {"points": 1, "xp": 0.0})
	var points := maxi(0, int(state.get("points", 1)))
	var bonuses: Dictionary = KostkaDB.weapon_skill_bonuses(skill_id, points)
	var damage_percent := maxf(0.0, float(bonuses.get("damage_percent", 0.0)))
	return {
		"skill_id": skill_id,
		"points": points,
		"xp": maxf(0.0, float(state.get("xp", 0.0))),
		"damage_percent": damage_percent,
		"accuracy_percent": maxf(0.0, float(bonuses.get("accuracy_percent", 0.0))),
		"damage_multiplier": 1.0 + damage_percent / 100.0,
	}

func _weapon_skill_damage_multiplier() -> float:
	return maxf(1.0, float(get_weapon_skill_combat_snapshot().get("damage_multiplier", 1.0)))

func get_ability_snapshot() -> Dictionary:
	if not is_instance_valid(ability_controller):
		return {}
	return ability_controller.get_ui_snapshot()

func _setup_abilities() -> void:
	if is_instance_valid(ability_controller):
		if ability_controller.get_parent() == self:
			remove_child(ability_controller)
		ability_controller.queue_free()
		ability_controller = null
	ability_controller = ShamanAbilities.new() if GameState.player_class == "shaman" else WarriorAbilities.new()
	ability_controller.name = "ShamanAbilities" if GameState.player_class == "shaman" else "WarriorAbilities"
	add_child(ability_controller)
	ability_controller.set_specialization(GameState.specialization)
	if ability_controller.has_method("set_resource_regen_bonus"):
		ability_controller.call("set_resource_regen_bonus", float(equipment_stats.get("resource_regen", 0.0)))
	ability_controller.ui_state_changed.connect(func(_snapshot: Dictionary): _emit_ability_state())
	ability_controller.cooldowns_changed.connect(func(_cooldowns: Dictionary): _emit_ability_state())
	if ability_controller.has_signal("buff_changed"):
		ability_controller.buff_changed.connect(func(_id: String, _remaining: float, _active: bool): _emit_ability_state())
	if ability_controller.has_signal("totem_pulsed"):
		ability_controller.totem_pulsed.connect(_on_shaman_totem_pulsed)
	ability_controller.ability_failed.connect(_on_ability_failed)
	_update_class_visual()
	call_deferred("_emit_ability_state")

func reconfigure_class() -> void:
	_apply_database_stats()
	_setup_abilities()
	stats_changed.emit(health, max_health, stamina, max_stamina)

func _use_ability_slot(index: int) -> void:
	var game_root := get_parent()
	if game_root != null and game_root.has_method("is_remote_client_world_locked") and bool(game_root.call("is_remote_client_world_locked")):
		GameState.message_requested.emit("Co-op Alpha: shared abilities are not enabled yet.")
		return
	if not is_instance_valid(ability_controller):
		return
	var ability_id := ""
	if ability_controller.has_method("get_ability_for_slot"):
		ability_id = str(ability_controller.call("get_ability_for_slot", index + 1))
	else:
		var order: Variant = ability_controller.ABILITY_ORDER
		if index >= 0 and index < order.size():
			ability_id = str(order[index])
	if not ability_id.is_empty():
		_use_ability(ability_id)

func _use_ability(ability_id: String) -> void:
	if not is_instance_valid(ability_controller) or dodge_time > 0.0 or health <= 0.0:
		return
	var facing := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var context := {
		"source": self,
		"damage": damage * _weapon_skill_damage_multiplier(),
		"healing": 18.0 + GameState.level * 2.0,
		"facing": facing,
		"allies": [self],
	}
	var result: Dictionary = ability_controller.try_use(ability_id, context)
	if not bool(result.get("success", false)):
		return
	var weapon_skill := _current_weapon_skill()
	if int(result.get("targets_hit", 0)) > 0 and not weapon_skill.is_empty():
		GameState.record_weapon_use(weapon_skill, int(result.targets_hit))
	if GameState.player_class == "shaman":
		_handle_shaman_ability_result(ability_id, result)
		_emit_ability_state()
		return
	match ability_id:
		WarriorAbilities.CHARGE:
			GameState.message_requested.emit("Charge: %d hits" % int(result.targets_hit))
			_animate_current_weapon()
		WarriorAbilities.WHIRLWIND:
			GameState.message_requested.emit("Whirlwind: %d hits" % int(result.targets_hit))
			_animate_whirlwind()
		WarriorAbilities.GUARD_BREAK:
			GameState.message_requested.emit("Guard Break: %d hits" % int(result.targets_hit))
			_animate_current_weapon()
		WarriorAbilities.WEAPON_GUARD:
			GameState.message_requested.emit("Weapon Guard active")
			_animate_battle_cry()
	_emit_ability_state()

func _use_class_power_action() -> void:
	var held := _class_power_charge_time
	_class_power_charging = false
	_class_power_charge_time = 0.0
	if not is_instance_valid(ability_controller):
		return
	var game_root := get_parent()
	if game_root != null and game_root.has_method("is_remote_client_world_locked") and bool(game_root.call("is_remote_client_world_locked")):
		GameState.message_requested.emit("Co-op Alpha: shared combat is not enabled yet.")
		return
	var charge_ratio := clampf(held / CLASS_POWER_MAX_CHARGE_SECONDS, 0.0, 1.0)
	var facing := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var context := {
		"source": self,
		"damage": damage * _weapon_skill_damage_multiplier(),
		"facing": facing,
	}
	var result: Dictionary
	if GameState.player_class == "warrior" and ability_controller.has_method("try_use_finisher"):
		var requested_spend := lerpf(WarriorAbilities.FINISHER_MIN_COST, WarriorAbilities.FINISHER_MAX_COST, charge_ratio)
		result = ability_controller.call("try_use_finisher", context, requested_spend)
	elif GameState.player_class == "shaman" and ability_controller.has_method("try_use_burst"):
		var requested_spend := lerpf(ShamanAbilities.BURST_MIN_COST, ShamanAbilities.BURST_MAX_COST, charge_ratio)
		result = ability_controller.call("try_use_burst", context, requested_spend)
	else:
		return
	if not bool(result.get("success", false)):
		return
	var weapon_skill := _current_weapon_skill()
	if int(result.get("targets_hit", 0)) > 0 and not weapon_skill.is_empty():
		GameState.record_weapon_use(weapon_skill, int(result.targets_hit))
	if GameState.player_class == "shaman":
		GameState.message_requested.emit("Totemic Burst: %.0f Spirit, %d hits" % [float(result.get("resource_cost", 0.0)), int(result.get("targets_hit", 0))])
		_spawn_ancestral_wave(float(result.get("charge_ratio", 0.0)))
	else:
		GameState.message_requested.emit("Weapon Finisher: %.0f Rage, %d hits" % [float(result.get("resource_cost", 0.0)), int(result.get("targets_hit", 0))])
	_animate_current_weapon()
	_emit_ability_state()

func _on_ability_failed(_ability_id: String, reason: String) -> void:
	if reason == "not_enough_stamina":
		GameState.message_requested.emit("Not enough stamina")
	elif reason == "not_enough_rage":
		GameState.message_requested.emit("Not enough Rage")
	elif reason == "not_enough_spirit":
		GameState.message_requested.emit("Not enough Spirit")
	elif reason == "cooldown":
		GameState.message_requested.emit("Ability is still on cooldown")
	elif reason == "no_target":
		GameState.message_requested.emit("No target in range")

func _emit_ability_state() -> void:
	abilities_changed.emit(get_ability_snapshot())

func _shaman_basic_attack() -> void:
	attack_cooldown = float(ability_controller.call("get_basic_attack_interval")) if is_instance_valid(ability_controller) and ability_controller.has_method("get_basic_attack_interval") else 0.62
	var target := _nearest_enemy_in_front(8.5)
	if is_instance_valid(target):
		var multiplier := float(ability_controller.call("get_outgoing_damage_multiplier")) if is_instance_valid(ability_controller) and ability_controller.has_method("get_outgoing_damage_multiplier") else 1.0
		target.take_damage((damage * 1.1 + GameState.level * 1.2) * _weapon_skill_damage_multiplier() * multiplier, global_position)
		GameState.record_weapon_use(_current_weapon_skill(), 1)
		if is_instance_valid(ability_controller) and ability_controller.has_method("record_basic_hit"):
			ability_controller.call("record_basic_hit", 1)
		GameState.message_requested.emit("Spirit Strike hits: +10 Spirit")
		_spawn_spirit_bolt(target.global_position + Vector3.UP * 0.65, "spirit", 0.14)
	_animate_current_weapon()

func _nearest_enemy_in_front(max_range: float) -> Node3D:
	var nearest: Node3D
	var nearest_distance := INF
	var facing := Vector3(sin(rotation.y), 0.0, cos(rotation.y)).normalized()
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not candidate is Node3D or not is_instance_valid(candidate) or not candidate.has_method("take_damage"):
			continue
		var offset: Vector3 = candidate.global_position - global_position
		var flat := Vector3(offset.x, 0.0, offset.z)
		var distance := flat.length()
		if distance > max_range or flat.is_zero_approx() or facing.dot(flat.normalized()) < 0.2:
			continue
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest

func _handle_shaman_ability_result(ability_id: String, result: Dictionary) -> void:
	var points: Variant = result.get("target_positions", [])
	match ability_id:
		ShamanAbilities.SPIRIT_BOLT:
			GameState.message_requested.emit("Spirit Bolt: %d hit" % int(result.get("targets_hit", 0)))
			if points.size() > 0:
				var first_point: Vector3 = points[0]
				_spawn_spirit_bolt(first_point + Vector3.UP * 0.65, "spirit", 0.18)
		ShamanAbilities.RENEWAL_TOTEM:
			GameState.message_requested.emit("Renewal Totem placed: large heal in 3 seconds")
			_spawn_totem_pulse()
		ShamanAbilities.ANCESTRAL_WAVE:
			GameState.message_requested.emit("Ancestral Wave: %d hit, %d healed" % [int(result.get("targets_hit", 0)), int(result.get("targets_healed", 0))])
			_spawn_ancestral_wave(0.5)
		ShamanAbilities.WOLF_CLAWS:
			GameState.message_requested.emit("Wolf Claws active")
			_spawn_echo_pulse([global_position])
		ShamanAbilities.SPIRIT_LINK:
			GameState.message_requested.emit("Spirit Link: %s" % str(result.get("linked_target", "ally")))
			ProjectileVFX.spawn_ring(_effect_parent(), global_position + Vector3.UP * 0.2, "healing", {"scale": 2.4, "duration": 0.28})
		ShamanAbilities.ANCESTOR_STAMPEDE:
			GameState.message_requested.emit("Ancestor Stampede")
			_spawn_ancestral_wave(1.0)
		ShamanAbilities.FIRE_TOTEM:
			GameState.message_requested.emit("Fire Totem placed")
			_spawn_fire_totem_effect()
		ShamanAbilities.CHAIN_LIGHTNING:
			GameState.message_requested.emit("Chain Lightning: %d targets" % int(result.get("targets_hit", 0)))
			_spawn_chain_effect(points, "lightning")
		ShamanAbilities.TIDAL_WAVE:
			GameState.message_requested.emit("Tidal Wave: %d Wet" % int(result.get("wet_targets", 0)))
			_spawn_ancestral_wave(0.55, Color("#52bfe8"))
			_spawn_tidal_splashes(points)
		ShamanAbilities.STONE_SPIKES:
			GameState.message_requested.emit("Stone Spikes: %d staggered" % int(result.get("staggered_targets", 0)))
			_spawn_stone_spikes(points)
		ShamanAbilities.STORM_STEP:
			GameState.message_requested.emit("Storm Step")
			var facing := Vector3(sin(rotation.y), 0.0, cos(rotation.y)).normalized()
			move_and_collide(facing * float(result.get("travel_distance", 0.0)))
			_spawn_chain_effect(points, "lightning")
		ShamanAbilities.ELEMENTAL_CONVERGENCE:
			GameState.message_requested.emit("Elemental Convergence: %d targets" % int(result.get("targets_hit", 0)))
			_spawn_elemental_convergence(points)
	_animate_current_weapon()


func _on_shaman_totem_pulsed(totem_id: String, result: Dictionary) -> void:
	if totem_id == ShamanAbilities.RENEWAL_TOTEM:
		_spawn_echo_pulse(result.get("target_positions", []))
		GameState.message_requested.emit("Renewal Totem pulse: %d healed" % int(result.get("targets_healed", 0)))
	elif totem_id == ShamanAbilities.FIRE_TOTEM:
		_spawn_chain_effect(result.get("target_positions", []), "fire")


func _spawn_ancestral_wave(power: float, color := Color("#79f2df")) -> void:
	var wave := _effect_mesh(TorusMesh.new(), color)
	(wave.mesh as TorusMesh).inner_radius = 0.5
	(wave.mesh as TorusMesh).outer_radius = 0.6
	wave.rotation.x = PI * 0.5
	get_tree().current_scene.add_child(wave)
	wave.global_position = global_position + Vector3.UP * 0.3
	var scale_target := 4.0 + clampf(power, 0.0, 1.0) * 5.0
	var tween := wave.create_tween()
	tween.set_parallel(true)
	tween.tween_property(wave, "scale", Vector3(scale_target, scale_target, scale_target), 0.38)
	tween.tween_property(wave, "transparency", 1.0, 0.38)
	tween.chain().tween_callback(wave.queue_free)


func _spawn_fire_totem_effect() -> void:
	var root := Node3D.new()
	root.name = "ShamanFireTotemEffect"
	get_tree().current_scene.add_child(root)
	root.global_position = global_position + Vector3(0.8, 0.18, 0.4)
	for index in range(3):
		var cube := _effect_box(Vector3(0.24, 0.24, 0.24), Color("#f07b38"))
		cube.position.y = index * 0.22
		root.add_child(cube)
	var flame := _effect_mesh(SphereMesh.new(), Color("#ffbd4a"))
	(flame.mesh as SphereMesh).radius = 0.18
	(flame.mesh as SphereMesh).height = 0.36
	flame.position.y = 0.82
	root.add_child(flame)
	var tween := root.create_tween()
	tween.tween_interval(1.2)
	tween.tween_property(root, "scale", Vector3.ZERO, 0.2)
	tween.tween_callback(root.queue_free)


func _spawn_stone_spikes(points: Variant) -> void:
	for point_value in points:
		var point: Vector3 = point_value
		var spike := _effect_box(Vector3(0.45, 1.4, 0.45), Color("#a19a78"))
		get_tree().current_scene.add_child(spike)
		spike.global_position = point + Vector3.DOWN * 0.4
		spike.rotation_degrees = Vector3(0.0, 45.0, 0.0)
		var tween := spike.create_tween()
		tween.tween_property(spike, "global_position:y", point.y + 0.55, 0.16)
		tween.tween_interval(0.25)
		tween.tween_property(spike, "scale", Vector3.ZERO, 0.18)
		tween.tween_callback(spike.queue_free)

func _spawn_spirit_bolt(target_position: Vector3, style := "spirit", bolt_size := 0.18) -> void:
	var parent := _effect_parent()
	var projectile := ProjectileVFX.spawn(parent, _muzzle_position(), target_position, style, {
		"duration": 0.22,
		"arc_height": 0.08,
		"size": bolt_size,
	})
	projectile.finished.connect(func(): ProjectileVFX.spawn_impact(parent, target_position, style, {"radius": 0.28, "size": bolt_size * 0.5}))

func _spawn_totem_pulse() -> void:
	var root := Node3D.new()
	root.name = "ShamanTotemEffect"
	get_tree().current_scene.add_child(root)
	root.global_position = global_position + Vector3(0.8, 0.18, 0.4)
	for index in range(3):
		var cube := _effect_box(Vector3(0.24 - index * 0.035, 0.28, 0.24 - index * 0.035), Color("#59d6b3"))
		cube.position.y = index * 0.24
		root.add_child(cube)
	var pulse := _effect_mesh(TorusMesh.new(), Color("#8cffd8"))
	(pulse.mesh as TorusMesh).inner_radius = 0.42
	(pulse.mesh as TorusMesh).outer_radius = 0.48
	pulse.rotation.x = PI * 0.5
	root.add_child(pulse)
	var tween := root.create_tween()
	tween.set_parallel(true)
	tween.tween_property(pulse, "scale", Vector3(5.0, 5.0, 5.0), 0.55)
	tween.tween_property(pulse, "transparency", 1.0, 0.55)
	tween.chain().tween_callback(root.queue_free)

func _spawn_echo_pulse(points: Variant) -> void:
	_spawn_totem_pulse()
	for point in points:
		var spark := _effect_box(Vector3(0.2, 0.2, 0.2), Color("#c8fff0"))
		get_tree().current_scene.add_child(spark)
		var target_point: Vector3 = point
		spark.global_position = target_point + Vector3.UP
		var tween := spark.create_tween()
		tween.tween_property(spark, "scale", Vector3(2.2, 2.2, 2.2), 0.22)
		tween.tween_property(spark, "transparency", 1.0, 0.18)
		tween.tween_callback(spark.queue_free)

func _spawn_chain_effect(points: Variant, style := "lightning") -> void:
	var previous := _muzzle_position()
	if style == "fire":
		previous = global_position + Vector3(0.8, 0.9, 0.4)
	for point_value in points:
		var target_point: Vector3 = point_value
		var point := target_point + Vector3.UP * 0.65
		if style == "fire":
			ProjectileVFX.spawn(_effect_parent(), previous, point, "fire", {"duration": 0.28, "arc_height": 0.22, "size": 0.16})
		else:
			ProjectileVFX.spawn_beam(_effect_parent(), previous, point, style, {"duration": 0.16, "segments": 4, "thickness": 0.065})
		ProjectileVFX.spawn_impact(_effect_parent(), point, style, {"radius": 0.24, "size": 0.075})
		previous = point

func _spawn_tidal_splashes(points: Variant) -> void:
	for point_value in points:
		var point: Vector3 = point_value
		ProjectileVFX.spawn_ring(_effect_parent(), point + Vector3.UP * 0.16, "water", {"scale": 1.8, "duration": 0.24})

func _spawn_elemental_convergence(points: Variant) -> void:
	var parent := _effect_parent()
	ProjectileVFX.spawn_ring(parent, global_position + Vector3.UP * 0.2, "fire", {"scale": 2.2, "duration": 0.22})
	ProjectileVFX.spawn_ring(parent, global_position + Vector3.UP * 0.24, "water", {"scale": 2.8, "duration": 0.28})
	ProjectileVFX.spawn_ring(parent, global_position + Vector3.UP * 0.28, "lightning", {"scale": 3.4, "duration": 0.34})
	_spawn_chain_effect(points, "lightning")

func _muzzle_position() -> Vector3:
	var side := Basis(Vector3.UP, rotation.y) * Vector3(0.34, 0.0, -0.18)
	return global_position + side + Vector3.UP * 1.2

func _effect_parent() -> Node:
	if get_tree() != null and is_instance_valid(get_tree().current_scene):
		return get_tree().current_scene
	var parent := get_parent()
	return parent if is_instance_valid(parent) else self

func _effect_box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _effect_mesh(mesh, color)

func _effect_mesh(mesh: PrimitiveMesh, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.6
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	instance.material_override = material
	return instance

func take_damage(amount: float) -> void:
	if bool(get_meta("playground_invincible", false)):
		return
	if invulnerable_time > 0.0 or health <= 0.0:
		return
	var incoming := maxf(0.0, amount)
	if is_instance_valid(ability_controller) and ability_controller.has_method("get_incoming_damage_multiplier"):
		incoming *= float(ability_controller.call("get_incoming_damage_multiplier"))
	var reduced := incoming * (100.0 / (100.0 + maxf(0.0, armor))) * (1.0 - clampf(versatility * 0.5, 0.0, 0.35))
	reduced = maxf(1.0, reduced) if incoming > 0.0 else 0.0
	health = maxf(0.0, health - reduced)
	invulnerable_time = 0.22
	_animate_hurt()
	GameState.message_requested.emit("Received %.0f damage" % reduced)
	stats_changed.emit(health, max_health, stamina, max_stamina)
	if health <= 0.0:
		_animate_death()
		died.emit()

func heal(amount: float) -> void:
	health = minf(max_health, health + maxf(0.0, amount))
	stats_changed.emit(health, max_health, stamina, max_stamina)

func use_or_equip() -> void:
	var game_root := get_parent()
	if game_root != null and game_root.has_method("is_remote_client_world_locked") and bool(game_root.call("is_remote_client_world_locked")):
		GameState.message_requested.emit("Co-op Alpha: inventory actions belong to the host for now.")
		return
	if health < max_health - 0.5 and GameState.consume_item("mikstura_leczenia"):
		heal(55.0)
		GameState.message_requested.emit("Potion used: +55 health")
	elif health < max_health - 0.5 and GameState.consume_item("bandaz_lniany"):
		heal(35.0)
		GameState.message_requested.emit("Bandage used: +35 health")
	else:
		GameState.equip_first_weapon()

func respawn(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	_climbing = false
	_climb_edge_grace_time = 0.0
	health = max_health
	stamina = max_stamina
	invulnerable_time = 1.0
	if _visual != null:
		_visual.rotation = Vector3.ZERO
		_visual.scale = Vector3.ONE
	stats_changed.emit(health, max_health, stamina, max_stamina)

func _apply_database_stats() -> void:
	if not is_instance_valid(KostkaDB) or KostkaDB.project.is_empty():
		return
	var health_ratio := health / maxf(1.0, max_health)
	var built: Dictionary = KostkaDB.build_character("purrianie", "male", GameState.player_class, GameState.specialization, GameState.level)
	var stats: Dictionary = built.get("stats", {})
	var equipped_items: Array[Dictionary] = GameState.get_equipped_items()
	var base_class_stats: Dictionary = KostkaDB.calculate_class_stats("purrianie", GameState.player_class, GameState.level, {}, {}, [])
	equipment_stats = KostkaDB.calculate_class_stats("purrianie", GameState.player_class, GameState.level, {}, {}, equipped_items)
	var equipment_health := float(equipment_stats.get("health", 0.0)) - float(base_class_stats.get("health", 0.0))
	max_health = maxf(1.0, float(stats.get("health", max_health)) + equipment_health)
	health = clampf(max_health * health_ratio, 1.0, max_health)
	max_stamina = maxf(1.0, float(stats.get("stamina", max_stamina)))
	stamina = minf(stamina, max_stamina)
	var base_calculated_speed := maxf(0.001, float(base_class_stats.get("movement_speed", 0.001)))
	var equipment_speed_ratio := float(equipment_stats.get("movement_speed", base_calculated_speed)) / base_calculated_speed
	move_speed = maxf(2.0, float(stats.get("speed", move_speed)) * equipment_speed_ratio)
	var equipment_armor := float(equipment_stats.get("armor", 0.0)) - float(base_class_stats.get("armor", 0.0))
	armor = maxf(0.0, float(stats.get("armor", 0.0)) + equipment_armor)
	class_power = maxf(0.0, float(equipment_stats.get("class_power", 0.0)) - float(base_class_stats.get("class_power", 0.0)))
	versatility = maxf(0.0, float(equipment_stats.get("versatility", 0.0)) - float(base_class_stats.get("versatility", 0.0)))
	health_regen = maxf(0.0, float((equipment_stats.get("core", {}) as Dictionary).get("spirit", 0.0)) * 0.05)
	var item_damage := 0.0
	for item in equipped_items:
		item_damage += float(item.get("damage", 0.0))
	damage = maxf(1.0, (float(stats.get("damage", damage)) + item_damage + class_power) * (1.0 + versatility))
	if is_instance_valid(ability_controller) and ability_controller.has_method("set_resource_regen_bonus"):
		ability_controller.call("set_resource_regen_bonus", float(equipment_stats.get("resource_regen", 0.0)))

func get_runtime_stat_snapshot() -> Dictionary:
	var weapon_skill := get_weapon_skill_combat_snapshot()
	return {
		"health": health,
		"max_health": max_health,
		"stamina": stamina,
		"max_stamina": max_stamina,
		"damage": damage,
		"effective_damage": damage * float(weapon_skill.get("damage_multiplier", 1.0)),
		"armor": armor,
		"move_speed": move_speed,
		"class_power": class_power,
		"versatility": versatility,
		"health_regen": health_regen,
		"core": equipment_stats.get("core", {}).duplicate(true),
		"ratings": equipment_stats.get("ratings", {}).duplicate(true),
		"weapon_skill": weapon_skill,
	}

func _on_equipment_changed(_slot_id: String, _item_id: String) -> void:
	_apply_database_stats()
	_update_equipment_visual()
	stats_changed.emit(health, max_health, stamina, max_stamina)

func _try_use_published_purrian() -> void:
	if not is_instance_valid(KostkaDB) or KostkaDB.project.is_empty():
		return
	var models: Variant = KostkaDB.project.get("assets", {}).get("models", [])
	if not models is Array:
		return
	var selected: Dictionary = {}
	for raw_asset in models:
		if not raw_asset is Dictionary:
			continue
		var character: Dictionary = raw_asset.get("character", {})
		if str(raw_asset.get("id", "")) == "purrianin_baza":
			selected = raw_asset
			break
		if str(raw_asset.get("category", "")) == "character" and str(character.get("race_id", "")) == "purrianie" and str(character.get("part_type", "")) == "complete":
			selected = raw_asset
	if selected.is_empty():
		return
	var mesh: ArrayMesh = KostkaDB.build_voxel_mesh(selected)
	if mesh.get_surface_count() == 0:
		return
	var published_root := Node3D.new()
	published_root.name = "PublishedPurrianModel"
	published_root.rotation.y = PI
	add_child(published_root)
	var instance := MeshInstance3D.new()
	instance.name = str(selected.get("name", "Purrian"))
	instance.mesh = mesh
	published_root.add_child(instance)
	_visual.visible = false

func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.65
	shape_node.shape = shape
	shape_node.position.y = 0.88
	add_child(shape_node)

func _build_purrian_placeholder() -> void:
	_visual = PurrianBuilder.build_avatar({
		"name": "PurrianAvatar",
		"body_type": 1,
		"face_index": 3,
		"hair_index": 6,
		"show_chest": true,
		"show_sword": true,
		"show_shield": false,
	})
	add_child(_visual)
	_sword = _visual.get_node_or_null("Equipment/Sword") as Node3D
	_build_shaman_staff()
	_build_guardian_amulet()
	_wearables = Node3D.new()
	_wearables.name = "EquipmentWearables"
	add_child(_wearables)
	_update_class_visual()

func _build_shaman_staff() -> void:
	_staff = Node3D.new()
	_staff.name = "ShamanStaff"
	_staff.position = Vector3(-0.48, 1.0, 0.02)
	_staff.rotation_degrees = Vector3(0, 0, -12)
	add_child(_staff)
	var shaft := _equipment_box(Vector3(0.09, 1.65, 0.09), Color("#6f472d"))
	_staff.add_child(shaft)
	var focus := _equipment_box(Vector3(0.27, 0.27, 0.27), Color("#50c6af"))
	focus.position.y = 0.92
	focus.rotation_degrees = Vector3(0, 45, 45)
	_staff.add_child(focus)
	var cap := _equipment_box(Vector3(0.15, 0.22, 0.15), Color("#d6e7c6"))
	cap.position.y = 0.68
	_staff.add_child(cap)

func _build_guardian_amulet() -> void:
	_amulet_visual = Node3D.new()
	_amulet_visual.name = "GuardianAmulet"
	_amulet_visual.position = Vector3(0.0, 1.18, 0.41)
	add_child(_amulet_visual)
	for definition in [
		{"position": Vector3(-0.12, 0.18, 0.0), "size": Vector3(0.08, 0.18, 0.06)},
		{"position": Vector3(0.12, 0.18, 0.0), "size": Vector3(0.08, 0.18, 0.06)},
		{"position": Vector3(-0.07, 0.05, 0.0), "size": Vector3(0.08, 0.12, 0.06)},
		{"position": Vector3(0.07, 0.05, 0.0), "size": Vector3(0.08, 0.12, 0.06)},
	]:
		var cord := _equipment_box(definition.size, Color("#5b3524"))
		cord.position = definition.position
		_amulet_visual.add_child(cord)
	var frame := _equipment_box(Vector3(0.24, 0.24, 0.08), Color("#e5b84d"))
	frame.position.y = -0.08
	frame.rotation.z = PI * 0.25
	_amulet_visual.add_child(frame)
	var core := _equipment_box(Vector3(0.13, 0.13, 0.1), Color("#68e0a2"))
	core.position = Vector3(0.0, -0.08, 0.055)
	core.rotation.z = PI * 0.25
	_amulet_visual.add_child(core)
	_update_equipment_visual()

func _equipment_box(size: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	instance.material_override = material
	return instance

func _update_class_visual() -> void:
	_update_equipment_visual()

func _update_equipment_visual() -> void:
	var weapon_id := str(GameState.equipped.get("weapon", ""))
	var weapon: Dictionary = KostkaDB.get_entry("items", weapon_id) if is_instance_valid(KostkaDB) and not weapon_id.is_empty() else {}
	var is_staff := str(weapon.get("weapon_skill", "")) == "kostury"
	if is_instance_valid(_sword):
		_sword.visible = not weapon_id.is_empty() and not is_staff
	if is_instance_valid(_staff):
		_staff.visible = not weapon_id.is_empty() and is_staff
	if is_instance_valid(_amulet_visual):
		_amulet_visual.visible = str(GameState.equipped.get("amulet", "")) == "amulet_straznika_gaju"
	_rebuild_wearables()


func _rebuild_wearables() -> void:
	if not is_instance_valid(_wearables):
		return
	for child in _wearables.get_children():
		_wearables.remove_child(child)
		child.queue_free()
	var equipped := GameState.equipped
	if str(equipped.get("head", "")) == "kaptur_zwiadowcy_miry":
		_add_wearable_box("MiraHoodTop", Vector3(0.72, 0.18, 0.62), Vector3(0.0, 1.83, 0.0), Color("#546f5e"))
		_add_wearable_box("MiraHoodBack", Vector3(0.68, 0.46, 0.16), Vector3(0.0, 1.62, -0.3), Color("#435a4c"))
	if str(equipped.get("chest", "")) == "pancerz_kamiennego_zuka":
		_add_wearable_box("BeetleChest", Vector3(0.82, 0.56, 0.18), Vector3(0.0, 1.18, 0.27), Color("#536b75"))
		_add_wearable_box("BeetlePlate", Vector3(0.48, 0.2, 0.08), Vector3(0.0, 1.2, 0.39), Color("#84a0a2"))
	if str(equipped.get("hands", "")) == "karwasze_runicznego_szlaku":
		_add_wearable_box("LeftRunicBracer", Vector3(0.22, 0.28, 0.22), Vector3(-0.54, 1.08, 0.02), Color("#65b9ac"))
		_add_wearable_box("RightRunicBracer", Vector3(0.22, 0.28, 0.22), Vector3(0.54, 1.08, 0.02), Color("#65b9ac"))
	if str(equipped.get("legs", "")) == "nogawice_zielonego_szlaku":
		_add_wearable_box("GreenTrailBelt", Vector3(0.74, 0.16, 0.34), Vector3(0.0, 0.76, 0.0), Color("#557451"))
		_add_wearable_box("LeftGreenTrailLeg", Vector3(0.3, 0.5, 0.34), Vector3(-0.22, 0.52, 0.0), Color("#496745"))
		_add_wearable_box("RightGreenTrailLeg", Vector3(0.3, 0.5, 0.34), Vector3(0.22, 0.52, 0.0), Color("#496745"))
	if str(equipped.get("feet", "")) == "buty_purrianskiego_tropiciela":
		_add_wearable_box("LeftTrackerBoot", Vector3(0.32, 0.28, 0.48), Vector3(-0.22, 0.2, 0.1), Color("#61452f"))
		_add_wearable_box("RightTrackerBoot", Vector3(0.32, 0.28, 0.48), Vector3(0.22, 0.2, 0.1), Color("#61452f"))
	if str(equipped.get("off_hand", "")) == "totem_srebrnego_laka":
		_add_wearable_box("SilverTotemShaft", Vector3(0.12, 0.72, 0.12), Vector3(0.54, 0.92, 0.0), Color("#79573b"))
		_add_wearable_box("SilverTotemFocus", Vector3(0.3, 0.3, 0.16), Vector3(0.54, 1.28, 0.0), Color("#85c9b5"))
	var ring_count := int(not str(equipped.get("ring_1", "")).is_empty()) + int(not str(equipped.get("ring_2", "")).is_empty())
	if ring_count > 0:
		_add_wearable_box("TrailRing", Vector3(0.16 + ring_count * 0.04, 0.08, 0.16), Vector3(0.58, 0.93, 0.0), Color("#d4ad52"))


func _add_wearable_box(node_name: String, size: Vector3, position: Vector3, color: Color) -> void:
	var box := _equipment_box(size, color)
	box.name = node_name
	box.position = position
	_wearables.add_child(box)

func _build_camera() -> void:
	_camera_rig = Node3D.new()
	_camera_rig.name = "CameraRig"
	_camera_rig.top_level = true
	add_child(_camera_rig)
	_camera_pitch = Node3D.new()
	_camera_pitch.rotation.x = deg_to_rad(-14.0)
	_camera_rig.add_child(_camera_pitch)
	var arm := SpringArm3D.new()
	arm.spring_length = 6.2
	arm.margin = 0.18
	arm.collision_mask = 1
	_camera_pitch.add_child(arm)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 65.0
	camera.far = 90.0
	arm.add_child(camera)

func _animate_sword() -> void:
	if _sword == null:
		return
	var tween := create_tween()
	tween.tween_property(_sword, "rotation:z", deg_to_rad(-95.0), 0.11)
	tween.tween_property(_sword, "rotation:z", deg_to_rad(-14.0), 0.18)

func _animate_staff() -> void:
	if _staff == null:
		return
	var tween := create_tween()
	tween.tween_property(_staff, "rotation:z", deg_to_rad(28.0), 0.1)
	tween.tween_property(_staff, "rotation:z", deg_to_rad(-12.0), 0.2)


func _animate_current_weapon() -> void:
	if _current_weapon_skill() == "kostury":
		_animate_staff()
	elif not _current_weapon_skill().is_empty():
		_animate_sword()

func _animate_hurt() -> void:
	if _visual == null:
		return
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(1.08, 0.92, 1.08), 0.07)
	tween.tween_property(_visual, "scale", Vector3.ONE, 0.14)

func _animate_whirlwind() -> void:
	if _visual == null:
		return
	_visual.rotation.y = 0.0
	var tween := create_tween()
	tween.tween_property(_visual, "rotation:y", TAU, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _animate_battle_cry() -> void:
	if _visual == null:
		return
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(1.14, 1.14, 1.14), 0.12)
	tween.tween_property(_visual, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK)


func _animate_dodge_roll() -> void:
	if _visual == null:
		return
	_visual.rotation.x = 0.0
	var tween := create_tween()
	tween.tween_property(_visual, "rotation:x", TAU, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func():
		if is_instance_valid(_visual):
			_visual.rotation.x = 0.0
	)

func _animate_death() -> void:
	if _visual == null:
		return
	var tween := create_tween()
	tween.tween_property(_visual, "rotation:z", deg_to_rad(88.0), 0.35).set_trans(Tween.TRANS_BACK)

func _animate_movement(delta: float) -> void:
	if _visual == null or not _visual.visible:
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var moving := horizontal_speed > 0.35 and dodge_time <= 0.0 and not _climbing
	var phase := Time.get_ticks_msec() * (0.014 if _climbing else (0.012 if moving else 0.0035))
	_visual.position.y = lerpf(_visual.position.y, (0.01 if _climbing else (0.025 if moving else 0.012)) * sin(phase), minf(1.0, delta * 10.0))
	var swing := sin(phase) * (0.56 if _climbing else (0.48 if moving else 0.03))
	var body := _visual.get_node_or_null("Body")
	if body == null:
		return
	var left_leg := body.get_node_or_null("LeftLeg") as Node3D
	var right_leg := body.get_node_or_null("RightLeg") as Node3D
	var left_arm := body.get_node_or_null("LeftUpperArm") as Node3D
	var right_arm := body.get_node_or_null("RightUpperArm") as Node3D
	if _climbing:
		if left_leg: left_leg.rotation.x = -swing * 0.7
		if right_leg: right_leg.rotation.x = swing * 0.7
		if left_arm: left_arm.rotation.x = swing
		if right_arm: right_arm.rotation.x = -swing
	else:
		if left_leg: left_leg.rotation.x = swing
		if right_leg: right_leg.rotation.x = -swing
		if left_arm: left_arm.rotation.x = -swing * 0.72
		if right_arm: right_arm.rotation.x = swing * 0.72
