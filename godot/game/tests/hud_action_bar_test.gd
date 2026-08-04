extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_check(scene != null, "main scene loads for HUD action bar")
	if scene == null:
		_finish()
		return
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	await process_frame
	var hud := game.get_node_or_null("HUD")
	_check(hud != null, "HUD exists")
	if hud != null:
		_check(hud.has_method("get_action_bar_slot_count"), "HUD exposes action bar slot count for tests")
		_check(hud.get_action_bar_slot_count() == 8, "HUD renders eight action bar slots")
		var texts: PackedStringArray = hud.get_action_bar_texts()
		_check(texts.size() == 8, "HUD reports eight action bar labels")
		_check(texts[0].begins_with("[1]\n") and texts[0].find("READY") >= 0, "first slot shows keybind and ready state")
		_check(texts[0].find("Charge") < 0, "first slot no longer prints the ability name")
		_check(texts[3].begins_with("[4]\n") and texts[3].find("READY") >= 0, "fourth class slot is populated")
		_check(texts[4].begins_with("[5]\n") and texts[4].find("LOCKED") >= 0, "fifth slot is reserved for future unlocks")
		_check(texts[7].begins_with("[8]\n") and texts[7].find("LOCKED") >= 0, "eighth slot is reserved for future unlocks")
		_check(hud.has_method("get_action_bar_icon_snapshot"), "HUD exposes action bar icon snapshot for tests")
		var icons: Array = hud.get_action_bar_icon_snapshot()
		_check(icons.size() == 8, "HUD reports eight action bar icons")
		_check(bool(icons[0].has_icon) and icons[0].icon_size == Vector2(34, 34), "first ability slot renders a compact generated icon")
		_check(str(icons[0].tooltip).find("Charge") >= 0, "ability name remains available in tooltip")
		_check(bool(icons[4].has_icon) and str(icons[4].state) == "LOCKED", "locked future slot renders a lock icon")
		_check(hud.has_method("get_status_panel_snapshot"), "HUD exposes fixed status panel snapshot for tests")
		var status: Dictionary = hud.get_status_panel_snapshot()
		_check(str(status.get("health_text", "")).find("/") >= 0 and str(status.get("health_text", "")).ends_with("HP"), "health text shows current/max HP")
		_check(str(status.get("stamina_text", "")).find("/") >= 0 and str(status.get("stamina_text", "")).ends_with("Stamina"), "stamina text shows current/max stamina")
		_check(str(status.get("xp_text", "")).find("/") >= 0 and str(status.get("xp_text", "")).ends_with("XP"), "xp text shows current/max XP")
		_check(not bool(status.get("professions_visible", true)), "main HUD hides professions summary")
		_check(int(status.get("status_icon_rows", 0)) >= 4, "status panel uses icon rows for core resources")
		_check(bool(status.get("class_resource_row_visible", false)), "class resource row is visible for the active combat resource")
		_check(is_equal_approx(float(status.get("health_bar_width", 0.0)), 270.0), "health bar keeps compact fixed width")
		_check(is_equal_approx(float(status.get("stamina_bar_width", 0.0)), 270.0), "stamina bar keeps compact fixed width")
		_check(is_equal_approx(float(status.get("xp_bar_width", 0.0)), 270.0), "xp bar keeps compact fixed width")
	game.queue_free()
	await process_frame
	_finish()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("MYTHBOUNDS_HUD_ACTION_BAR_OK checks=25")
		quit(0)
	else:
		print("MYTHBOUNDS_HUD_ACTION_BAR_FAILED: ", failures)
		quit(1)
