extends SceneTree

## Pomiar WYDAJNOSCI Z RENDEROWANIEM. Musi lecec w oknie, nie przez --headless.
##
## Po co osobne narzedzie: cala macierz testow uruchamia sie z `--headless`,
## gdzie Godot nie rysuje ani jednej klatki. Benchmarki mierza tam wylacznie
## GDScript i fizyke, wiec ich "30 FPS" nic nie mowi o tym, co widzi gracz.
##
## Mierzymy CZAS KLATKI, nie srednie FPS. Srednia ukrywa zacinanie: 60 FPS ze
## sporadycznymi klatkami po 40 ms czuje sie gorzej niz rowne 45 FPS.
## Dlatego raportujemy mediane, p95, najgorsza klatke i LICZBE ZACIEC.
##
## DWA RODZAJE SCENARIUSZY - i to jest sedno tego narzedzia:
##
##   POSTOJ  - teleport, czekamy az swiat sie doladuje, potem mierzymy.
##             To najlepszy mozliwy przypadek: gracz stoi, nic sie nie streamuje.
##   BIEG    - gracz przemieszcza sie przez caly czas pomiaru, przekraczajac
##             granice chunkow. Doladowywanie trwa bez przerwy.
##
## Pierwsza wersja sondy mierzyla WYLACZNIE postoj i pokazywala rowne 16,7 ms
## wszedzie, podczas gdy gra realnie szarpala. Powod: gracz nie stoi. Biegnac,
## przekracza granice chunka co sekunde-dwie, wiec streaming nie konczy sie
## nigdy. Postoj mowi, ile kosztuje RYSOWANIE swiata. Bieg mowi, ile kosztuje
## jego BUDOWANIE - a to zupelnie inna liczba i to ona decyduje o plynnosci.
##
## Uruchomienie (BEZ --headless):
##   scripts/fps_probe.ps1            - z LOD dekoracji
##   scripts/fps_probe.ps1 -NoLod     - bez LOD, do porownan A/B

const VoxelLod := preload("res://scripts/world/voxel_lod.gd")

const GAME_SCENE := "res://scenes/main.tscn"
## Minimalna rozgrzewka po teleporcie.
const WARMUP_FRAMES := 30
## Ile kolejnych klatek swiat musi byc NIEZMIENNY, zanim zaczniemy mierzyc.
##
## Stala rozgrzewka nie wystarcza i to nie jest teoria: pierwszy przebieg tej
## sondy zmierzyl swiat doladowany w polowie (wezly 1455 i 1458 zamiast 1494),
## a drugi - bo byl wolniejszy - zdazyl doladowac wszystko. Porownanie tych
## dwoch wynikow sugerowalo, ze optymalizacja pogorszyla sprawe, choc mierzyly
## dwa rozne swiaty. Czekamy wiec na stan ustalony, nie na licznik klatek.
const STABLE_FRAMES_REQUIRED := 25
## Bezpiecznik, gdyby swiat nigdy sie nie uspokoil.
const WARMUP_LIMIT := 900
## Klatki wlasciwego pomiaru w scenariuszu postojowym.
const SAMPLE_FRAMES := 120

## Klatka dluzsza niz to jest zacieciem, nie drganiem. Przy 60 Hz budzet klatki
## wynosi 16,7 ms; 25 ms oznacza, ze co najmniej jedna klatka wypadla i gracz
## to widzi jako szarpniecie. Nizszego progu nie stawiamy, zeby nie liczyc
## zwyklego jitteru sterownika.
const HITCH_MS := 25.0

## Punkty i trasy pomiarowe.
##
## `at`     - pozycja startowa.
## `to`     - jesli obecne, scenariusz jest BIEGIEM: gracz plynnie przemieszcza
##            sie z `at` do `to` przez caly pomiar.
## `frames` - dlugosc pomiaru; dla biegu dobrana tak, by predkosc wyszla okolo
##            7 m/s, czyli tyle, ile realnie robi biegnaca postac.
const SCENARIOS := [
	{"name": "postoj: spawn", "at": Vector3(0.0, 3.0, 5.0)},
	{"name": "postoj: las", "at": Vector3(-38.0, 6.0, 24.0)},
	{"name": "postoj: wioska", "at": Vector3(-112.0, 6.0, 80.0)},
	{"name": "postoj: loch", "at": Vector3(38.0, 3.0, -14.0)},
	# 72,9 m w 10 s = 7,3 m/s. Trasa tnie las w poprzek, wiec przekracza
	# najwiecej granic chunkow z dekoracjami.
	{"name": "BIEG: spawn -> las", "at": Vector3(0.0, 3.0, 5.0),
		"to": Vector3(-64.0, 6.0, 40.0), "frames": 600},
	# 62,5 m w 9 s = 6,9 m/s. Dojscie do wioski - tu budynki doladowuja sie
	# gesto i tu wlasnie sonda postojowa lapala najgorsze klatki.
	{"name": "BIEG: las -> wioska", "at": Vector3(-64.0, 6.0, 40.0),
		"to": Vector3(-112.0, 6.0, 80.0), "frames": 540},
]

