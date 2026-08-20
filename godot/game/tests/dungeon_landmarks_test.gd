extends SceneTree

## Komnaty-landmarki: czy dodaja roznorodnosc, NIE lamiac przejezdnosci.
##
## Wzory dzialaja przez usuwanie komorek podlogi, co zostawia lity kamien -
## sciany generuja sie wokol kazdej pustki. Najgrozniejszy blad tego modulu to
## odciecie fragmentu lochu od wejscia, wiec to jest tu glowna kontrola.
##
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://tests/dungeon_landmarks_test.gd

const Layout := preload("res://scripts/world/dungeon_layout.gd")
const Cells := preload("res://scripts/world/dungeon_cells.gd")
const Landmarks := preload("res://scripts/world/dungeon_landmarks.gd")

const SEEDS := 40
const TIERS := [1, 2, 3, 4]

var failures: Array[String] = []
var checked := 0
var kind_counts := {}
var total_landmarks := 0
var dungeons_with_landmark := 0


func _initialize() -> void:
	for tier in TIERS:
		for i in range(SEEDS):
			var layout_seed: int = 500000 + i * 6151 + tier * 29
			_check(Layout.generate(layout_seed, tier), layout_seed, tier)

	_check_determinism()
	_check_rollback()

	print("Landmarkow razem: %d w %d z %d lochow" % [total_landmarks, dungeons_with_landmark, checked])

	# STRAZNIK CISZY: test, ktory przerwal sie na bledzie skryptu, ma zero
	# zebranych bledow i raportowalby sukces. Sprawdzamy, czy w ogole cokolwiek
	# policzyl.
	if checked <= 0:
		_fail("straznik", "zaden loch nie zostal sprawdzony")
	if total_landmarks <= 0:
		_fail("straznik", "zero landmarkow - modul nie zadzialal")
	for kind in kind_counts:
		print("  %-16s %d" % [kind, kind_counts[kind]])

	if failures.is_empty():
		print("DUNGEON_LANDMARKS_TEST_OK (%d lochow)" % checked)
		quit(0)
	else:
		for line in failures:
			print("FAIL: ", line)
		print("DUNGEON_LANDMARKS_TEST_FAILED (%d bledow)" % failures.size())
		quit(1)


func _fail(context: String, message: String) -> void:
	if failures.size() < 25:
		failures.append("%s - %s" % [context, message])


func _check(layout: Dictionary, layout_seed: int, tier: int) -> void:
	checked += 1
	var ctx := "seed=%d tier=%d" % [layout_seed, tier]
	var data := Cells.from_layout(layout)
	var cells: Dictionary = data["cells"]
	var before := cells.size()
	var start: Vector2i = Cells.entrance_cell(layout)

	var placed: Array = Landmarks.apply(layout, cells)
	total_landmarks += placed.size()
	if placed.size() > 0:
		dungeons_with_landmark += 1

	# 1. NAJWAZNIEJSZE: loch zostaje przejezdny po ostemplowaniu.
	if not Cells.layout_is_connected(cells, start):
		var seen: Dictionary = Cells.reachable(cells, start)
		_fail(ctx, "landmarki rozspojnily loch: %d z %d komorek" % [seen.size(), cells.size()])

	# 2. Sala bossa musi zostac osiagalna - inaczej lochu nie da sie ukonczyc.
	var segments: Array = layout["segments"]
	var reachable: Dictionary = Cells.reachable(cells, start)
	for segment in segments:
		if segment["kind"] != Layout.KIND_BOSS:
			continue
		var rect: Rect2i = segment["rect"]
		var found := false
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			for z in range(rect.position.y, rect.position.y + rect.size.y):
				if reachable.has(Vector2i(x, z)):
					found = true
					break
			if found:
				break
		if not found:
			_fail(ctx, "sala bossa odcieta przez landmark")

	# 3. Limit per tier jest respektowany.
	var cap: int = int(Landmarks.LANDMARKS_PER_TIER.get(tier, 1))
	if placed.size() > cap:
		_fail(ctx, "landmarkow %d, limit tieru %d" % [placed.size(), cap])

	# 4. Kazdy landmark faktycznie zmienil ksztalt i ma znany rodzaj.
	for entry in placed:
		var kind: String = entry["kind"]
		if not Landmarks.KINDS.has(kind):
			_fail(ctx, "nieznany rodzaj landmarku: %s" % kind)
		var feature: Array = entry["feature_cells"]
		if feature.is_empty():
			_fail(ctx, "landmark %s nic nie zmienil" % kind)
		kind_counts[kind] = int(kind_counts.get(kind, 0)) + 1

	# 5. Landmarki tylko UBYWAJA komorek - nigdy nie rozszerzaja lochu.
	if cells.size() > before:
		_fail(ctx, "landmarki dodaly komorki: %d -> %d" % [before, cells.size()])


## Ten sam seed musi dac te same landmarki, inaczej zapis nie odtworzy lochu.
func _check_determinism() -> void:
	for tier in TIERS:
		var layout := Layout.generate(7777, tier)
		var first := Cells.from_layout(layout)
		var second := Cells.from_layout(layout)
		var a: Array = Landmarks.apply(layout, first["cells"])
		var b: Array = Landmarks.apply(layout, second["cells"])
		if a.size() != b.size():
			_fail("determinizm tier=%d" % tier, "rozna liczba landmarkow")
			continue
		for i in range(a.size()):
			if a[i]["kind"] != b[i]["kind"] or a[i]["segment"] != b[i]["segment"]:
				_fail("determinizm tier=%d" % tier, "landmark %d rozny miedzy przebiegami" % i)
				break
		if (first["cells"] as Dictionary).size() != (second["cells"] as Dictionary).size():
			_fail("determinizm tier=%d" % tier, "rozna liczba komorek po ostemplowaniu")


## Wzor, ktory rozspojnilby loch, ma zostac cofniety w calosci.
## Sprawdzamy to na sztucznej komnacie waskiej jak korytarz: monolit
## z marginesem 3 nie ma tam prawa nic wyciac.
func _check_rollback() -> void:
	var cells := {}
	for x in range(0, 12):
		for z in range(0, 5):
			cells[Vector2i(x, z)] = true
	var before := cells.size()
	var layout := {
		"seed": 1234, "tier": 4,
		"segments": [
			{"id": 0, "kind": Layout.KIND_ENTRANCE, "rect": Rect2i(0, 0, 4, 5),
				"connections": [1], "depth": 0, "tags": []},
			{"id": 1, "kind": Layout.KIND_ROOM, "rect": Rect2i(4, 0, 8, 5),
				"connections": [0], "depth": 1, "tags": []},
		],
	}
	Landmarks.apply(layout, cells)
	if not Cells.layout_is_connected(cells, Vector2i(2, 2)):
		_fail("rollback", "waska komnata zostala rozspojniona")
	if cells.size() > before:
		_fail("rollback", "cofniecie dodalo komorki")
