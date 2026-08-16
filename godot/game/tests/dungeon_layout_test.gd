extends SceneTree

## Krok 1 bloku lochow: weryfikacja generatora ukladu.
## 200 seedow x 4 tiery = 800 ukladow. Sprawdzamy niezmienniki z kontraktu
## docs/DUNGEON_GENERATOR_041.md, nie wyglad.
##
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://tests/dungeon_layout_test.gd

const Layout := preload("res://scripts/world/dungeon_layout.gd")

const SEEDS := 200
const TIERS := [1, 2, 3, 4]

var failures: Array[String] = []
var checked := 0


func _initialize() -> void:
	for tier in TIERS:
		for i in range(SEEDS):
			var layout_seed: int = 100000 + i * 7919 + tier * 13
			var result: Dictionary = Layout.generate(layout_seed, tier)
			_check(result, layout_seed, tier)
	_check_determinism()
	_check_hard_limit()

	if failures.is_empty():
		print("DUNGEON_LAYOUT_TEST_OK (%d ukladow)" % checked)
		quit(0)
	else:
		for line in failures:
			print("FAIL: ", line)
		print("DUNGEON_LAYOUT_TEST_FAILED (%d bledow / %d ukladow)" % [failures.size(), checked])
		quit(1)


func _fail(context: String, message: String) -> void:
	if failures.size() < 40:
		failures.append("%s - %s" % [context, message])


