class_name MythboundsCoopSession
extends Node

const RemotePlayerProxy = preload("res://scripts/network/remote_player_proxy.gd")

const PROTOCOL_VERSION := "mythbounds-coop-1"
const DEFAULT_PORT := 7777
const MAX_TOTAL_PLAYERS := 8
const SEND_INTERVAL := 0.05
const MAX_WORLD_COORDINATE := 100000.0
const MAX_CLIENT_SPEED := 28.0

signal status_changed(message: String, is_error: bool)
signal session_changed(role: String, connected_players: int)

var role := "offline"
var local_player: CharacterBody3D
var player_name := "Adventurer"
var connected_players := 1
var last_status := "Offline"
var _peer: ENetMultiplayerPeer
var _send_elapsed := 0.0
var _remote_players: Dictionary = {}
var _server_names: Dictionary = {}
var _server_last_positions: Dictionary = {}
var _server_last_packet_ms: Dictionary = {}
var _smoke_deadline_ms := 0
var _smoke_expected_connection := false
var _smoke_connection_seen := false
var _smoke_proxy_seen := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func configure(target_player: CharacterBody3D) -> void:
	local_player = target_player


func start_host(name_value: String, port: int = DEFAULT_PORT) -> bool:
	shutdown(false)
	player_name = sanitize_player_name(name_value)
	_peer = ENetMultiplayerPeer.new()
	var error := _peer.create_server(port, MAX_TOTAL_PLAYERS - 1)
	if error != OK:
		_set_status("Could not host on UDP port %d (error %d)." % [port, error], true)
		return false
	multiplayer.multiplayer_peer = _peer
	role = "host"
	connected_players = 1
	_server_names[1] = player_name
	_set_status("Hosting on UDP %d. Waiting for up to %d players..." % [port, MAX_TOTAL_PLAYERS - 1])
	session_changed.emit(role, connected_players)
	print("MYTHBOUNDS_COOP_READY role=host port=%d protocol=%s" % [port, PROTOCOL_VERSION])
	return true


func start_client(address: String, name_value: String, port: int = DEFAULT_PORT) -> bool:
	shutdown(false)
	var clean_address := address.strip_edges()
	if clean_address.is_empty():
		_set_status("Enter the host IP address.", true)
		return false
	player_name = sanitize_player_name(name_value)
	_peer = ENetMultiplayerPeer.new()
	var error := _peer.create_client(clean_address, port)
	if error != OK:
		_set_status("Could not start connection to %s:%d (error %d)." % [clean_address, port, error], true)
		return false
	multiplayer.multiplayer_peer = _peer
	role = "client_connecting"
	connected_players = 1
	_set_status("Connecting to %s:%d…" % [clean_address, port])
	session_changed.emit(role, connected_players)
	print("MYTHBOUNDS_COOP_CONNECTING address=%s port=%d protocol=%s" % [clean_address, port, PROTOCOL_VERSION])
	return true


func shutdown(emit_status := true) -> void:
	for value in _remote_players.values():
		if is_instance_valid(value):
			value.queue_free()
	_remote_players.clear()
	_server_names.clear()
	_server_last_positions.clear()
	_server_last_packet_ms.clear()
	if _peer != null:
		_peer.close()
	_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	role = "offline"
	connected_players = 1
	if emit_status:
		_set_status("Offline")
		session_changed.emit(role, connected_players)


func is_client_world_locked() -> bool:
	return role in ["client_connecting", "client"]


func is_online() -> bool:
	return role in ["host", "client"]


func arm_smoke_test(seconds: float, expect_connection: bool) -> void:
	_smoke_deadline_ms = Time.get_ticks_msec() + int(maxf(2.0, seconds) * 1000.0)
	_smoke_expected_connection = expect_connection
	_smoke_connection_seen = connected_players >= 2
	_smoke_proxy_seen = not _remote_players.is_empty()


func _process(delta: float) -> void:
	if _smoke_deadline_ms > 0 and Time.get_ticks_msec() >= _smoke_deadline_ms:
		var success := not _smoke_expected_connection or (_smoke_connection_seen and _smoke_proxy_seen)
		print("MYTHBOUNDS_COOP_SMOKE %s role=%s players=%d status=%s" % ["PASS" if success else "FAIL", role, connected_players, last_status])
		get_tree().quit(0 if success else 7)
		_smoke_deadline_ms = 0
	if not is_online() or not is_instance_valid(local_player):
		return
	_send_elapsed += delta
	if _send_elapsed < SEND_INTERVAL:
		return
	_send_elapsed = 0.0
	var position := local_player.global_position
	var yaw := local_player.rotation.y
	if role == "host":
		_broadcast_server_state(1, position, yaw, player_name)
	else:
		_submit_player_state.rpc_id(1, position, yaw, player_name)


@rpc("any_peer", "call_remote", "reliable", 1)
func _register_player(protocol: String, requested_name: String) -> void:
	if role != "host":
		return
	var sender := multiplayer.get_remote_sender_id()
	if protocol != PROTOCOL_VERSION:
		_session_rejected.rpc_id(sender, "Different game version. Both players must use the same Mythbounds package.")
		_disconnect_rejected_peer.call_deferred(sender)
		return
	_server_names[sender] = sanitize_player_name(requested_name)
	_smoke_connection_seen = true
	_session_accepted.rpc_id(sender, PROTOCOL_VERSION, player_name)
	_set_status("%s joined. Co-op preview active (%d/%d)." % [str(_server_names[sender]), connected_players, MAX_TOTAL_PLAYERS])


