extends SceneTree

const ClassMenu = preload("res://scripts/class_selection_menu.gd")

var failures: PackedStringArray = []
var selections: Array[Dictionary] = []
var close_count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var menu := ClassMenu.new()
	root.add_child(menu)
	menu.selection_requested.connect(func(class_id: String, specialization_id: String) -> void:
		selections.append({"class_id": class_id, "specialization_id": specialization_id}))
	menu.closed.connect(func() -> void: close_count += 1)
	await process_frame
	_check(not menu.is_open(), "menu starts hidden")
	_check(menu.open_menu("warrior", "warrior_blademaster"), "valid current build opens")
	_check(menu.get_selection().class_id == "warrior", "current class is selected")
	var panel := menu.get_panel_rect()
	_check(panel.size.x <= 1280.0 and panel.size.y <= 720.0, "menu fits base viewport")
	_check(menu.select_class("shaman"), "Shaman can be selected")
	_check(menu.get_selection().specialization_id == "shaman_spirit_caller", "class switch chooses a compatible specialization")
	_check(menu.select_specialization("shaman_storm_weaver"), "Storm Weaver can be selected")
	_check(not menu.select_specialization("warrior_guardian"), "foreign specialization is rejected")
	_check(menu.confirm_selection(), "valid selection confirms")
	_check(selections.size() == 1 and selections[0].class_id == "shaman" and selections[0].specialization_id == "shaman_storm_weaver", "signal carries class and specialization")
	_check(not menu.is_open(), "confirmation closes menu")
	_check(not menu.open_menu("unknown", ""), "unknown class cannot open")
	_check(menu.open_menu("shaman", "shaman_spirit_caller"), "menu can reopen")
	menu.hide_menu(true)
	_check(close_count == 1, "explicit cancel emits closed once")
	menu.queue_free()
	await process_frame
	if failures.is_empty():
		print("CUBEFORGE_CLASS_SELECTION_MENU_OK")
		quit(0)
	else:
		print("CUBEFORGE_CLASS_SELECTION_MENU_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
