extends CharacterBody3D

const ThreatMarkerScript = preload("res://scripts/combat/threat_marker.gd")

const StoneBeetleVisual = preload("res://scripts/visuals/stone_beetle_visual.gd")
const CombatBalance = preload("res://scripts/combat_balance.gd")

signal defeated(position: Vector3, loot_table: String, xp_reward: int)
signal charge_telegraphed(direction: Vector3, duration: float)

const ENEMY_ID := "kamienny_zuk"
const LOOT_TABLE_ID := "stone_beetle_loot"
const DEFAULT_DROP_ITEM_ID := "ruda_zlota"

enum CombatState { IDLE, CHASE, WINDUP, CHARGE, RECOVER, STUNNED }

var max_health := 82.0
var health := 82.0
var enemy_level := 2
var xp_reward := 55
var move_speed := 1.8
var charge_speed := 7.2
var damage := 12.0
var charge_damage := 19.0
var charge_windup := 0.62
var target: Node3D
var spawn_position := Vector3.ZERO

var _state := CombatState.IDLE
var _state_timer := 0.0
var _attack_timer := 0.0
var _charge_cooldown := 0.7
var _charge_direction := Vector3.FORWARD
var _charge_hit_done := false
var _gravity := 9.8
var _visual: Node3D

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("stone_beetles")
	collision_layer = 4
	collision_mask = 1
	spawn_position = global_position
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_build_collision()
	_visual = StoneBeetleVisual.build(self)
	_apply_database_stats()
	ThreatMarkerScript.attach(self, 1.6)

func _physics_process(delta: float) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_charge_cooldown = maxf(0.0, _charge_cooldown - delta)
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node3D
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.1
	match _state:
		CombatState.WINDUP:
			_update_windup(delta)
		CombatState.CHARGE:
			_update_charge(delta)
		CombatState.RECOVER:
			_update_recover(delta)
		CombatState.STUNNED:
			_update_stunned(delta)
		_:
			_update_hunt(delta)
	move_and_slide()
	_update_visual_motion()

func take_damage(amount: float, attacker_position := Vector3.ZERO) -> void:
	health -= maxf(0.0, amount)
	var push := global_position - attacker_position
	push.y = 0.0
	if push.length_squared() > 0.001:
		velocity += push.normalized() * 2.0
	StoneBeetleVisual.pulse_attack(_visual)
	if health <= 0.0:
		StoneBeetleVisual.set_charge_telegraph(_visual, false)
		defeated.emit(global_position, LOOT_TABLE_ID, xp_reward)
		queue_free()

func apply_stun(duration: float) -> void:
	_state = CombatState.STUNNED
	_state_timer = maxf(_state_timer, maxf(0.0, duration))
	StoneBeetleVisual.set_charge_telegraph(_visual, false)

func get_enemy_id() -> String:
	return ENEMY_ID

func get_enemy_level() -> int:
	return enemy_level

func get_combat_state_name() -> String:
	return CombatState.keys()[_state].to_lower()

func get_default_drops() -> Array[Dictionary]:
	return [{"item_id": DEFAULT_DROP_ITEM_ID, "count": 1}]

func is_charge_telegraph_active() -> bool:
	return _state == CombatState.WINDUP

func _update_hunt(delta: float) -> void:
	if not is_instance_valid(target):
		_state = CombatState.IDLE
		_return_to_spawn(delta)
		return
	var flat := _flat_offset_to(target)
	var distance := flat.length()
	if distance > 13.0:
		_state = CombatState.IDLE
		_return_to_spawn(delta)
		return
	_state = CombatState.CHASE
	if distance >= 2.8 and distance <= 8.5 and _charge_cooldown <= 0.0:
		_begin_charge_windup(flat.normalized())
		return
	if distance > 1.55:
		var direction := flat.normalized()
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), delta * 6.0)
	else:
		_slow_horizontal(18.0 * delta)
		if _attack_timer <= 0.0 and target.has_method("take_damage"):
			_attack_timer = 1.4
			target.call("take_damage", damage)
			StoneBeetleVisual.pulse_attack(_visual)