var _root: Node
var _player: Node3D
var _scenario := 0
var _frame := 0
var _samples: Array[float] = []
var _results: Array[Dictionary] = []
var _ready_to_sample := false
var _stable_frames := 0
var _last_nodes := -1
var _last_primitives := -1
var _settled := false
## Najgorsze wartosci widziane W TRAKCIE pomiaru, nie tylko na jego koncu.
## Przy biegu liczniki rysowania zmieniaja sie co klatke, wiec odczyt z ostatniej
## klatki bylby przypadkowa probka.
var _peak_draw_calls := 0
var _peak_primitives := 0


func _initialize() -> void:
	# --no-lod pozwala zmierzyc ten sam swiat bez LOD. Flage trzeba ustawic
	# ZANIM scena sie zbuduje, bo siatki LOD powstaja w _create_shared_resources.
	var lod_on := not ("--no-lod" in OS.get_cmdline_user_args())
	VoxelLod.enabled = lod_on
	print("LOD dekoracji: ", "WLACZONY" if lod_on else "WYLACZONY")

	var packed := load(GAME_SCENE)
	if packed == null:
		print("FPS_PROBE_FAILED nie mozna wczytac ", GAME_SCENE)
		quit(1)
		return
	_root = packed.instantiate()
	get_root().add_child(_root)
	print("FPS_PROBE start - renderer: ", RenderingServer.get_video_adapter_name())
	print("Scenariuszy: %d (postoj i bieg), prog zaciecia %.0f ms" % [
		SCENARIOS.size(), HITCH_MS])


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
	if not _ready_to_sample:
		# Swiat uznajemy za ustalony, gdy liczba wezlow i prymitywow przestaje
		# sie zmieniac. Prymitywy tolerujemy z marginesem, bo drobne animacje
		# potrafia je ruszac o kilkaset.
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var primitives := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		if nodes == _last_nodes and absi(primitives - _last_primitives) <= 2000:
			_stable_frames += 1
		else:
			_stable_frames = 0
		_last_nodes = nodes
		_last_primitives = primitives

		if _frame < WARMUP_FRAMES:
			return false
		if _stable_frames < STABLE_FRAMES_REQUIRED and _frame < WARMUP_LIMIT:
			return false
		# Kazdy scenariusz - takze bieg - startuje z ustalonego swiata. Inaczej
		# mierzylibysmy doladowywanie punktu startowego zamiast kosztu ruchu.
		_settled = _stable_frames >= STABLE_FRAMES_REQUIRED
		_ready_to_sample = true
		_samples.clear()
		_peak_draw_calls = 0
		_peak_primitives = 0

	var scenario: Dictionary = SCENARIOS[_scenario]
	var total := _sample_frames(scenario)

	# Ruch PRZED pobraniem probki: chcemy, zeby ta klatka juz uwzgledniala
	# koszt streamingu wywolany nowa pozycja.
	if scenario.has("to"):
		var progress := float(_samples.size()) / float(maxi(1, total - 1))
		var from_point: Vector3 = scenario["at"]
		var to_point: Vector3 = scenario["to"]
		# Teleport co klatke, nie ruch fizyczny. Mierzymy koszt STREAMINGU
		# zaleznego od pozycji, a nie zachowanie kontrolera postaci - dzieki
		# temu trasa jest identyczna w kazdym przebiegu i wyniki sa porownywalne.
		_player.global_position = from_point.lerp(to_point, minf(progress, 1.0))

	# delta jest czasem poprzedniej klatki - dokladnie tym, co czuje gracz.
	_samples.append(delta * 1000.0)
	_peak_draw_calls = maxi(_peak_draw_calls,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_peak_primitives = maxi(_peak_primitives,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))

	if _samples.size() < total:
		return false

	_close_scenario()
	if _scenario + 1 >= SCENARIOS.size():
		_report()
		return true
	_enter_scenario(_scenario + 1)
	return false


