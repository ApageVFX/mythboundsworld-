extends SceneTree

## Pomiar WYDAJNOSCI Z RENDEROWANIEM. Musi lecec w oknie, nie przez --headless.
##
## Po co osobne narzedzie: cala macierz testow uruchamia sie z `--headless`,
## gdzie Godot nie rysuje ani jednej klatki. Benchmarki mierza tam wylacznie
## GDScript i fizyke, wiec ich "30 FPS" nic nie mowi o tym, co widzi gracz.
## Na Intel UHD 620 waskim gardlem jest GPU, a tej strony nikt dotad nie zmierzyl.
##
## Mierzymy CZAS KLATKI, nie srednie FPS. Srednia ukrywa zacinanie: 60 FPS ze
## sporadycznymi klatkami po 40 ms czuje sie gorzej niz rowne 45 FPS.
## Dlatego raportujemy mediane, p95 i najgorsza klatke - plynnosc mieszka
## w ogonie rozkladu.
##
## Uruchomienie (BEZ --headless):
##   Godot_v4.7-stable_win64.exe --path godot/game \
##       --script res://scripts/debug/fps_probe.gd
##
## Albo wygodniej: scripts/fps_probe.ps1

const GAME_SCENE := "res://scenes/main.tscn"
## Klatki rozgrzewki po teleporcie - streaming i cienie musza sie ustabilizowac.
const WARMUP_FRAMES := 45
## Klatki wlasciwego pomiaru na scenariusz.
const SAMPLE_FRAMES := 120

## Punkty pomiarowe. Wspolrzedne swiata, dobrane pod istniejaca mape:
## spawn, otwarty las, okolice First Hearth i wnetrze wioski.
const SCENARIOS := [
	{"name": "spawn", "at": Vector3(0.0, 3.0, 5.0)},
	{"name": "las", "at": Vector3(-38.0, 6.0, 24.0)},
	{"name": "dojscie do wioski", "at": Vector3(-96.0, 6.0, 62.0)},
	{"name": "wnetrze wioski", "at": Vector3(-112.0, 6.0, 80.0)},
	{"name": "wejscie do lochu", "at": Vector3(38.0, 3.0, -14.0)},
]

var _root: Node
var _player: Node3D
var _scenario := 0
var _frame := 0
var _samples: Array[float] = []
var _results: Array[Dictionary] = []
var _ready_to_sample := false


func _initialize() -> void:
	var packed := load(GAME_SCENE)
	if packed == null:
		print("FPS_PROBE_FAILED nie mozna wczytac ", GAME_SCENE)
		quit(1)
		return
	_root = packed.instantiate()
	get_root().add_child(_root)
	print("FPS_PROBE start - renderer: ", RenderingServer.get_video_adapter_name())
	print("Scenariuszy: %d, rozgrzewka %d klatek, pomiar %d klatek" % [
		SCENARIOS.size(), WARMUP_FRAMES, SAMPLE_FRAMES])


func _process(delta: float) -> bool:
	if _root == null:
		return true
	if _player == null:
		_player = _find_player(_root)
		if _player == null:
			# Scena moze potrzebowac kilku klatek na zbudowanie swiata.
			_frame += 1
			return _frame > 600
		_enter_scenario(0)
		return false

	_frame += 1
	if _frame <= WARMUP_FRAMES:
		return false

	if not _ready_to_sample:
		_ready_to_sample = true
		_samples.clear()

	# delta jest czasem poprzedniej klatki - dokladnie tym, co czuje gracz.
	_samples.append(delta * 1000.0)
	if _samples.size() < SAMPLE_FRAMES:
		return false

	_close_scenario()
	if _scenario + 1 >= SCENARIOS.size():
		_report()
		return true
	_enter_scenario(_scenario + 1)
	return false


func _enter_scenario(index: int) -> void:
	_scenario = index
	_frame = 0
	_ready_to_sample = false
	var scenario: Dictionary = SCENARIOS[index]
	var at: Vector3 = scenario["at"]
	_player.global_position = at
	print("  -> %s @ %s" % [scenario["name"], at])


func _close_scenario() -> void:
	var scenario: Dictionary = SCENARIOS[_scenario]
	var sorted := _samples.duplicate()
	sorted.sort()
	_results.append({
		"name": scenario["name"],
		"median": _percentile(sorted, 0.50),
		"p95": _percentile(sorted, 0.95),
		"worst": sorted[sorted.size() - 1],
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"video_mem": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
	})


static func _percentile(sorted_samples: Array, ratio: float) -> float:
	if sorted_samples.is_empty():
		return 0.0
	var index := int(floor(float(sorted_samples.size() - 1) * ratio))
	return float(sorted_samples[index])


func _report() -> void:
	print("")
	print("%-22s %9s %9s %9s %8s %10s %8s" % [
		"scenariusz", "mediana", "p95", "najgorsza", "rysowan", "prymitywow", "wezlow"])
	var worst_p95 := 0.0
	for entry in _results:
		print("%-22s %7.1fms %7.1fms %7.1fms %8d %10d %8d" % [
			entry["name"], entry["median"], entry["p95"], entry["worst"],
			int(entry["draw_calls"]), int(entry["primitives"]), int(entry["nodes"])])
		worst_p95 = maxf(worst_p95, float(entry["p95"]))

	print("")
	# 16,7 ms to 60 FPS, 33,3 ms to 30 FPS. Plynnosc oceniamy po p95, bo to
	# ona decyduje, czy gra "zacina", a nie srednia.
	if worst_p95 <= 16.7:
		print("FPS_PROBE_OK plynne 60 FPS we wszystkich scenariuszach (najgorsze p95 %.1f ms)" % worst_p95)
	elif worst_p95 <= 22.0:
		print("FPS_PROBE_OK powyzej 45 FPS, ale bez zapasu (najgorsze p95 %.1f ms)" % worst_p95)
	elif worst_p95 <= 33.3:
		print("FPS_PROBE_WARN miedzy 30 a 45 FPS (najgorsze p95 %.1f ms)" % worst_p95)
	else:
		print("FPS_PROBE_SLOW ponizej 30 FPS (najgorsze p95 %.1f ms)" % worst_p95)
	print("Pamiec wideo: %.1f MB" % (float(_results[0]["video_mem"]) / 1048576.0))


func _find_player(node: Node) -> Node3D:
	if node.is_in_group("player") and node is Node3D:
		return node
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null
