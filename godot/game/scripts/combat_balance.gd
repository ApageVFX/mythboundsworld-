class_name MythboundsCombatBalance
extends RefCounted

const DEFAULT_HEALTH_GROWTH := 0.18
const DEFAULT_DAMAGE_GROWTH := 0.10
const DEFAULT_XP_GROWTH := 0.12


static func resolve_enemy_stats(creature: Dictionary, player_level: int) -> Dictionary:
	if creature.is_empty():
		return {}
	var minimum_level := maxi(1, int(creature.get("level_min", 1)))
	var maximum_level := maxi(minimum_level, int(creature.get("level_max", minimum_level)))
	var enemy_level := clampi(maxi(1, player_level), minimum_level, maximum_level)
	var level_steps := enemy_level - minimum_level
	var health_growth := maxf(0.0, float(creature.get("health_growth", DEFAULT_HEALTH_GROWTH)))
	var damage_growth := maxf(0.0, float(creature.get("damage_growth", DEFAULT_DAMAGE_GROWTH)))
	var xp_growth := maxf(0.0, float(creature.get("xp_growth", DEFAULT_XP_GROWTH)))
	var health_multiplier := pow(1.0 + health_growth, level_steps)
	var damage_multiplier := pow(1.0 + damage_growth, level_steps)
	var xp_multiplier := pow(1.0 + xp_growth, level_steps)
	return {
		"level": enemy_level,
		"minimum_level": minimum_level,
		"maximum_level": maximum_level,
		"level_steps": level_steps,
		"health": _stable(maxf(1.0, float(creature.get("health", 1.0))) * health_multiplier),
		"damage": _stable(maxf(1.0, float(creature.get("damage", 1.0))) * damage_multiplier),
		"xp_reward": maxi(0, int(round(float(creature.get("xp_reward", 0)) * xp_multiplier))),
		"health_multiplier": health_multiplier,
		"damage_multiplier": damage_multiplier,
		"xp_multiplier": xp_multiplier,
	}


static func estimate_basic_attack_ttk(enemy_health: float, hit_damage: float, attack_interval: float) -> Dictionary:
	var safe_damage := maxf(0.001, hit_damage)
	var safe_interval := maxf(0.001, attack_interval)
	var hits := maxi(1, int(ceil(maxf(0.0, enemy_health) / safe_damage)))
	return {
		"hits": hits,
		"seconds_from_first_hit": _stable(float(maxi(0, hits - 1)) * safe_interval),
		"action_window_seconds": _stable(float(hits) * safe_interval),
		"damage_per_second": _stable(safe_damage / safe_interval),
	}


static func _stable(value: float) -> float:
	return roundf(value * 1000.0) / 1000.0
