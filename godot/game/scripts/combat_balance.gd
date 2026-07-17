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


const THREAT_GRAY := "gray"
const THREAT_GREEN := "green"
const THREAT_YELLOW := "yellow"
const THREAT_ORANGE := "orange"
const THREAT_RED := "red"
const THREAT_BLUE := "blue"

const ORANGE_PENALTY := 0.55
const RED_PENALTY := 0.10
const ORANGE_FULL_RECOVERY_COMBO := 30
const RED_CAP_COMBO := 60
const RED_DAMAGE_CAP := 0.75


static func threat_color(player_level: int, enemy_level: int) -> String:
	var diff := enemy_level - player_level
	if diff >= 5:
		return THREAT_RED
	if diff >= 3:
		return THREAT_ORANGE
	if diff >= -2:
		return THREAT_YELLOW
	if diff >= -4:
		return THREAT_GREEN
	return THREAT_GRAY


static func threat_color_hex(color_id: String) -> String:
	match color_id:
		THREAT_GRAY: return "#9aa0a6"
		THREAT_GREEN: return "#6ccb5f"
		THREAT_YELLOW: return "#ffd75e"
		THREAT_ORANGE: return "#ff9d3b"
		THREAT_RED: return "#ff5a52"
		THREAT_BLUE: return "#6fb7ff"
	return "#ffffff"


static func threat_penalty(color_id: String) -> float:
	match color_id:
		THREAT_ORANGE: return ORANGE_PENALTY
		THREAT_RED: return RED_PENALTY
	return 1.0


static func combo_window_seconds(combo: int) -> float:
	if combo >= 50:
		return 1.5
	if combo >= 20:
		return 1.8
	return 2.2


static func combo_break_multiplier(color_id: String, combo: int) -> float:
	match color_id:
		THREAT_ORANGE:
			var t := clampf(float(combo) / float(ORANGE_FULL_RECOVERY_COMBO), 0.0, 1.0)
			return lerpf(1.0, 1.0 / ORANGE_PENALTY, t)
		THREAT_RED:
			var t := clampf(float(combo) / float(RED_CAP_COMBO), 0.0, 1.0)
			return lerpf(1.0, RED_DAMAGE_CAP / RED_PENALTY, t)
	return 1.0


static func effective_damage_multiplier(color_id: String, combo: int) -> float:
	return threat_penalty(color_id) * combo_break_multiplier(color_id, combo)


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
