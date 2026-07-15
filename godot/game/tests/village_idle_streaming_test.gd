extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var game := scene.instantiate()
	root.add_child(game)
	for _frame in range(360):
		await process_frame
	var loaded: bool = bool(game.world_poi_system.is_loaded())
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	print("VILLAGE_IDLE_DIAGNOSTIC loaded=%s nodes=%d player=%s active=%s covered=%s" % [
		str(loaded), nodes, str(game.player.global_position),
		str(game.chunk_world.get_active_chunk_coords()),
		str(game.world_poi_system.get_covered_chunk_coords()),
	])
	# Horizon Streaming 0.31 keeps 61 terrain chunks but only 13 detailed chunks.
	# The budget still protects the UHD 620 target from an accidental village
	# load or an unbounded node leak while allowing the visible 80 m horizon.
	if not loaded and nodes <= 1000:
		print("MYTHBOUNDS_VILLAGE_IDLE_OK")
		quit(0)
	else:
		push_error("MYTHBOUNDS_VILLAGE_IDLE_FAILED")
		quit(1)
