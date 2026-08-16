extends SceneTree

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check(_has_physical_key("jump", KEY_SPACE), "Space is mapped to jump")
	_check(_has_physical_key("sprint", KEY_SHIFT), "Shift is mapped to sprint")
	_check(_has_mouse_button("dodge", MOUSE_BUTTON_MIDDLE), "MMB is mapped to dodge roll")
	_check(_has_mouse_button("class_power", MOUSE_BUTTON_RIGHT), "RMB is mapped to the charged class power action")
	_check(_has_physical_key("ability_4", KEY_4), "key 4 is mapped to the fourth active ability slot")
	_check(not _has_physical_key("dodge", KEY_CTRL), "Ctrl no longer triggers dodge roll")
	_check(_has_physical_key("climb", KEY_CTRL), "Ctrl is mapped to climbing")
	_check(not _has_physical_key("dodge", KEY_SPACE), "Space no longer triggers dodge")
	var state := root.get_node("GameState")
	var previous_state: Dictionary = state.export_state()
	var previous_path: String = state.save_path
	state.save_path = "user://mythbounds_player_movement_test.json"
	state.reset_progress()
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	var player = game.player
	# Izolowana plyta nad najwyzszym terenem usuwa losowe drzewa, uskoki i
	# streaming z testu sterowania. Testujemy kontroler gracza, nie seed mapy.
	_add_static_box(game, "MovementTestFloor", Vector3(32.0, 0.2, 32.0), Vector3(80.0, 50.0, 80.0))
	var movement_origin := Vector3(74.0, 50.1, 80.0)
	player.global_position = movement_origin
	for _frame in range(8):
		await physics_frame

	player.stamina = player.max_stamina
	Input.action_press("move_right")
	Input.action_press("sprint")
	for _frame in range(24):
		await physics_frame
	_check(player.is_sprinting(), "holding Shift while moving activates sprint")
	_check(Vector2(player.velocity.x, player.velocity.z).length() > player.move_speed * 1.2, "sprint meaningfully exceeds walk speed")
	_check(player.stamina < player.max_stamina, "sprint spends physical stamina")
	Input.action_release("sprint")
	Input.action_release("move_right")

	player.respawn(movement_origin)
	for _frame in range(4):
		await physics_frame
	Input.action_press("jump")
	for _frame in range(2):
		await physics_frame
	Input.action_release("jump")
	_check(player.velocity.y > 0.0 and player.global_position.y > 0.0, "Space launches the grounded player upward")
	for _frame in range(80):
		await physics_frame
	_check(player.is_on_floor(), "jump returns safely to the floor")

	player.stamina = player.max_stamina
	player.invulnerable_time = 0.0
	Input.action_press("dodge")
	await physics_frame
	Input.action_release("dodge")
	for _frame in range(3):
		await process_frame
	_check(player.dodge_time > 0.0, "MMB starts the timed dodge state")
	_check(player.invulnerable_time > player.dodge_time, "dodge roll grants a short invulnerability window")
	_check(player.stamina <= player.max_stamina - player.DODGE_STAMINA_COST + 0.5, "dodge roll spends its stamina cost")
	_check(absf(player._visual.rotation.x) > 0.01, "dodge visibly starts a forward somersault")
	for _frame in range(25):
		await physics_frame

	var step_origin := Vector3(120.0, 50.0, 120.0)
	_add_static_box(game, "StepTestFloor", Vector3(12.0, 0.2, 12.0), step_origin)
	_add_static_box(game, "OneVoxelStep", Vector3(3.0, 0.5, 2.0), step_origin + Vector3(0.0, 0.35, -2.0))
	player.respawn(step_origin + Vector3(0.0, 0.1, 0.0))
	for _frame in range(5):
		await physics_frame
	Input.action_press("move_forward")
	for _frame in range(30):
		await physics_frame
	Input.action_release("move_forward")
	_check(player.global_position.z < step_origin.z - 1.5, "player crosses the face of a one-voxel step")
	_check(player.global_position.y > step_origin.y + 0.42, "automatic step-up places the player on the voxel top")

	_add_static_box(game, "ClimbTestFloor", Vector3(4.0, 0.2, 4.0), Vector3(8.0, 11.9, 4.0))
	_add_static_box(game, "ClimbTestWall", Vector3(3.0, 4.0, 0.4), Vector3(8.0, 14.0, 2.2))
	player.respawn(Vector3(8.0, 12.0, 3.05))
	for _frame in range(5):
		await physics_frame
	player.stamina = player.max_stamina
	var climb_start_y: float = player.global_position.y
	Input.action_press("move_forward")
	Input.action_press("climb")
	Input.action_press("sprint")
	for _frame in range(12):
		await physics_frame
	_check(player.is_climbing(), "holding Ctrl toward a vertical wall activates climbing")
	_check(not player.is_sprinting(), "climbing excludes sprint")
	_check(player.global_position.y > climb_start_y + 0.3, "climbing moves the player upward")
	_check(player.stamina < player.max_stamina - 1.0, "climbing spends physical stamina")
	player.dodge_time = 0.0
	Input.action_press("dodge")
	await physics_frame
	Input.action_release("dodge")
	_check(player.dodge_time <= 0.0, "dodge cannot start while climbing")
	Input.action_release("sprint")
	Input.action_release("climb")
	Input.action_release("move_forward")
	await physics_frame
	_check(not player.is_climbing(), "releasing Ctrl ends climbing")

	_check(not player._accepts_gameplay_mouse_mode(Input.MOUSE_MODE_VISIBLE), "MMB dodge stays disabled while UI mouse mode is visible")
	_check(player._accepts_gameplay_mouse_mode(Input.MOUSE_MODE_CAPTURED), "captured mouse mode enables gameplay mouse controls")

	game.queue_free()
	await process_frame
	state.import_state(previous_state)
	state.save_path = previous_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://mythbounds_player_movement_test.json"))
	_release_movement_inputs()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if failures.is_empty():
		print("MYTHBOUNDS_PLAYER_MOVEMENT_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_PLAYER_MOVEMENT_FAILED: ", failures)
		quit(1)


func _add_static_box(parent: Node, node_name: String, size: Vector3, position: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = position
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


func _has_physical_key(action_id: StringName, keycode: Key) -> bool:
	for event in InputMap.action_get_events(action_id):
		if event is InputEventKey and event.physical_keycode == keycode:
			return true
	return false


func _has_mouse_button(action_id: StringName, button_index: MouseButton) -> bool:
	for event in InputMap.action_get_events(action_id):
		if event is InputEventMouseButton and event.button_index == button_index:
			return true
	return false


func _release_movement_inputs() -> void:
	for action_id in ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "dodge", "climb", "class_power", "ability_4"]:
		Input.action_release(action_id)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
