extends SceneTree

const SAMPLE_FRAMES := 180
var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for _frame in range(60): await process_frame
	var streamer = game.get_node_or_null("StreamedWorldResources")
	var detail_chunks := int(game.chunk_world.get_stats().detail_chunks)
	var resources := int(streamer.get_resource_count()) if streamer != null else 0
	_check(streamer != null and not streamer.is_processing(), "regional streamer remains event-driven")
	_check(resources <= detail_chunks * 2, "regional budget never exceeds one herb and one water source per detailed chunk")
	var started := Time.get_ticks_msec()
	for _frame in range(SAMPLE_FRAMES): await process_frame
	var elapsed := maxf(.001, float(Time.get_ticks_msec() - started) / 1000.0)
	var loop_fps := SAMPLE_FRAMES / elapsed
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_check(loop_fps >= 30.0, "headless regional-world loop stays above 30 fps")
	_check(nodes <= 1100, "Living Regions keeps the integrated node budget below 1100")
	var marker := "MYTHBOUNDS_LIVING_REGIONS_BENCHMARK_OK" if failures.is_empty() else "MYTHBOUNDS_LIVING_REGIONS_BENCHMARK_FAILED"
	print("%s loop_fps=%.1f nodes=%d resources=%d detail_chunks=%d" % [marker, loop_fps, nodes, resources, detail_chunks])
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, label: String) -> void:
	if not condition: failures.append(label)
