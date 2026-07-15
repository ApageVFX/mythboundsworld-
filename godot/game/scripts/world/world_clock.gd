class_name WorldClock
extends Node

signal time_changed(snapshot: Dictionary)
signal phase_changed(phase_id: String)

const DATA_VERSION := 1
const MINUTES_PER_DAY := 24 * 60
const DEFAULT_START_MINUTE := 8 * 60

@export var game_minutes_per_real_second := 4.0

var day := 1
var minute_of_day := float(DEFAULT_START_MINUTE)
var speed_multiplier := 1.0
var _last_emitted_minute := -1
var _last_phase := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_emit_if_changed(true)


func _process(delta: float) -> void:
	advance(delta)


func advance(real_seconds: float) -> void:
	if real_seconds <= 0.0 or game_minutes_per_real_second <= 0.0 or speed_multiplier <= 0.0:
		return
	advance_game_minutes(real_seconds * game_minutes_per_real_second * speed_multiplier)


func advance_game_minutes(minutes: float) -> void:
	if minutes <= 0.0:
		return
	minute_of_day += minutes
	while minute_of_day >= MINUTES_PER_DAY:
		minute_of_day -= MINUTES_PER_DAY
		day += 1
	_emit_if_changed()


func set_resting(active: bool, multiplier: float = 5.0) -> void:
	speed_multiplier = maxf(1.0, multiplier) if active else 1.0
	_emit_if_changed(true)


func is_resting() -> bool:
	return speed_multiplier > 1.0


func is_night() -> bool:
	var hour := int(minute_of_day) / 60
	return hour >= 21 or hour < 6


func minutes_until_dawn() -> float:
	var dawn := 6.0 * 60.0
	if minute_of_day < dawn:
		return dawn - minute_of_day
	return float(MINUTES_PER_DAY) - minute_of_day + dawn


func get_phase() -> String:
	var hour := int(minute_of_day) / 60
	if hour >= 5 and hour < 8:
		return "dawn"
	if hour >= 8 and hour < 18:
		return "day"
	if hour >= 18 and hour < 21:
		return "dusk"
	return "night"


func get_time_text() -> String:
	var total_minutes := int(floor(minute_of_day))
	return "Day %d  %02d:%02d" % [day, total_minutes / 60, total_minutes % 60]


func get_snapshot() -> Dictionary:
	return {
		"day": day,
		"minute_of_day": minute_of_day,
		"time_text": get_time_text(),
		"phase": get_phase(),
		"is_night": is_night(),
		"speed_multiplier": speed_multiplier,
		"resting": is_resting(),
	}


func export_data() -> Dictionary:
	return {
		"version": DATA_VERSION,
		"day": day,
		"minute_of_day": minute_of_day,
	}


func import_data(payload: Variant) -> bool:
	if not payload is Dictionary:
		return false
	var source: Dictionary = payload
	day = maxi(1, int(source.get("day", 1)))
	minute_of_day = fposmod(float(source.get("minute_of_day", DEFAULT_START_MINUTE)), float(MINUTES_PER_DAY))
	speed_multiplier = 1.0
	_last_emitted_minute = -1
	_last_phase = ""
	_emit_if_changed(true)
	return true


func _emit_if_changed(force: bool = false) -> void:
	var current_minute := int(floor(minute_of_day))
	var current_phase := get_phase()
	if force or current_minute != _last_emitted_minute:
		_last_emitted_minute = current_minute
		time_changed.emit(get_snapshot())
	if force or current_phase != _last_phase:
		_last_phase = current_phase
		phase_changed.emit(current_phase)