@rpc("authority", "call_remote", "reliable", 1)
func _session_accepted(protocol: String, host_name: String) -> void:
	if protocol != PROTOCOL_VERSION:
		_set_status("Protocol mismatch.", true)
		return
	role = "client"
	connected_players = 2
	_smoke_connection_seen = true
	_set_status("Connected to %s. Co-op preview active." % sanitize_player_name(host_name))
	session_changed.emit(role, connected_players)
	print("MYTHBOUNDS_COOP_CONNECTED role=client players=2")


@rpc("authority", "call_remote", "reliable", 1)
func _session_rejected(reason: String) -> void:
	shutdown(false)
	_set_status("Connection rejected: %s" % reason, true)
	session_changed.emit(role, 1)


@rpc("any_peer", "call_remote", "unreliable", 0)
func _submit_player_state(position: Vector3, yaw: float, requested_name: String) -> void:
	if role != "host":
		return
	var sender := multiplayer.get_remote_sender_id()
	if not _server_names.has(sender) or not _validate_client_packet(sender, position):
		return
	_broadcast_server_state(sender, position, yaw, sanitize_player_name(requested_name))


@rpc("authority", "call_remote", "unreliable", 0)
func _receive_server_state(peer_id: int, position: Vector3, yaw: float, remote_name: String) -> void:
	if peer_id == multiplayer.get_unique_id():
		return
	_update_remote_proxy(peer_id, position, yaw, remote_name)


func _broadcast_server_state(peer_id: int, position: Vector3, yaw: float, remote_name: String) -> void:
	for connected_id in multiplayer.get_peers():
		_receive_server_state.rpc_id(connected_id, peer_id, position, yaw, remote_name)
	if peer_id != multiplayer.get_unique_id():
		_update_remote_proxy(peer_id, position, yaw, remote_name)


func _update_remote_proxy(peer_id: int, position: Vector3, yaw: float, remote_name: String) -> void:
	var proxy := _remote_players.get(peer_id) as Node3D
	if not is_instance_valid(proxy):
		proxy = RemotePlayerProxy.new()
		proxy.name = "RemotePlayer_%d" % peer_id
		get_parent().add_child(proxy)
		proxy.configure(peer_id, remote_name, position, yaw)
		_remote_players[peer_id] = proxy
		_smoke_proxy_seen = true
		print("MYTHBOUNDS_COOP_PROXY_READY peer=%d name=%s" % [peer_id, sanitize_player_name(remote_name)])
	else:
		proxy.push_snapshot(position, yaw, remote_name)


func _validate_client_packet(peer_id: int, position: Vector3) -> bool:
	if not is_finite(position.x) or not is_finite(position.y) or not is_finite(position.z):
		return false
	if absf(position.x) > MAX_WORLD_COORDINATE or absf(position.y) > MAX_WORLD_COORDINATE or absf(position.z) > MAX_WORLD_COORDINATE:
		return false
	var now := Time.get_ticks_msec()
	var previous_ms := int(_server_last_packet_ms.get(peer_id, 0))
	if previous_ms > 0 and now - previous_ms < 20:
		return false
	var previous: Vector3 = _server_last_positions.get(peer_id, position)
	var elapsed := maxf(0.05, float(now - previous_ms) / 1000.0) if previous_ms > 0 else 1.0
	if previous.distance_to(position) > maxf(4.0, MAX_CLIENT_SPEED * elapsed):
		return false
	_server_last_positions[peer_id] = position
	_server_last_packet_ms[peer_id] = now
	return true


func _on_peer_connected(peer_id: int) -> void:
	if role == "host":
		connected_players = multiplayer.get_peers().size() + 1
		_set_status("Player connected; checking game version…")
		session_changed.emit(role, connected_players)
		print("MYTHBOUNDS_COOP_PEER_CONNECTED peer=%d players=%d" % [peer_id, connected_players])


func _on_peer_disconnected(peer_id: int) -> void:
	_server_names.erase(peer_id)
	_server_last_positions.erase(peer_id)
	_server_last_packet_ms.erase(peer_id)
	var proxy := _remote_players.get(peer_id) as Node
	if is_instance_valid(proxy):
		proxy.queue_free()
	_remote_players.erase(peer_id)
	connected_players = multiplayer.get_peers().size() + 1 if role == "host" else 1
	_set_status("The other player disconnected.")
	session_changed.emit(role, connected_players)


func _on_connected_to_server() -> void:
	_register_player.rpc_id(1, PROTOCOL_VERSION, player_name)


func _disconnect_rejected_peer(peer_id: int) -> void:
	await get_tree().create_timer(0.25).timeout
	if role == "host" and _peer != null and peer_id in multiplayer.get_peers():
		_peer.disconnect_peer(peer_id)


func _on_connection_failed() -> void:
	role = "offline"
	connected_players = 1
	_set_status("Connection failed. Check the IP, UDP port 7777 and firewall.", true)
	session_changed.emit(role, connected_players)


func _on_server_disconnected() -> void:
	shutdown(false)
	_set_status("Host disconnected. Returned to offline mode.", true)
	session_changed.emit(role, connected_players)


func _set_status(message: String, is_error := false) -> void:
	last_status = message
	status_changed.emit(message, is_error)


static func sanitize_player_name(value: String) -> String:
	var clean := value.strip_edges()
	if clean.is_empty():
		return "Adventurer"
	return clean.substr(0, 20)
