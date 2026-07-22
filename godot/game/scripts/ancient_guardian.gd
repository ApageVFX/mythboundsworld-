extends CharacterBody3D

const ThreatMarkerScript = preload("res://scripts/combat/threat_marker.gd")

const AncientGuardianVisual = preload("res://scripts/visuals/ancient_guardian_visual.gd")
const CombatBalance = preload("res://scripts/combat_balance.gd")

signal defeated(position: Vector3, loot_table: String, xp_reward: int)
signal health_changed(current: float, maximum: float)
signal phase_changed(phase: int)
signal attack_telegraphed(attack_id: String, position: Vector3, direction: Vector3, duration: float, size: float)

const ENEMY_ID := "pradawny_straznik"
const LOOT_TABLE_ID := "ancient_guardian_loot"
const DEFAULT_DROP_ITEM_ID := "rdzen_straznika"
const DEFAULT_XP_REWARD := 360
const PHASE_TWO_THRESHOLD := 0.55

const SLAM_ID := "runiczne_uderzenie"
const BEAM_ID := "promien_straznika"

enum CombatState { IDLE, CHASE, WINDUP_SLAM, WINDUP_BEAM, RECOVER, STUNNED, DEAD }

var max_health := 320.0
var health := 320.0
var enemy_level := 5
var xp_reward := DEFAULT_XP_REWARD
var move_speed := 1.55
var phase_two_move_speed := 2.05
var contact_damage := 13.0
var slam_damage := 22.0
var beam_damage := 27.0
var slam_radius := 2.2
var beam_length := 7.5
var beam_width := 1.25
var slam_windup := 0.78
var beam_windup := 0.62
var target: Node3D
var spawn_position := Vector3.ZERO

var _phase := 1
var _state := CombatState.IDLE
var _state_timer := 0.0
var _attack_cooldown := 0.0
var _contact_cooldown := 0.0
var _attack_sequence := 0
var _telegraph_position := Vector3.ZERO
var _telegraph_direction := Vector3.FORWARD
var _gravity := 9.8
var _visual: Node3D


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("dungeon_bosses")
	add_to_group("ancient_guardians")
	collision_layer = 4
	collision_mask = 1
	spawn_position = global_position
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_build_collision()
	_visual = AncientGuardianVisual.build(self)
	_apply_database_stats()
	ThreatMarkerScript.attach(self, 4.2)
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	if _state == CombatState.DEAD:
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.1
	_advance_combat(delta)
	move_and_slide()
	_update_visual_motion()


func take_damage(amount: float, attacker_position := Vector3.ZERO) -> void:
	if _state == CombatState.DEAD:
		return
	health = maxf(0.0, health - maxf(0.0, amount))
	var push := global_position - attacker_position
	push.y = 0.0
	if push.length_squared() > 0.001:
		velocity += push.normalized() * (0.7 if _phase >= 2 else 1.1)
	AncientGuardianVisual.pulse_hit(_visual)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		_die()
		return
	_update_phase()


func apply_stun(duration: float) -> void:
	if _state == CombatState.DEAD:
		return
	AncientGuardianVisual.clear_telegraphs(_visual)
	_state = CombatState.STUNNED
	var resistance := 0.5 if _phase >= 2 else 0.75
	_state_timer = maxf(_state_timer, maxf(0.0, duration) * resistance)


func get_enemy_id() -> String:
	return ENEMY_ID


func get_enemy_level() -> int:
	return enemy_level


func get_default_drops() -> Array[Dictionary]:
	return [{"item_id": DEFAULT_DROP_ITEM_ID, "count": 1}]


func get_phase() -> int:
	return _phase


func get_combat_state_name() -> String:
	return CombatState.keys()[_state].to_lower()


func get_combat_snapshot() -> Dictionary:
	return {
		"enemy_id": ENEMY_ID,
		"level": enemy_level,
		"phase": _phase,
		"state": get_combat_state_name(),
		"health": _stable_float(health),
		"max_health": _stable_float(max_health),
		"state_time": _stable_float(_state_timer),
		"attack_cooldown": _stable_float(_attack_cooldown),
		"attack_sequence": _attack_sequence,
		"active_telegraph": _active_telegraph_id(),
		"next_attack": _next_attack_id(),
	}


## Testy headless moga sterowac dokladnie ta sama maszyna stanow bez zaleznosci od FPS.
## Ruch fizyczny pozostaje w _physics_process, wiec ten krok nie przesuwa ciala.
func advance_combat_for_test(delta: float) -> void:
	_advance_combat(maxf(0.0, delta))


