extends SceneTree

const Clock = preload("res://scripts/world/world_clock.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var clock := Clock.new()
	clock.game_minutes_per_real_second = 4.0
	root.add_child(clock)
	clock.set_process(false)
	_check(clock.get_time_text() == "Day 1  08:00", "clock starts at the readable morning time")
	_check(clock.get_phase() == "day" and not clock.is_night(), "08:00 is daytime")
	clock.advance(15.0)
	_check(is_equal_approx(clock.minute_of_day, 540.0), "normal speed advances four game minutes per second")
	clock.set_resting(true)
	clock.advance(3.0)
	_check(is_equal_approx(clock.minute_of_day, 600.0), "resting advances time at the five-times multiplier")
	_check(clock.is_resting() and is_equal_approx(clock.speed_multiplier, 5.0), "resting state is exposed to UI")
	clock.advance_game_minutes(12.0 * 60.0)
	_check(clock.get_phase() == "night" and clock.is_night(), "clock classifies night consistently")
	_check(clock.minutes_until_dawn() > 0.0 and clock.minutes_until_dawn() <= 9.0 * 60.0, "night reports a bounded wait until dawn")
	var saved := clock.export_data()
	var restored := Clock.new()
	root.add_child(restored)
	restored.set_process(false)
	_check(restored.import_data(saved), "clock state imports from save payload")
	_check(restored.day == clock.day and is_equal_approx(restored.minute_of_day, clock.minute_of_day), "save round-trip preserves day and time")
	_check(not restored.is_resting(), "loading never leaves the player trapped in a rest state")
	restored.advance_game_minutes(restored.minutes_until_dawn())
	_check(restored.get_time_text().ends_with("06:00") and restored.get_phase() == "dawn", "rest can land exactly at dawn")
	var dawn_day := restored.day
	restored.advance_game_minutes(24.0 * 60.0)
	_check(restored.day == dawn_day + 1, "crossing a full day increments the day counter")
	clock.queue_free()
	restored.queue_free()
	if failures.is_empty():
		print("MYTHBOUNDS_WORLD_CLOCK_OK")
		quit(0)
	else:
		print("MYTHBOUNDS_WORLD_CLOCK_FAILED: ", failures)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		failures.append(message)
		push_error("FAIL: %s" % message)
