extends RefCounted

## Central registry for modal gameplay menus. Guarantees mutual exclusivity
## and consistent pause/mouse handling when menus open and close.
## Extracted from game.gd: every menu used to repeat the same guard chain
## and pause bookkeeping by hand.

var _game: Node3D
var _menus: Dictionary = {}


func _init(game: Node3D) -> void:
	_game = game


func register(id: String, menu: CanvasLayer) -> void:
	_menus[id] = menu


func is_open(id: String) -> bool:
	var menu: CanvasLayer = _menus.get(id)
	return bool(is_instance_valid(menu) and menu.has_method("is_open") and menu.is_open())


func is_any_open() -> bool:
	for id in _menus:
		if is_open(id):
			return true
	return false


func can_open() -> bool:
	return not _game.get_tree().paused and not is_any_open()


func mark_opened() -> void:
	_game.get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func mark_closed() -> void:
	_game.get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