func _advance_combat(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_contact_cooldown = maxf(0.0, _contact_cooldown - delta)
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node3D
	match _state:
		CombatState.WINDUP_SLAM:
			_update_slam_windup(delta)
		CombatState.WINDUP_BEAM:
			_update_beam_windup(delta)
		CombatState.RECOVER:
			_update_recover(delta)
		CombatState.STUNNED:
			_update_stunned(delta)
		CombatState.DEAD:
			pass
		_:
			_update_hunt(delta)


func _update_hunt(delta: float) -> void:
	if not is_instance_valid(target):
		_state = CombatState.IDLE
		_return_to_spawn(delta)
		return
	var flat := _flat_offset_to(target)
	var distance := flat.length()
	if distance > 15.0:
		_state = CombatState.IDLE
		_return_to_spawn(delta)
		return
	_state = CombatState.CHASE
	if distance <= 8.0 and _attack_cooldown <= 0.0:
		if _next_attack_id() == BEAM_ID:
			_begin_beam(flat.normalized())
		else:
			_begin_slam(target.global_position)
		return
	if distance > 1.8:
		var direction := flat.normalized()
		var speed := phase_two_move_speed if _phase >= 2 else move_speed
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), delta * 5.0)
	else:
		_slow_horizontal(18.0 * delta)
		if _contact_cooldown <= 0.0 and target.has_method("take_damage"):
			_contact_cooldown = 1.35
			target.call("take_damage", contact_damage)


func _begin_slam(world_position: Vector3) -> void:
	_state = CombatState.WINDUP_SLAM
	_state_timer = slam_windup if _phase == 1 else slam_windup * 0.82
	_telegraph_position = Vector3(world_position.x, global_position.y, world_position.z)
	_telegraph_direction = Vector3.ZERO
	_attack_sequence += 1
	_slow_horizontal(99.0)
	AncientGuardianVisual.show_slam_telegraph(_visual, true, _telegraph_position, slam_radius)
	attack_telegraphed.emit(SLAM_ID, _telegraph_position, Vector3.ZERO, _state_timer, slam_radius)


func _begin_beam(direction: Vector3) -> void:
	_state = CombatState.WINDUP_BEAM
	_state_timer = beam_windup
	_telegraph_direction = Vector3(direction.x, 0.0, direction.z).normalized()
	if _telegraph_direction.length_squared() <= 0.001:
		_telegraph_direction = Vector3.FORWARD
	_telegraph_position = global_position
	_attack_sequence += 1
	_slow_horizontal(99.0)
	rotation.y = atan2(_telegraph_direction.x, _telegraph_direction.z)
	AncientGuardianVisual.show_beam_telegraph(_visual, true, _telegraph_position, _telegraph_direction, beam_length, beam_width)
	attack_telegraphed.emit(BEAM_ID, _telegraph_position, _telegraph_direction, _state_timer, beam_width)


func _update_slam_windup(delta: float) -> void:
	_slow_horizontal(25.0 * delta)
	_state_timer -= delta
	if _state_timer > 0.0:
		return
	AncientGuardianVisual.show_slam_telegraph(_visual, false)
	if is_instance_valid(target) and _flat_distance_to_point(target.global_position, _telegraph_position) <= slam_radius:
		if target.has_method("take_damage"):
			target.call("take_damage", slam_damage if _phase == 1 else slam_damage * 1.18)
	_begin_recovery()


func _update_beam_windup(delta: float) -> void:
	_slow_horizontal(25.0 * delta)
	_state_timer -= delta
	if _state_timer > 0.0:
		return
	AncientGuardianVisual.show_beam_telegraph(_visual, false)
	if is_instance_valid(target) and _point_inside_beam(target.global_position):
		if target.has_method("take_damage"):
			target.call("take_damage", beam_damage)
	_begin_recovery()


func _begin_recovery() -> void:
	_state = CombatState.RECOVER
	_state_timer = 0.55 if _phase >= 2 else 0.72
	_attack_cooldown = 0.8 if _phase >= 2 else 1.15


func _update_recover(delta: float) -> void:
	_slow_horizontal(13.0 * delta)
	_state_timer -= delta
	if _state_timer <= 0.0:
		_state = CombatState.CHASE


func _update_stunned(delta: float) -> void:
	_slow_horizontal(20.0 * delta)
	_state_timer -= delta
	if _state_timer <= 0.0:
		_state = CombatState.CHASE


