class_name MythboundsCoopLobby
extends CanvasLayer

const DEFAULT_PORT := 7777
const MAX_TOTAL_PLAYERS := 8

var session: Node
var player: CharacterBody3D
var _panel: PanelContainer
var _name_input: LineEdit
var _address_input: LineEdit
var _status_label: Label
var _online_badge: Label
var _join_button: Button


func bind(target_session: Node, target_player: CharacterBody3D) -> void:
	session = target_session
	player = target_player
	if not session.status_changed.is_connected(_on_status_changed):
		session.status_changed.connect(_on_status_changed)
	if not session.session_changed.is_connected(_on_session_changed):
		session.session_changed.connect(_on_session_changed)
	_handle_command_line()


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _build_ui() -> void:
	_online_badge = Label.new()
	_online_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_online_badge.position = Vector2(-310, 18)
	_online_badge.size = Vector2(180, 24)
	_online_badge.text = "SOLO · offline"
	_online_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_online_badge.add_theme_font_size_override("font_size", 14)
	_online_badge.add_theme_color_override("font_color", Color("#d7e7ef"))
	_online_badge.add_theme_color_override("font_shadow_color", Color.BLACK)
	_online_badge.add_theme_constant_override("shadow_offset_x", 2)
	_online_badge.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_online_badge)

	_panel = PanelContainer.new()
	_panel.name = "CoopLobbyPanel"
	_panel.position = Vector2(365, 92)
	_panel.size = Vector2(550, 535)
	_panel.visible = false
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var title := Label.new()
	title.text = "MYTHBOUNDS · CO-OP ALPHA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	var explanation := Label.new()
	explanation.text = "Host + up to seven guests. Everyone must use this same package.\nThe host owns the session; shared quests and combat come next."
	explanation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explanation.add_theme_color_override("font_color", Color("#b9cbd3"))
	column.add_child(explanation)

	column.add_child(_field_label("Player name"))
	_name_input = LineEdit.new()
	_name_input.text = "Purrian"
	_name_input.placeholder_text = "Up to 20 characters"
	_name_input.max_length = 20
	column.add_child(_name_input)
	column.add_child(_field_label("Host IP address"))
	_address_input = LineEdit.new()
	_address_input.text = "127.0.0.1"
	_address_input.placeholder_text = "Example: 192.168.1.25"
	column.add_child(_address_input)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	var host_button := Button.new()
	host_button.text = "HOST CO-OP"
	host_button.custom_minimum_size = Vector2(226, 48)
	host_button.pressed.connect(_host_pressed)
	row.add_child(host_button)
	_join_button = Button.new()
	_join_button.text = "JOIN BY IP"
	_join_button.custom_minimum_size = Vector2(226, 48)
	_join_button.pressed.connect(_join_pressed)
	row.add_child(_join_button)

	var solo_button := Button.new()
	solo_button.text = "CONTINUE SINGLE PLAYER"
	solo_button.custom_minimum_size = Vector2(0, 42)
	solo_button.pressed.connect(_continue_solo)
	column.add_child(solo_button)
	_status_label = Label.new()
	_status_label.text = "UDP 7777 · LAN, Hamachi/VPN or direct public IP"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size.y = 50
	_status_label.add_theme_color_override("font_color", Color("#9fd7b4"))
	column.add_child(_status_label)
	var note := Label.new()
	note.text = "Hamachi/VPN: enter the host's virtual IPv4. Direct Internet may require router forwarding and Windows Firewall permission."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color", Color("#d8b97e"))
	column.add_child(note)


func open() -> void:
	_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(player):
		player.set_physics_process(false)


func close() -> void:
	_panel.visible = false
	if is_instance_valid(player):
		player.set_physics_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _host_pressed() -> void:
	if session.start_host(_name_input.text, DEFAULT_PORT):
		close()


func _join_pressed() -> void:
	_join_button.disabled = true
	session.start_client(_address_input.text, _name_input.text, DEFAULT_PORT)


func _continue_solo() -> void:
	session.shutdown()
	close()


func _on_status_changed(message: String, is_error: bool) -> void:
	_status_label.text = message
	_status_label.add_theme_color_override("font_color", Color("#ff9f91") if is_error else Color("#9fd7b4"))
	if is_error:
		_join_button.disabled = false


func _on_session_changed(role: String, players: int) -> void:
	match role:
		"host": _online_badge.text = "CO-OP HOST · %d/%d" % [players, MAX_TOTAL_PLAYERS]
		"client", "client_connecting": _online_badge.text = "CO-OP GUEST · %d/%d" % [players, MAX_TOTAL_PLAYERS]
		_: _online_badge.text = "SOLO · offline"
	if role == "client":
		close()
	_join_button.disabled = role == "client_connecting"


func _handle_command_line() -> void:
	var args := OS.get_cmdline_user_args()
	var auto_host := "--coop-host" in args
	var join_address := ""
	var name_value := "Purrian"
	var smoke_seconds := 0.0
	var capture_path := ""
	for argument in args:
		if argument.begins_with("--coop-join="):
			join_address = argument.trim_prefix("--coop-join=")
		elif argument.begins_with("--player-name="):
			name_value = argument.trim_prefix("--player-name=")
		elif argument.begins_with("--coop-smoke="):
			smoke_seconds = float(argument.trim_prefix("--coop-smoke="))
		elif argument.begins_with("--coop-capture="):
			capture_path = argument.trim_prefix("--coop-capture=")
	_name_input.text = name_value
	if auto_host:
		session.start_host(name_value, DEFAULT_PORT)
		if smoke_seconds > 0.0:
			session.arm_smoke_test(smoke_seconds, true)
	elif not join_address.is_empty():
		_address_input.text = join_address
		session.start_client(join_address, name_value, DEFAULT_PORT)
		if smoke_seconds > 0.0:
			session.arm_smoke_test(smoke_seconds, true)
	elif "--coop-menu" in args:
		open()
	if not capture_path.is_empty():
		open()
		_capture_lobby.call_deferred(capture_path)


func _capture_lobby(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	var absolute_path := ProjectSettings.globalize_path(path)
	var error := get_viewport().get_texture().get_image().save_png(absolute_path)
	print("MYTHBOUNDS_COOP_CAPTURE %s path=%s" % ["PASS" if error == OK else "FAIL", absolute_path])
	get_tree().quit(0 if error == OK else 9)


func _field_label(text_value: String) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_color_override("font_color", Color("#c7d7df"))
	return label