static func _sample_frames(scenario: Dictionary) -> int:
	return int(scenario.get("frames", SAMPLE_FRAMES))


func _enter_scenario(index: int) -> void:
	_scenario = index
	_frame = 0
	_ready_to_sample = false
	_stable_frames = 0
	_last_nodes = -1
	_last_primitives = -1
	_settled = false
	var scenario: Dictionary = SCENARIOS[index]
	var at: Vector3 = scenario["at"]
	_player.global_position = at
	if scenario.has("to"):
		var to_point: Vector3 = scenario["to"]
		var seconds := float(_sample_frames(scenario)) / 60.0
		print("  -> %s, %.0f m w %.0f s (%.1f m/s)" % [
			scenario["name"], at.distance_to(to_point), seconds,
			at.distance_to(to_point) / maxf(0.001, seconds)])
	else:
		print("  -> %s @ %s" % [scenario["name"], at])


func _close_scenario() -> void:
	var scenario: Dictionary = SCENARIOS[_scenario]
	var sorted := _samples.duplicate()
	sorted.sort()
	var hitches := 0
	for value in _samples:
		if value > HITCH_MS:
			hitches += 1
	_results.append({
		"name": scenario["name"],
		"moving": scenario.has("to"),
		"median": _percentile(sorted, 0.50),
		"p95": _percentile(sorted, 0.95),
		"worst": sorted[sorted.size() - 1],
		"hitches": hitches,
		"frames": _samples.size(),
		"draw_calls": _peak_draw_calls,
		"primitives": _peak_primitives,
		"video_mem": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		"settled": _settled,
	})


static func _percentile(sorted_samples: Array, ratio: float) -> float:
	if sorted_samples.is_empty():
		return 0.0
	var index := int(floor(float(sorted_samples.size() - 1) * ratio))
	return float(sorted_samples[index])


func _report() -> void:
	print("")
	print("%-22s %9s %9s %9s %8s %8s %10s" % [
		"scenariusz", "mediana", "p95", "najgorsza", "zaciec", "rysowan", "prymitywow"])
	var worst_static_p95 := 0.0
	var worst_moving_p95 := 0.0
	var moving_hitches := 0
	var moving_frames := 0
	for entry in _results:
		print("%-22s %7.1fms %7.1fms %7.1fms %5d/%3d %8d %10d" % [
			entry["name"], entry["median"], entry["p95"], entry["worst"],
			int(entry["hitches"]), int(entry["frames"]),
			int(entry["draw_calls"]), int(entry["primitives"])])
		if bool(entry["moving"]):
			worst_moving_p95 = maxf(worst_moving_p95, float(entry["p95"]))
			moving_hitches += int(entry["hitches"])
			moving_frames += int(entry["frames"])
		else:
			worst_static_p95 = maxf(worst_static_p95, float(entry["p95"]))

	print("")
	print("POSTOJ - koszt rysowania swiata: najgorsze p95 %.1f ms" % worst_static_p95)
	# Ta liczba jest wazniejsza od wszystkich powyzej: gracz sie porusza.
	var rate := 100.0 * float(moving_hitches) / float(maxi(1, moving_frames))
	print("BIEG   - koszt budowania swiata: najgorsze p95 %.1f ms, zaciec %d na %d klatek (%.1f%%)" % [
		worst_moving_p95, moving_hitches, moving_frames, rate])
	print("")

	# Werdykt stawiamy na biegu, nie na postoju. Rowne 60 FPS w bezruchu przy
	# szarpaniu w ruchu to nie jest plynna gra.
	if worst_moving_p95 <= 16.7 and rate < 0.5:
		print("FPS_PROBE_OK plynnie takze w ruchu")
	elif worst_moving_p95 <= 22.0 and rate < 2.0:
		print("FPS_PROBE_OK w ruchu powyzej 45 FPS, pojedyncze zaciecia")
	elif rate < 5.0:
		print("FPS_PROBE_WARN gra szarpie w ruchu - %.1f%% klatek to zaciecia" % rate)
	else:
		print("FPS_PROBE_SLOW ciagle szarpanie w ruchu - %.1f%% klatek to zaciecia" % rate)
	print("Pamiec wideo: %.1f MB" % (float(_results[0]["video_mem"]) / 1048576.0))
	for entry in _results:
		if not bool(entry["settled"]):
			print("UWAGA: '%s' nie wystartowal z ustalonego swiata - tej liczby nie porownuj" % entry["name"])


func _find_player(node: Node) -> Node3D:
	if node.is_in_group("player") and node is Node3D:
		return node
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null
