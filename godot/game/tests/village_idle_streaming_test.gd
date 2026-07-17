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
	# Visual Pass 0.40 rozszerza horyzont do 145 chunkow terenu (promien 8);
	# detale to nadal 13 chunkow. Zmierzone idle to ~1293 wezly - budzet 1450
	# nadal chroni UHD 620 przed przypadkowym zaladowaniem wioski lub wyciekiem.
	if not loaded and nodes <= 1450:
		print("MYTHBOUNDS_VILLAGE_IDLE_OK")
		quit(0)
	else:
		push_error("MYTHBOUNDS_VILLAGE_IDLE_FAILED")
		quit(1)
