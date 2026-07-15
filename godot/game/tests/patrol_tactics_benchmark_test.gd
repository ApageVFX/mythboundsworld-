extends SceneTree

const SAMPLE_FRAMES := 240
var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for _frame in range(45): await process_frame
	var definition: Dictionary = game._rest_encounter_definition("patrol", "purrian_meadow")
	game._spawn_rest_encounter({"outcome":"patrol","encounter_seed":3401}, definition)
	for _frame in range(20): await process_frame
	var controllers := get_nodes_in_group("patrol_tactics_controller")
	var members := get_nodes_in_group("class_patrol_enemy")
	_check(controllers.size() == 1 and members.size() == 3, "one coordinator owns exactly three patrol members")
	_check(controllers[0].is_processing(), "coordinator uses one bounded low-frequency process")
	var started := Time.get_ticks_msec()
	for _frame in range(SAMPLE_FRAMES): await process_frame
	var elapsed := maxf(.001, float(Time.get_ticks_msec() - started) / 1000.0)
	var loop_fps := SAMPLE_FRAMES / elapsed
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_check(loop_fps >= 30.0, "coordinated patrol loop stays above 30 fps")
	_check(nodes <= 1120, "patrol scene remains below the 1120-node UHD 620 budget")
	var marker := "MYTHBOUNDS_PATROL_TACTICS_BENCHMARK_OK" if failures.is_empty() else "MYTHBOUNDS_PATROL_TACTICS_BENCHMARK_FAILED"
	print("%s loop_fps=%.1f nodes=%d coordinators=%d members=%d" % [marker, loop_fps, nodes, controllers.size(), members.size()])
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error(label)
