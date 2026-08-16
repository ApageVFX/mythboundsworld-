class_name MythboundsRemotePlayerProxy
extends Node3D

const AvatarFactory = preload("res://scripts/avatar/character_avatar_factory.gd")

var peer_id := 0
var display_name := "Adventurer"
var target_position := Vector3.ZERO
var target_yaw := 0.0
var _has_snapshot := false
var _avatar: Node3D
var _name_label: Label3D


func configure(id: int, name_value: String, initial_position: Vector3, initial_yaw: float) -> void:
	peer_id = id
	display_name = _clean_name(name_value)
	target_position = initial_position
	target_yaw = initial_yaw
	global_position = initial_position
	rotation.y = initial_yaw
	_has_snapshot = true
	_build_visual()


func push_snapshot(position_value: Vector3, yaw_value: float, name_value: String) -> void:
	target_position = position_value
	target_yaw = yaw_value
	var next_name := _clean_name(name_value)
	if display_name != next_name:
		display_name = next_name
		if is_instance_valid(_name_label):
			_name_label.text = display_name
	if not _has_snapshot:
		global_position = target_position
		rotation.y = target_yaw
		_has_snapshot = true


func _process(delta: float) -> void:
	if not _has_snapshot:
		return
	var distance := global_position.distance_to(target_position)
	if distance > 8.0:
		global_position = target_position
	else:
		global_position = global_position.lerp(target_position, minf(1.0, delta * 12.0))
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 14.0))
	if is_instance_valid(_avatar):
		var horizontal_speed := distance / maxf(delta, 0.001)
		_avatar.position.y = sin(Time.get_ticks_msec() * 0.012) * 0.025 if horizontal_speed > 0.25 else 0.0


func _build_visual() -> void:
	if is_instance_valid(_avatar):
		return
	_avatar = AvatarFactory.build_avatar({
		"name": "RemotePurrianAvatar",
		"race": "purrianie",
		"body_type": 2 if peer_id % 2 == 0 else 1,
		"face_index": posmod(peer_id * 3, 20),
		"hair_index": posmod(peer_id * 7, 20),
		"show_chest": true,
		"show_sword": true,
	}, get_node_or_null("/root/KostkaDB"))
	add_child(_avatar)
	_name_label = Label3D.new()
	_name_label.name = "PlayerName"
	_name_label.text = display_name
	_name_label.position = Vector3(0.0, 2.55, 0.0)
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.no_depth_test = true
	_name_label.font_size = 34
	_name_label.outline_size = 8
	_name_label.modulate = Color("#eaf7ff")
	_name_label.outline_modulate = Color("#15202b")
	add_child(_name_label)


func _clean_name(value: String) -> String:
	var clean := value.strip_edges()
	if clean.is_empty():
		return "Adventurer"
	return clean.substr(0, 20)
