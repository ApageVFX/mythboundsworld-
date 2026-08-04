extends SceneTree

const CoopSession = preload("res://scripts/network/coop_session.gd")
const RemoteProxy = preload("res://scripts/network/remote_player_proxy.gd")

var failures := PackedStringArray()
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check(CoopSession.DEFAULT_PORT == 7777, "co-op uses documented UDP port 7777")
	_check(CoopSession.MAX_TOTAL_PLAYERS == 8, "co-op session is prepared for host plus seven guests")
	_check(not CoopSession.PROTOCOL_VERSION.is_empty(), "network protocol has an explicit version")
	_check(CoopSession.sanitize_player_name("  Mira  ") == "Mira", "player names are trimmed")
	_check(CoopSession.sanitize_player_name("") == "Adventurer", "empty player names receive a safe fallback")
	_check(CoopSession.sanitize_player_name("123456789012345678901234").length() == 20, "player names are limited to 20 characters")

	var proxy := RemoteProxy.new()
	root.add_child(proxy)
	proxy.configure(2, "Guest", Vector3(4.0, 1.0, -3.0), 0.4)
	_check(proxy.peer_id == 2, "remote proxy keeps its peer id")
	_check(proxy.display_name == "Guest", "remote proxy exposes the sanitized name")
	_check(proxy.global_position.is_equal_approx(Vector3(4.0, 1.0, -3.0)), "first snapshot positions the proxy immediately")
	proxy.push_snapshot(Vector3(5.0, 1.0, -3.0), 0.8, "Guest Two")
	_check(proxy.target_position.is_equal_approx(Vector3(5.0, 1.0, -3.0)), "new snapshots update interpolation target")
	_check(proxy.display_name == "Guest Two", "new snapshots update the visible player name")
	proxy.queue_free()
	await process_frame

	if failures.is_empty():
		print("COOP SESSION TEST: PASS (%d/%d)" % [checks, checks])
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("COOP SESSION TEST: FAIL (%d failures, %d checks)" % [failures.size(), checks])
		quit(1)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