func _update_phase() -> void:
	if _phase >= 2 or health / maxf(1.0, max_health) > PHASE_TWO_THRESHOLD:
		return
	_phase = 2
	_attack_sequence = 0
	_attack_cooldown = minf(_attack_cooldown, 0.35)
	AncientGuardianVisual.set_phase(_visual, _phase)
	phase_changed.emit(_phase)


func _die() -> void:
	_state = CombatState.DEAD
	velocity = Vector3.ZERO
	AncientGuardianVisual.clear_telegraphs(_visual)
	defeated.emit(global_position, LOOT_TABLE_ID, xp_reward)
	queue_free()


func _return_to_spawn(delta: float) -> void:
	var offset := spawn_position - global_position
	offset.y = 0.0
	if offset.length() > 0.8:
		var direction := offset.normalized()
		velocity.x = direction.x * move_speed * 0.65
		velocity.z = direction.z * move_speed * 0.65
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), delta * 4.0)
	else:
		_slow_horizontal(8.0 * delta)


func _flat_offset_to(node: Node3D) -> Vector3:
	var offset := node.global_position - global_position
	return Vector3(offset.x, 0.0, offset.z)


func _flat_distance_to_point(first: Vector3, second: Vector3) -> float:
	return Vector2(first.x - second.x, first.z - second.z).length()


func _point_inside_beam(point: Vector3) -> bool:
	var relative := point - _telegraph_position
	relative.y = 0.0
	var forward_distance := relative.dot(_telegraph_direction)
	if forward_distance < 0.0 or forward_distance > beam_length:
		return false
	var side_distance := (relative - _telegraph_direction * forward_distance).length()
	return side_distance <= beam_width * 0.5


func _slow_horizontal(amount: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, amount)
	velocity.z = move_toward(velocity.z, 0.0, amount)


func _active_telegraph_id() -> String:
	if _state == CombatState.WINDUP_SLAM:
		return SLAM_ID
	if _state == CombatState.WINDUP_BEAM:
		return BEAM_ID
	return ""


func _next_attack_id() -> String:
	if _phase < 2:
		return SLAM_ID
	return BEAM_ID if _attack_sequence % 2 == 0 else SLAM_ID


func _stable_float(value: float) -> float:
	return roundf(value * 1000.0) / 1000.0


func refresh_scaled_stats(player_level: int) -> void:
	_apply_database_stats(player_level, true)
	health_changed.emit(health, max_health)

func _apply_database_stats(player_level_override: int = -1, preserve_health_ratio: bool = false) -> void:
	var database := get_node_or_null("/root/KostkaDB")
	if not is_instance_valid(database) or not database.has_method("get_entry"):
		return
	var data: Dictionary = database.call("get_entry", "creatures", ENEMY_ID)
	if data.is_empty():
		return
	var previous_ratio := clampf(health / maxf(1.0, max_health), 0.0, 1.0)
	var resolved_player_level := player_level_override if player_level_override > 0 else _current_player_level()
	var scaled := CombatBalance.resolve_enemy_stats(data, resolved_player_level)
	enemy_level = int(scaled.get("level", data.get("level_min", 5)))
	max_health = maxf(1.0, float(scaled.get("health", data.get("health", max_health))))
	health = max_health * previous_ratio if preserve_health_ratio else max_health
	var damage_multiplier := float(scaled.get("damage_multiplier", 1.0))
	var authored_damage := maxf(1.0, float(data.get("damage", contact_damage)))
	contact_damage = maxf(1.0, authored_damage * damage_multiplier)
	slam_damage = maxf(contact_damage, float(data.get("slam_damage", authored_damage * 1.25)) * damage_multiplier)
	beam_damage = maxf(slam_damage, float(data.get("beam_damage", authored_damage * 1.5)) * damage_multiplier)
	xp_reward = maxi(0, int(scaled.get("xp_reward", data.get("xp_reward", DEFAULT_XP_REWARD))))

func _current_player_level() -> int:
	var game_state := get_node_or_null("/root/GameState")
	return maxi(1, int(game_state.get("level"))) if is_instance_valid(game_state) else 1


func _update_visual_motion() -> void:
	if not is_instance_valid(_visual):
		return
	var speed := 0.0075 if _phase >= 2 else 0.005
	_visual.position.y = AncientGuardianVisual.VOXEL_SIZE * 0.5 + sin(Time.get_ticks_msec() * speed + get_instance_id()) * 0.018


func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.78
	shape.height = 2.35
	shape_node.shape = shape
	shape_node.position.y = 1.18
	add_child(shape_node)
