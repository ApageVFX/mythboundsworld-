extends SceneTree

var failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		push_error("Nie można wczytać sceny głównej")
		quit(1)
		return
	var game := scene.instantiate()
	root.add_child(game)
	for _frame in range(360):
		await process_frame
	var player := get_first_node_in_group("player")
	if player == null or not is_instance_valid(player):
		failures.append("player disappeared")
	if get_nodes_in_group("enemies").size() != 5:
		failures.append("enemy count changed without combat")
	var chunk_world := game.get_node_or_null("ChunkWorld")
	if chunk_world == null or int(chunk_world.get_stats().active_chunks) != 221:
		failures.append("streamed chunk ground missing")
	if chunk_world != null and int(chunk_world.get_stats().detail_chunks) != 13:
		failures.append("near detail ring missing")
	if Performance.get_monitor(Performance.OBJECT_NODE_COUNT) > 1950:
		failures.append("unexpected node count")
	if failures.is_empty():
		print("CUBEFORGE_SOAK_OK nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		quit(0)
	else:
		push_error("CUBEFORGE_SOAK_FAILED: %s" % failures)
		quit(1)
