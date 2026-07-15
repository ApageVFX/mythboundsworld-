extends SceneTree

const PlacementSystem := preload("res://scripts/camping/camp_placement_system.gd")
const Menu := preload("res://scripts/camping/camp_menu.gd")
const CampVisual := preload("res://scripts/camping/camp_object_visual.gd")

var failures := PackedStringArray()
var checks := 0
var preview_requests := PackedStringArray()
var placement_requests := PackedStringArray()
var selection_events := PackedStringArray()
var cancel_count := 0
var close_count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var system := PlacementSystem.new()
	root.add_child(system)
	var inventory := {"campfire_kit": 1, "trail_tent": 1}
	var menu := Menu.new()
	root.add_child(menu)
	menu.bind(system, inventory)
	menu.preview_requested.connect(func(camp_type: String) -> void: preview_requests.append(camp_type))
	menu.placement_requested.connect(func(camp_type: String) -> void: placement_requests.append(camp_type))
	menu.selection_changed.connect(func(camp_type: String) -> void: selection_events.append(camp_type))
	menu.preview_cancel_requested.connect(func() -> void: cancel_count += 1)
	menu.closed.connect(func() -> void: close_count += 1)
	await process_frame

	_check(not menu.is_open() and not menu.is_processing(), "camp menu starts hidden with no per-frame work")
	_check(await menu.open_menu("campfire"), "bound camp menu opens")
	await process_frame
	_check(menu.is_open() and menu.get_entries().size() == 3, "camp menu lists campfire, bedroll and tent")
	_check(menu.get_selected_type() == "campfire", "preferred camp type is selected")
	var panel := menu.get_panel_rect()
	_check(panel.size.x <= 1280.0 and panel.size.y <= 720.0 and panel.position.x >= 0.0 and panel.position.y >= 0.0, "compact camp panel fits the base viewport")
	_check(bool(menu.get_entries()[0].has_cost) and not bool(menu.get_entries()[1].has_cost), "menu reflects inventory readiness without mutating it")
	var inventory_before := inventory.duplicate(true)
	_check(menu.request_primary_action() and menu.is_preview_mode(), "ready campfire starts placement preview")
	_check(preview_requests == PackedStringArray(["campfire"]) and inventory == inventory_before, "preview signal carries selection and consumes nothing")
	_check(not menu.select_type("tent"), "selection is locked while preview is active")
	menu.set_preview_feedback({"success": false, "reason": "slope_too_steep", "camp_type": "campfire"})
	_check(not menu.request_primary_action() and placement_requests.is_empty(), "invalid preview cannot emit placement confirmation")
	menu.set_preview_feedback({"success": true, "reason": "ready", "camp_type": "campfire"})
	_check(menu.request_primary_action() and placement_requests == PackedStringArray(["campfire"]), "valid preview emits placement confirmation")
	_check(inventory == inventory_before, "menu remains read-only after placement request")
	menu.finish_placement(true)
	_check(not menu.is_preview_mode(), "successful placement feedback exits preview mode")

	var flat := {"valid": true, "position": Vector3(3, 0, 0), "normal": Vector3.UP, "terrain_tag": "ground", "is_clear": true}
	_check(bool(system.place("campfire", flat, Vector3.ZERO, inventory).success), "placement system can commit the request emitted by the menu")
	menu.refresh("campfire")
	_check(bool(menu.get_selected_entry().active) and not menu.request_primary_action(), "active campfire is disabled in refreshed menu")
	_check(menu.select_type("bedroll") and selection_events.has("bedroll"), "public selection API emits the selected camp type")
	_check(not menu.request_primary_action(), "missing bedroll item prevents preview request")
	_check(preview_requests.size() == 1, "unavailable entry emits no preview signal")

	_check(menu.select_type("tent") and menu.request_primary_action(), "ready tent can enter preview")
	_check(menu.cancel_preview() and cancel_count == 1 and not menu.is_preview_mode(), "explicit preview cancellation emits once")
	_check(not menu.cancel_preview() and cancel_count == 1, "cancelling an inactive preview is idempotent")
	_check(menu.request_primary_action(), "tent preview can restart")
	var escape := InputEventKey.new()
	escape.pressed = true
	escape.keycode = KEY_ESCAPE
	menu._unhandled_key_input(escape)
	_check(menu.is_open() and not menu.is_preview_mode() and cancel_count == 2, "Escape cancels preview before closing the menu")
	menu._unhandled_key_input(escape)
	_check(not menu.is_open() and close_count == 1, "second Escape closes the camp menu")
	menu.close_menu()
	_check(close_count == 1, "closing an already hidden camp menu is idempotent")

	var unbound := Menu.new()
	root.add_child(unbound)
	await process_frame
	_check(not await unbound.open_menu(), "unbound camp menu rejects opening")
	unbound.queue_free()
	menu.queue_free()
	system.queue_free()
	await process_frame
	CampVisual.clear_cache()

	if failures.is_empty():
		print("MYTHBOUNDS_CAMP_MENU_OK checks=%d" % checks)
		quit(0)
	else:
		print("MYTHBOUNDS_CAMP_MENU_FAILED checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
