class_name MythboundsPatrolEnemy
extends CharacterBody3D

const ThreatMarkerScript = preload("res://scripts/combat/threat_marker.gd")

const PatrolVisual := preload("res://scripts/encounters/patrol_enemy_visual.gd")

signal defeated(position: Vector3, loot_table: String, xp_reward: int)
signal ability_used(member_id: String, class_id: String, ability_id: String, target_position: Vector3)
signal retreated(member_id: String)

const ENEMY_ID := "wandering_class_patrol"

var stable_id := "patrol_member"
var class_id := "warrior"
var patrol_role := "leader"
var tactical_role := "vanguard"
var patrol_group_id := "rest_patrol"
var member_index := 0
var max_health := 82.0
var health := 82.0
var damage := 10.0
var xp_reward := 40
var move_speed := 2.45
var attack_range := 1.65
var attack_interval := 1.35
var target: Node3D
var encounter_anchor := Vector3.ZERO
var formation_offset := Vector3.ZERO
var ability_loadout := PackedStringArray()
var tactical_mode := "forming"

var _attack_timer := 0.0
var _support_timer := 1.5
var _ability_timer := 0.8
var _ability_use_count := 0
var _stun_timer := 0.0
var _damage_reduction_timer := 0.0
var _retreat_timer := 0.0
var _retreat_destination := Vector3.ZERO
var _retreat_completed := false
var _gravity := 9.8
var _visual: Node3D


func configure(data: Dictionary) -> void:
	stable_id = str(data.get("stable_id", stable_id))
	class_id = str(data.get("class_id", class_id)).to_lower()
	patrol_role = str(data.get("role", patrol_role)).to_lower()
	var next_tactical_role := str(data.get("tactical_role", _default_tactical_role(class_id))).strip_edges().to_lower()
	tactical_role = _default_tactical_role(class_id) if next_tactical_role.is_empty() else next_tactical_role
	patrol_group_id = str(data.get("group_id", patrol_group_id))
	member_index = maxi(0, int(data.get("member_index", member_index)))
	formation_offset = data.get("formation_offset", formation_offset)
	ability_loadout = _normalize_ability_loadout(data.get("ability_loadout", ability_loadout))
	if ability_loadout.is_empty():
		ability_loadout = _default_ability_loadout(class_id)
	_ability_timer = 0.65 + float(member_index) * 0.35
	_apply_role_stats()
	ThreatMarkerScript.attach(self, 2.5)


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("rest_encounter_enemy")
	add_to_group("class_patrol_enemy")
	collision_layer = 4
	collision_mask = 1
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	if encounter_anchor == Vector3.ZERO:
		encounter_anchor = global_position - formation_offset
	_apply_role_stats()
	_build_collision()
	_visual = PatrolVisual.build(self, class_id, tactical_role, member_index)


func _physics_process(delta: float) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_support_timer = maxf(0.0, _support_timer - delta)
	_ability_timer = maxf(0.0, _ability_timer - delta)
	_stun_timer = maxf(0.0, _stun_timer - delta)
	_damage_reduction_timer = maxf(0.0, _damage_reduction_timer - delta)
	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node3D
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.1
	if tactical_mode == "retreat":
		_update_retreat(delta)
	elif _stun_timer > 0.0:
		_slow_horizontal(18.0 * delta)
	elif class_id == "shaman" and _try_support_ally():
		_slow_horizontal(12.0 * delta)
	else:
		_update_combat(delta)
	move_and_slide()
	if is_instance_valid(_visual):
		_visual.position.y = sin(Time.get_ticks_msec() * 0.006 + member_index * 2.0) * 0.025


func take_damage(amount: float, attacker_position: Vector3 = Vector3.ZERO) -> void:
	var received := maxf(0.0, amount) * (0.55 if _damage_reduction_timer > 0.0 else 1.0)
	health -= received
	var push := global_position - attacker_position
	push.y = 0.0
	if push.length_squared() > 0.001:
		velocity += push.normalized() * 2.2
	PatrolVisual.pulse(_visual)
	if health <= 0.0:
		defeated.emit(global_position, "", xp_reward)
		queue_free()


func apply_stun(duration: float) -> void:
	_stun_timer = maxf(_stun_timer, maxf(0.0, duration))


func set_encounter_anchor(value: Vector3) -> void:
	encounter_anchor = value


func set_shared_target(value: Node3D) -> void:
	target = value


func set_tactical_order(next_mode: String, retreat_destination: Vector3 = Vector3.ZERO, retreat_timeout: float = 8.0) -> void:
	if next_mode not in ["forming", "engage", "retreat", "resolved"]:
		return
	tactical_mode = next_mode
	if tactical_mode == "retreat":
		_retreat_destination = retreat_destination
		_retreat_timer = maxf(_retreat_timer, maxf(1.0, retreat_timeout))