func _check(result: Dictionary, layout_seed: int, tier: int) -> void:
	checked += 1
	var ctx := "seed=%d tier=%d" % [layout_seed, tier]

	if result.is_empty() or not result.has("segments"):
		_fail(ctx, "pusty wynik generatora")
		return

	var segments: Array = result["segments"]
	if segments.is_empty():
		_fail(ctx, "zero segmentow")
		return

	# 1. Twardy limit wlasciciela.
	if segments.size() > 28:
		_fail(ctx, "przekroczony limit 28 segmentow (%d)" % segments.size())

	# 2. Dokladnie jedno wejscie i dokladnie jedna sala bossa.
	var entrances := 0
	var bosses := 0
	for segment in segments:
		if segment["kind"] == Layout.KIND_ENTRANCE:
			entrances += 1
		elif segment["kind"] == Layout.KIND_BOSS:
			bosses += 1
	if entrances != 1:
		_fail(ctx, "wejsc: %d (ma byc 1)" % entrances)
	if bosses != 1:
		_fail(ctx, "sal bossa: %d (ma byc 1)" % bosses)

	# 3. Wejscie jest pierwsze i lezy w poczatku ukladu.
	if segments[0]["kind"] != Layout.KIND_ENTRANCE:
		_fail(ctx, "segment 0 nie jest wejsciem")

	# 4. Zero nachodzacych sie prostokatow - z odstepem, wiec takze zero
	#    stykajacych sie scian.
	for i in range(segments.size()):
		for j in range(i + 1, segments.size()):
			var a: Rect2i = segments[i]["rect"]
			var b: Rect2i = segments[j]["rect"]
			if a.intersects(b):
				_fail(ctx, "segmenty %d i %d nachodza na siebie" % [i, j])

	# 5. Spojnosc: BFS z wejscia musi dosiegnac kazdy segment.
	var seen := {}
	var queue: Array[int] = [0]
	seen[0] = true
	while not queue.is_empty():
		var current: int = queue.pop_front()
		# Przypisanie do zmiennej z typem jest konieczne: indeksowanie Dictionary
		# daje Variant, a po Variancie GDScript nie pozwala iterowac.
		var neighbours: Array = segments[current]["connections"]
		for neighbour in neighbours:
			if not seen.has(neighbour):
				seen[neighbour] = true
				queue.append(neighbour)
	if seen.size() != segments.size():
		_fail(ctx, "uklad niespojny: osiagalnych %d z %d" % [seen.size(), segments.size()])

	# 6. Sala bossa jest osiagalna i jest lisciem kregoslupa.
	for segment in segments:
		if segment["kind"] != Layout.KIND_BOSS:
			continue
		if not seen.has(segment["id"]):
			_fail(ctx, "sala bossa nieosiagalna")
		if segment["connections"].size() != 1:
			_fail(ctx, "sala bossa ma %d polaczen (ma byc 1)" % segment["connections"].size())

	# 7. Ukryty pokoj zawsze lisciem i zawsze przy komnacie.
	for segment in segments:
		if segment["kind"] != Layout.KIND_HIDDEN:
			continue
		if segment["connections"].size() != 1:
			_fail(ctx, "ukryty pokoj %d ma %d polaczen (ma byc 1)" % [segment["id"], segment["connections"].size()])
		else:
			var host: int = segment["connections"][0]
			if segments[host]["kind"] != Layout.KIND_ROOM:
				_fail(ctx, "ukryty pokoj wisi na %s zamiast na komnacie" % segments[host]["kind"])
		if not segment["tags"].has("concealed"):
			_fail(ctx, "ukryty pokoj bez tagu concealed")

	# 8. Budzet tieru - liczymy kregoslup, ukryte pokoje sa dodatkiem.
	var spec: Dictionary = Layout.TIERS[tier]
	var budget: int = result["budget"]
	if budget < spec["min"] or budget > spec["max"]:
		_fail(ctx, "budzet %d poza widelkami %d-%d" % [budget, spec["min"], spec["max"]])

	# 8a. Kregoslup musi faktycznie dobic do budzetu. Bez tej kontroli generator
	#     moze sie zakleszczyc i po cichu oddac loch dlugosci 11 przy budzecie 25.
	var spine: int = result["spine_length"]
	if spine < budget:
		_fail(ctx, "kregoslup %d krotszy niz budzet %d" % [spine, budget])

	# 9. Liczba ukrytych pokoi w widelkach tieru.
	var hidden_span: Vector2i = spec["hidden"]
	var hidden: int = result["hidden_count"]
	if hidden > hidden_span.y:
		_fail(ctx, "ukrytych pokoi %d, maksimum %d" % [hidden, hidden_span.y])

	# 10. Sloty pulapek w widelkach tieru.
	var trap_span: Vector2i = spec["traps"]
	var traps: int = result["trap_slots"]
	if traps < trap_span.x or traps > trap_span.y:
		_fail(ctx, "slotow pulapek %d poza widelkami %d-%d" % [traps, trap_span.x, trap_span.y])

	# 11. Zaden segment nie ma zerowego rozmiaru.
	for segment in segments:
		var rect: Rect2i = segment["rect"]
		if rect.size.x <= 0 or rect.size.y <= 0:
			_fail(ctx, "segment %d ma rozmiar %s" % [segment["id"], rect.size])


## Ten sam seed musi dac identyczny uklad - inaczej save nie odtworzy lochu.
func _check_determinism() -> void:
	for tier in TIERS:
		var first: Dictionary = Layout.generate(4242, tier)
		var second: Dictionary = Layout.generate(4242, tier)
		var a: Array = first["segments"]
		var b: Array = second["segments"]
		if a.size() != b.size():
			_fail("determinizm tier=%d" % tier, "rozna liczba segmentow: %d vs %d" % [a.size(), b.size()])
			continue
		for i in range(a.size()):
			if a[i]["rect"] != b[i]["rect"] or a[i]["kind"] != b[i]["kind"]:
				_fail("determinizm tier=%d" % tier, "segment %d rozny miedzy przebiegami" % i)
				break


## Rozne seedy maja dawac rozne uklady - to jest oczekiwanie wlasciciela
## "kazdy loch stara sie byc inny".
func _check_hard_limit() -> void:
	var shapes := {}
	for i in range(120):
		var result: Dictionary = Layout.generate(900000 + i * 31, 3)
		var key := ""
		var produced: Array = result["segments"]
		for segment in produced:
			key += "%s%s;" % [segment["kind"], segment["rect"]]
		shapes[key] = true
	if shapes.size() < 100:
		_fail("roznorodnosc", "120 seedow dalo tylko %d roznych ukladow" % shapes.size())
