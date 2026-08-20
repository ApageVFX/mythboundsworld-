extends SceneTree

## Krok 2 bloku lochow: czy uklad zamienia sie w PRZEJEZDNE komorki podlogi.
##
## Najwazniejszy niezmiennik to przejezdnosc. Generator zostawia miedzy
## prostokatami odstep jednej komorki, zeby sciany sie nie zlewaly - jesli
## drazenie przejsc nie zadziala, loch jest zbiorem szczelnych pudelek,
## a gracz stoi w wejsciu i nie ma dokad isc.
##
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://tests/dungeon_cells_test.gd

const Layout := preload("res://scripts/world/dungeon_layout.gd")
const Cells := preload("res://scripts/world/dungeon_cells.gd")

const SEEDS := 60
const TIERS := [1, 2, 3, 4]

var failures: Array[String] = []
var checked := 0
var worst_instances := 0


func _initialize() -> void:
	for tier in TIERS:
		for i in range(SEEDS):
			var layout_seed: int = 100000 + i * 7919 + tier * 13
			_check_layout(Layout.generate(layout_seed, tier), layout_seed, tier)

	print("Najciezszy zmierzony loch: %d instancji (podloga + sufit + sciany)" % worst_instances)

	# STRAZNIK CISZY: test, ktory przerwal sie na bledzie skryptu, ma zero
	# zebranych bledow i raportowalby sukces. Sprawdzamy, czy w ogole cokolwiek
	# policzyl.
	if checked <= 0:
		_fail("straznik", "zaden uklad nie zostal sprawdzony")
	if worst_instances <= 0:
		_fail("straznik", "zero zmierzonych instancji - modul nie zadzialal")
	if failures.is_empty():
		print("DUNGEON_CELLS_TEST_OK (%d ukladow)" % checked)
		quit(0)
	else:
		for line in failures:
			print("FAIL: ", line)
		print("DUNGEON_CELLS_TEST_FAILED (%d bledow)" % failures.size())
		quit(1)


func _fail(context: String, message: String) -> void:
	if failures.size() < 30:
		failures.append("%s - %s" % [context, message])


func _check_layout(layout: Dictionary, layout_seed: int, tier: int) -> void:
	checked += 1
	var ctx := "seed=%d tier=%d" % [layout_seed, tier]
	var result := Cells.from_layout(layout)
	var cells: Dictionary = result["cells"]

	if cells.is_empty():
		_fail(ctx, "zero komorek podlogi")
		return

	var segments: Array = layout["segments"]

	# 1. Kazdy prostokat segmentu w calosci wypelniony - zadnych dziur w podlodze.
	for segment in segments:
		var rect: Rect2i = segment["rect"]
		var holes := 0
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			for z in range(rect.position.y, rect.position.y + rect.size.y):
				if not cells.has(Vector2i(x, z)):
					holes += 1
		if holes > 0:
			_fail(ctx, "segment %d ma %d dziur w podlodze" % [segment["id"], holes])
			break

	# 2. PRZEJEZDNOSC. Z wejscia da sie dojsc do kazdej komorki.
	var start: Vector2i = Cells.entrance_cell(layout)
	if not cells.has(start):
		_fail(ctx, "komorka wejscia poza podloga")
		return
	var seen: Dictionary = Cells.reachable(cells, start)
	if seen.size() != cells.size():
		_fail(ctx, "loch nieprzejezdny: osiagalne %d z %d komorek" % [seen.size(), cells.size()])

	# 3. Kazde polaczenie z ukladu ma faktycznie wydrazone przejscie.
	var doorways: Array = result["doorways"]
	var expected := 0
	for segment in segments:
		var links: Array = segment["connections"]
		expected += links.size()
	expected = expected / 2
	if doorways.size() != expected:
		_fail(ctx, "przejsc %d, polaczen w ukladzie %d" % [doorways.size(), expected])
	for doorway in doorways:
		var carved: Array = doorway["cells"]
		if carved.is_empty():
			_fail(ctx, "polaczenie %d-%d bez przejscia" % [doorway["from"], doorway["to"]])
			break

	# 4. Sala bossa i kazdy ukryty pokoj musza byc osiagalne z wejscia.
	for segment in segments:
		if segment["kind"] != Layout.KIND_BOSS and segment["kind"] != Layout.KIND_HIDDEN:
			continue
		var rect: Rect2i = segment["rect"]
		var middle := rect.position + rect.size / 2
		if not seen.has(middle):
			_fail(ctx, "%s (segment %d) nieosiagalny z wejscia" % [segment["kind"], segment["id"]])

	# 5. Budzet rysowania. Sciana staje tam, gdzie podloga graniczy z pustka -
	#    ta sama regula co w Zapomnianym Gaju. Liczymy, zeby krok 3 nie budowal
	#    w ciemno na Intel UHD 620.
	var walls := 0
	var sides := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for key in cells:
		var cell: Vector2i = key
		for side in sides:
			if not cells.has(cell + side):
				walls += 1
	var instances := cells.size() * 2 + walls
	worst_instances = maxi(worst_instances, instances)
	if instances > 8000:
		_fail(ctx, "budzet przekroczony: %d instancji" % instances)

	# 6. Obrys musi obejmowac wszystkie komorki.
	var bounds: Rect2i = result["bounds"]
	for key in cells:
		if not bounds.has_point(key):
			_fail(ctx, "komorka %s poza obrysem %s" % [key, bounds])
			break