func complete_retreat() -> void:
	if _retreat_completed:
		return
	_retreat_completed = true
	retreated.emit(stable_id)
	queue_free()


func get_enemy_id() -> String:
	return ENEMY_ID


func get_enemy_level() -> int:
	return maxi(1, int(get_node_or_null("/root/GameState").get("level"))) if is_instance_valid(get_node_or_null("/root/GameState")) else 1


func get_default_drops() -> Array[Dictionary]:
	return [{"item_id": "material_lniany", "count": 1}] if patrol_role == "leader" else []


func refresh_scaled_stats(player_level: int) -> void:
	var ratio := clampf(health / maxf(1.0, max_health), 0.0, 1.0)
	_apply_role_stats()
	var level_step := maxi(0, player_level - 1)
	max_health *= pow(1.10, level_step)
	damage *= pow(1.07, level_step)
	health = max_health * ratio


func get_runtime_snapshot() -> Dictionary:
	return {
		"stable_id": stable_id,
		"class_id": class_id,
		"role": patrol_role,
		"tactical_role": tactical_role,
		"tactical_mode": tactical_mode,
		"ability_loadout": ability_loadout,
		"group_id": patrol_group_id,
		"member_index": member_index,
		"health": health,
		"max_health": max_health,
		"damage": damage,
		"attack_range": attack_range,
		"ability_cooldown": _ability_timer,
		"damage_reduction_active": _damage_reduction_timer > 0.0,
		"draw_groups": int(_visual.get_meta("draw_group_count", 0)) if is_instance_valid(_visual) else 0,
	}


func _update_combat(delta: float) -> void:
	if not is_instance_valid(target):
		_return_to_formation(delta)
		return
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	var leash_distance := global_position.distance_to(encounter_anchor + formation_offset)
	if distance > 13.0 or leash_distance > 19.0:
		_return_to_formation(delta)
		return
	if try_tactical_ability(distance):
		_slow_horizontal(14.0 * delta)
		return
	if class_id in ["hunter", "shaman", "mage"]:
		_update_ranged(to_target, distance, delta)
	else:
		_update_melee(to_target, distance, delta)


func _update_melee(offset: Vector3, distance: float, delta: float) -> void:
	if distance > attack_range:
		_move_in_direction(offset.normalized(), move_speed, delta)
	else:
		_slow_horizontal(18.0 * delta)
		_try_attack()


func _update_ranged(offset: Vector3, distance: float, delta: float) -> void:
	var preferred_min := 3.8 if tactical_role == "skirmisher" else 4.6
	if distance > attack_range:
		_move_in_direction(offset.normalized(), move_speed * 0.92, delta)
	elif distance < preferred_min:
		_move_in_direction(-offset.normalized(), move_speed * 0.72, delta)
	else:
		_slow_horizontal(14.0 * delta)
		rotation.y = lerp_angle(rotation.y, atan2(offset.x, offset.z), delta * 7.0)
		_try_attack()


func _try_attack() -> void:
	if _attack_timer > 0.0 or not is_instance_valid(target) or not target.has_method("take_damage"):
		return
	_attack_timer = attack_interval
	target.call("take_damage", damage)
	PatrolVisual.pulse(_visual, Color("ef7f63") if class_id == "hunter" else Color("72cce8"))


func try_tactical_ability(distance: float) -> bool:
	if _ability_timer > 0.0 or not is_instance_valid(target):
		return false
	match class_id:
		"warrior":
			if "shield_wall" in ability_loadout and health / maxf(1.0, max_health) <= 0.58:
				_damage_reduction_timer = 3.2
				_ability_timer = 7.0
				_emit_ability("shield_wall", global_position, Color("f2d16d"))
				return true
			if "power_strike" in ability_loadout and distance <= attack_range + 0.25:
				_deal_ability_damage("power_strike", 1.65, 4.8, Color("ef9b63"))
				return true
		"hunter":
			if "quick_volley" in ability_loadout and _ability_use_count % 2 == 1 and distance <= attack_range:
				_deal_ability_damage("quick_volley", 1.40, 4.2, Color("f0c66f"))
				return true
			if "pinning_shot" in ability_loadout and distance <= attack_range:
				_deal_ability_damage("pinning_shot", 1.25, 5.2, Color("8bd36f"))
				if target.has_method("apply_stun"):
					target.call("apply_stun", 0.35)
				return true
		"mage":
			if "frost_nova" in ability_loadout and distance <= 3.0:
				_deal_ability_damage("frost_nova", 0.85, 6.5, Color("8adfff"))
				if target.has_method("apply_stun"):
					target.call("apply_stun", 0.55)
				return true
			if "arc_burst" in ability_loadout and distance <= attack_range:
				_deal_ability_damage("arc_burst", 1.45, 5.8, Color("a990ff"))
				return true
	return false


