extends SceneTree

const AnimationPlayerScript := preload("res://addons/kostka_forge/cube_forge_animation_player.gd")

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	var root := Node3D.new()
	root.name = "root"
	var arm := Node3D.new()
	arm.name = "arm_r"
	root.add_child(arm)
	var player = AnimationPlayerScript.new()
	root.add_child(player)
	get_root().add_child(root)
	player.configure(root, {
		"id": "test_set",
		"parts": ["root", "arm_r"],
		"clips": [{
			"id": "wave",
			"duration": 1.0,
			"fps": 12,
			"loop": true,
			"tracks": [{"part": "arm_r", "keyframes": [
				{"time": 0.0, "position": [0.0, 0.0, 0.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0], "easing": "linear"},
				{"time": 1.0, "position": [2.0, 0.0, 0.0], "rotation": [0.0, 0.0, 90.0], "scale": [1.0, 1.0, 1.0], "easing": "linear"},
			]}],
			"events": [],
		}],
	})
	_check(player.play("wave"), "player starts an existing clip")
	player.advance(0.5)
	_check(is_equal_approx(arm.position.x, 1.0), "position is interpolated")
	_check(is_equal_approx(arm.rotation_degrees.z, 45.0), "rotation is interpolated")
	player.advance(0.75)
	_check(player.playing, "loop remains active")
	_check(is_equal_approx(player.current_time, 0.25), "loop wraps time")
	_check(not player.play("missing"), "missing clip is rejected")
	root.queue_free()
	if failures.is_empty():
		print("CubeForge animation player test: %d/%d PASS" % [checks, checks])
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("CubeForge animation player test: %d failure(s)" % failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
