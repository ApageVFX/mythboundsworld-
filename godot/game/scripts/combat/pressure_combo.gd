extends Node

## Pressure combo (MYTHBOUNDS_VISION: "Combo i przełamywanie silnego celu").
## Kolejne poprawne trafienia budują punkty combo, które przełamują karę
## obrażeń pomarańczowych i czerwonych celów. Trafienie, unik lub użycie
## umiejętności podtrzymują combo; mocny otrzymany cios albo przerwa resetują.

signal combo_changed(points: int)

const CombatBalance = preload("res://scripts/combat_balance.gd")
const HEAVY_HIT_RESET_RATIO := 0.18

var points := 0
var _time_left := 0.0


func _process(delta: float) -> void:
	if points <= 0:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		reset()


func register_hit() -> void:
	points += 1
	_time_left = CombatBalance.combo_window_seconds(points)
	combo_changed.emit(points)


func register_sustain() -> void:
	if points > 0:
		_time_left = CombatBalance.combo_window_seconds(points)


func on_player_damaged(reduced: float, max_health: float) -> void:
	if points > 0 and max_health > 0.0 and reduced >= HEAVY_HIT_RESET_RATIO * max_health:
		reset()


func reset() -> void:
	if points == 0:
		return
	points = 0
	_time_left = 0.0
	combo_changed.emit(0)
