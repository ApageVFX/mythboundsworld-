extends SceneTree

const CombatBalance = preload("res://scripts/combat_balance.gd")
const PressureCombo = preload("res://scripts/combat/pressure_combo.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# --- klasyfikacja kolorow zagrozenia ---
	_check(CombatBalance.threat_color(10, 15) == "red", "five levels above the player is red")
	_check(CombatBalance.threat_color(10, 13) == "orange", "three to four levels above is orange")
	_check(CombatBalance.threat_color(10, 14) == "orange", "four levels above stays orange")
	_check(CombatBalance.threat_color(10, 12) == "yellow", "two levels above is still yellow")
	_check(CombatBalance.threat_color(10, 10) == "yellow", "equal level is yellow")
	_check(CombatBalance.threat_color(10, 8) == "yellow", "two levels below is yellow")
	_check(CombatBalance.threat_color(10, 6) == "green", "three to four levels below is green")
	_check(CombatBalance.threat_color(10, 5) == "gray", "five levels below is trivial gray")
	_check(CombatBalance.threat_color(1, 1) == "yellow", "level one versus level one is yellow")

	# --- kary progowe ---
	_check(is_equal_approx(CombatBalance.threat_penalty("yellow"), 1.0), "yellow has no damage penalty")
	_check(is_equal_approx(CombatBalance.threat_penalty("green"), 1.0), "green has no damage penalty")
	_check(is_equal_approx(CombatBalance.threat_penalty("gray"), 1.0), "gray has no damage penalty")
	_check(is_equal_approx(CombatBalance.threat_penalty("orange"), 0.55), "orange starts at 55 percent damage")
	_check(is_equal_approx(CombatBalance.threat_penalty("red"), 0.10), "red starts at trace damage")

	# --- okna podtrzymania combo ---
	_check(is_equal_approx(CombatBalance.combo_window_seconds(0), 2.2), "low combo keeps the 2.2s window")
	_check(is_equal_approx(CombatBalance.combo_window_seconds(19), 2.2), "combo 19 still uses 2.2s")
	_check(is_equal_approx(CombatBalance.combo_window_seconds(20), 1.8), "combo 20 shortens to 1.8s")
	_check(is_equal_approx(CombatBalance.combo_window_seconds(49), 1.8), "combo 49 still uses 1.8s")
	_check(is_equal_approx(CombatBalance.combo_window_seconds(50), 1.5), "combo 50 shortens to 1.5s")
	_check(CombatBalance.combo_window_seconds(200) >= 1.5, "window never drops below one slow-weapon swing")

	# --- przelamywanie kary przez combo ---
	_check(is_equal_approx(CombatBalance.effective_damage_multiplier("yellow", 0), 1.0), "yellow ignores combo scaling")
	_check(is_equal_approx(CombatBalance.effective_damage_multiplier("green", 100), 1.0), "green never exceeds normal damage")
	_check(is_equal_approx(CombatBalance.effective_damage_multiplier("orange", 0), 0.55), "orange without combo deals 55 percent")
	_check(is_equal_approx(CombatBalance.effective_damage_multiplier("orange", 30), 1.0), "orange recovers full damage at combo 30")
	_check(is_equal_approx(CombatBalance.effective_damage_multiplier("orange", 90), 1.0), "orange never exceeds normal damage")
	var orange_mid := CombatBalance.effective_damage_multiplier("orange", 15)
	_check(orange_mid > 0.55 and orange_mid < 1.0, "orange recovery is gradual")
	_check(is_equal_approx(CombatBalance.effective_damage_multiplier("red", 0), 0.10), "red without combo deals trace damage")
	var red_mid := CombatBalance.effective_damage_multiplier("red", 30)
	_check(red_mid > 0.10 and red_mid < 0.75, "red recovery is gradual")
	_check(is_equal_approx(CombatBalance.effective_damage_multiplier("red", 60), 0.75), "red caps at 75 percent at combo 60")
	_check(is_equal_approx(CombatBalance.effective_damage_multiplier("red", 500), 0.75), "red never exceeds its cap")
	var previous := 0.0
	var monotonic := true
	for combo in range(0, 61):
		var value := CombatBalance.effective_damage_multiplier("red", combo)
		if value < previous:
			monotonic = false
		previous = value
	_check(monotonic, "red multiplier grows monotonically with combo")

	# --- modul pressure combo ---
	var combo_node: Node = PressureCombo.new()
	var observed := []
	combo_node.combo_changed.connect(func(points: int): observed.append(points))
	combo_node.register_hit()
	combo_node.register_hit()
	combo_node.register_hit()
	_check(int(combo_node.points) == 3, "three hits build three combo points")
	_check(observed == [1, 2, 3], "combo emits a signal per hit")
	combo_node.on_player_damaged(5.0, 100.0)
	_check(int(combo_node.points) == 3, "light incoming hit keeps the combo")
	combo_node.on_player_damaged(25.0, 100.0)
	_check(int(combo_node.points) == 0, "heavy incoming hit resets the combo")
	_check(observed.back() == 0, "combo reset is broadcast to the HUD")
	combo_node.register_sustain()
	_check(int(combo_node.points) == 0, "sustain alone never creates combo points")
	combo_node.register_hit()
	combo_node.reset()
	_check(int(combo_node.points) == 0, "manual reset clears combo points")
	combo_node.free()

	# --- kolory HUD ---
	for color_id in ["gray", "green", "yellow", "orange", "red", "blue"]:
		_check(Color.html_is_valid(CombatBalance.threat_color_hex(color_id)), "%s has a valid HUD color" % color_id)

	if failures.is_empty():
		print("MYTHBOUNDS_THREAT_COMBO_OK checks=41")
	else:
		for failure in failures:
			push_error("FAIL: %s" % failure)
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