func _begin_charge_windup(direction: Vector3) -> void:
	_state = CombatState.WINDUP
	_state_timer = charge_windup
	_charge_direction = direction
	_charge_hit_done = false
	_slow_horizontal(99.0)
	rotation.y = atan2(direction.x, direction.z)
	StoneBeetleVisual.set_charge_telegraph(_visual, true, direction)
	charge_telegraphed.emit(direction, charge_windup)

func _update_windup(delta: float) -> void:
	_slow_horizontal(26.0 * delta)
	_state_timer -= delta
	if _state_timer > 0.0:
		return
	_state = CombatState.CHARGE
	_state_timer = 0.58
	StoneBeetleVisual.set_charge_telegraph(_visual, false)

func _update_charge(delta: float) -> void:
	velocity.x = _charge_direction.x * charge_speed
	velocity.z = _charge_direction.z * charge_speed
	_state_timer -= delta
	if not _charge_hit_done and is_instance_valid(target) and _flat_offset_to(target).length() <= 1.35:
		if target.has_method("take_damage"):
			target.call("take_damage", charge_damage)
		_charge_hit_done = true
		StoneBeetleVisual.pulse_attack(_visual)
	if _state_timer <= 0.0:
		_state = CombatState.RECOVER
		_state_timer = 0.7
		_charge_cooldown = 3.2

func _update_recover(delta: float) -> void:
	_slow_horizontal(11.0 * delta)
	_state_timer -= delta
	if _state_timer <= 0.0:
		_state = CombatState.CHASE

func _update_stunned(delta: float) -> void:
	_slow_horizontal(20.0 * delta)
	_state_timer -= delta
	if _state_timer <= 0.0:
		_state = CombatState.CHASE

func _return_to_spawn(delta: float) -> void:
	var offset := spawn_position - global_position
	offset.y = 0.0
	if offset.length() > 0.7:
		var direction := offset.normalized()
		velocity.x = direction.x * move_speed * 0.65
		velocity.z = direction.z * move_speed * 0.65
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), delta * 4.0)
	else:
		_slow_horizontal(8.0 * delta)

func _flat_offset_to(node: Node3D) -> Vector3:
	var offset := node.global_position - global_position
	return Vector3(offset.x, 0.0, offset.z)

func _slow_horizontal(amount: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, amount)
	velocity.z = move_toward(velocity.z, 0.0, amount)

func _update_visual_motion() -> void:
	if not is_instance_valid(_visual):
		return
	var bob_speed := 0.012 if _state == CombatState.CHARGE else 0.006
	var bob_height := 0.035 if _state == CombatState.CHARGE else 0.018
	_visual.position.y = VOXEL_BASE_Y + sin(Time.get_ticks_msec() * bob_speed + get_instance_id()) * bob_height

const VOXEL_BASE_Y := 0.065

func refresh_scaled_stats(player_level: int) -> void:
	_apply_database_stats(player_level, true)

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
	enemy_level = int(scaled.get("level", data.get("level_min", 2)))
	max_health = maxf(1.0, float(scaled.get("health", data.get("health", max_health))))
	health = max_health * previous_ratio if preserve_health_ratio else max_health
	var damage_multiplier := float(scaled.get("damage_multiplier", 1.0))
	var authored_damage := maxf(1.0, float(data.get("damage", damage)))
	damage = maxf(1.0, authored_damage * damage_multiplier)
	charge_damage = maxf(damage, float(data.get("charge_damage", authored_damage * 1.35)) * damage_multiplier)
	xp_reward = maxi(0, int(scaled.get("xp_reward", data.get("xp_reward", xp_reward))))

func _current_player_level() -> int:
	var game_state := get_node_or_null("/root/GameState")
	return maxi(1, int(game_state.get("level"))) if is_instance_valid(game_state) else 1

func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.66
	shape.height = 1.15
	shape_node.shape = shape
	shape_node.position.y = 0.58
	add_child(shape_node)
