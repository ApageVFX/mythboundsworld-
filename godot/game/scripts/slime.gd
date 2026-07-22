extends CharacterBody3D

const ThreatMarkerScript = preload("res://scripts/combat/threat_marker.gd")

const SlimeVisual = preload("res://scripts/visuals/forest_slime_visual.gd")
const CombatBalance = preload("res://scripts/combat_balance.gd")

const ENEMY_ID := "lesny_slime"
const LOOT_TABLE_ID := "slime_loot"

signal defeated(position: Vector3, loot_table: String, xp_reward: int)

var max_health := 45.0
var health := 45.0
var enemy_level := 1
var xp_reward := 35
var move_speed := 2.5
var damage := 9.0
var attack_timer := 0.0
var stun_timer := 0.0
var target: Node3D
var spawn_position := Vector3.ZERO
var _gravity := 9.8
var _visual: Node3D

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	spawn_position = global_position
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_build_collision()
	_build_visual()
	_apply_database_stats()
	ThreatMarkerScript.attach(self, 1.35)

func _physics_process(delta: float) -> void:
	attack_timer = maxf(0.0, attack_timer - delta)
	stun_timer = maxf(0.0, stun_timer - delta)
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player")
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.1
	if stun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
	elif is_instance_valid(target):
		var offset := target.global_position - global_position
		var flat := Vector3(offset.x, 0.0, offset.z)
		if flat.length() <= 11.0 and flat.length() > 1.45:
			var direction := flat.normalized()
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
			rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), delta * 8.0)
		elif flat.length() <= 1.65:
			velocity.x = 0.0
			velocity.z = 0.0
			if attack_timer <= 0.0 and target.has_method("take_damage"):
				attack_timer = 1.15
				target.take_damage(damage)
		else:
			_return_to_spawn()
	move_and_slide()
	if _visual != null:
		_visual.position.y = 0.04 + sin(Time.get_ticks_msec() * 0.006 + get_instance_id()) * 0.045

func take_damage(amount: float, attacker_position := Vector3.ZERO) -> void:
	health -= maxf(0.0, amount)
	var push := (global_position - attacker_position).normalized()
	velocity += Vector3(push.x, 0.18, push.z) * 3.2
	_flash()
	if health <= 0.0:
		defeated.emit(global_position, LOOT_TABLE_ID, xp_reward)
		queue_free()

func get_enemy_id() -> String:
	return ENEMY_ID

func get_enemy_level() -> int:
	return enemy_level

func apply_stun(duration: float) -> void:
	stun_timer = maxf(stun_timer, maxf(0.0, duration))

func _return_to_spawn() -> void:
	var offset := spawn_position - global_position
	if offset.length() > 0.6:
		var direction := Vector3(offset.x, 0.0, offset.z).normalized()
		velocity.x = direction.x * move_speed * 0.65
		velocity.z = direction.z * move_speed * 0.65
	else:
		velocity.x = move_toward(velocity.x, 0.0, 0.2)
		velocity.z = move_toward(velocity.z, 0.0, 0.2)

func refresh_scaled_stats(player_level: int) -> void:
	_apply_database_stats(player_level, true)

func _apply_database_stats(player_level_override: int = -1, preserve_health_ratio: bool = false) -> void:
	if not is_instance_valid(KostkaDB):
		return
	var data: Dictionary = KostkaDB.get_entry("creatures", ENEMY_ID)
	if data.is_empty():
		return
	var previous_ratio := clampf(health / maxf(1.0, max_health), 0.0, 1.0)
	var resolved_player_level := player_level_override if player_level_override > 0 else _current_player_level()
	var scaled := CombatBalance.resolve_enemy_stats(data, resolved_player_level)
	enemy_level = int(scaled.get("level", data.get("level_min", 1)))
	max_health = maxf(1.0, float(scaled.get("health", data.get("health", max_health))))
	health = max_health * previous_ratio if preserve_health_ratio else max_health
	damage = maxf(1.0, float(scaled.get("damage", data.get("damage", damage))))
	xp_reward = maxi(0, int(scaled.get("xp_reward", data.get("xp_reward", xp_reward))))

func _current_player_level() -> int:
	var game_state := get_node_or_null("/root/GameState")
	return maxi(1, int(game_state.get("level"))) if is_instance_valid(game_state) else 1

func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.58
	shape_node.shape = shape
	shape_node.position.y = 0.55
	add_child(shape_node)

func _build_visual() -> void:
	_visual = SlimeVisual.build(self)

func _flash() -> void:
	if _visual == null:
		return
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(1.18, 0.82, 1.18), 0.07)
	tween.tween_property(_visual, "scale", Vector3.ONE, 0.13)