func _deal_ability_damage(ability_id: String, multiplier: float, cooldown: float, color: Color) -> void:
	if not is_instance_valid(target) or not target.has_method("take_damage"):
		return
	target.call("take_damage", damage * multiplier)
	_ability_timer = cooldown
	_ability_use_count += 1
	_emit_ability(ability_id, target.global_position, color)


func _emit_ability(ability_id: String, target_position: Vector3, color: Color) -> void:
	PatrolVisual.pulse(_visual, color)
	ability_used.emit(stable_id, class_id, ability_id, target_position)


func _try_support_ally() -> bool:
	if _support_timer > 0.0 or not is_inside_tree():
		return false
	var best: MythboundsPatrolEnemy
	var lowest_ratio := 0.72
	for value in get_tree().get_nodes_in_group("class_patrol_enemy"):
		var ally := value as MythboundsPatrolEnemy
		if not is_instance_valid(ally) or ally == self or ally.patrol_group_id != patrol_group_id:
			continue
		var ratio := ally.health / maxf(1.0, ally.max_health)
		if ratio < lowest_ratio and global_position.distance_to(ally.global_position) <= 7.0:
			best = ally
			lowest_ratio = ratio
	if not is_instance_valid(best):
		return false
	_support_timer = 4.5
	best.health = minf(best.max_health, best.health + 14.0)
	PatrolVisual.pulse(_visual, Color("70e0b0"))
	if "mending_wave" in ability_loadout:
		ability_used.emit(stable_id, class_id, "mending_wave", best.global_position)
	return true


func _update_retreat(delta: float) -> void:
	_retreat_timer = maxf(0.0, _retreat_timer - delta)
	var offset := _retreat_destination - global_position
	offset.y = 0.0
	if offset.length() <= 0.9 or _retreat_timer <= 0.0:
		complete_retreat()
		return
	_move_in_direction(offset.normalized(), move_speed * 1.18, delta)


func _return_to_formation(delta: float) -> void:
	var destination := encounter_anchor + formation_offset
	var offset := destination - global_position
	offset.y = 0.0
	if offset.length() > 0.7:
		_move_in_direction(offset.normalized(), move_speed * 0.65, delta)
	else:
		_slow_horizontal(10.0 * delta)


func _move_in_direction(direction: Vector3, speed: float, delta: float) -> void:
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), delta * 7.0)


func _slow_horizontal(amount: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, amount)
	velocity.z = move_toward(velocity.z, 0.0, amount)


func _apply_role_stats() -> void:
	match class_id:
		"hunter":
			max_health = 58.0
			damage = 9.0
			attack_range = 6.4
			attack_interval = 1.55
			xp_reward = 38
		"shaman":
			max_health = 64.0
			damage = 7.0
			attack_range = 5.6
			attack_interval = 1.75
			xp_reward = 42
		"mage":
			max_health = 54.0
			damage = 12.0
			attack_range = 5.9
			attack_interval = 1.85
			xp_reward = 44
		_:
			max_health = 86.0
			damage = 11.0
			attack_range = 1.7
			attack_interval = 1.35
			xp_reward = 46
	health = clampf(health, 0.0, max_health) if health > 0.0 else max_health


func _default_tactical_role(value: String) -> String:
	match value:
		"hunter":
			return "skirmisher"
		"mage":
			return "artillery"
		"shaman":
			return "support"
		_:
			return "vanguard"


func _default_ability_loadout(value: String) -> PackedStringArray:
	match value:
		"hunter":
			return PackedStringArray(["pinning_shot", "quick_volley"])
		"mage":
			return PackedStringArray(["arc_burst", "frost_nova"])
		"shaman":
			return PackedStringArray(["mending_wave", "spirit_bolt"])
		_:
			return PackedStringArray(["shield_wall", "power_strike"])


func _normalize_ability_loadout(value: Variant) -> PackedStringArray:
	var result := PackedStringArray()
	var tokens: PackedStringArray
	if value is PackedStringArray:
		tokens = value
	elif value is Array:
		for entry in value:
			tokens.append(str(entry))
	else:
		tokens = str(value).replace("|", ",").split(",", false)
	for token in tokens:
		var ability_id := str(token).strip_edges().to_lower()
		if not ability_id.is_empty() and ability_id not in result:
			result.append(ability_id)
	return result


func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.72
	shape_node.shape = shape
	shape_node.position.y = 0.88
	add_child(shape_node)
