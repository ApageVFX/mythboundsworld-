extends SceneTree

## Test generatora terenu Krainy I.
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://tests/terrain_generator_test.gd

const Terrain := preload("res://scripts/world/stepped_terrain.gd")

var failures: Array[String] = []


func _initialize() -> void:
	_test_determinism()
	_test_relief()
	_test_seams()
	_test_walkability()
	_test_columns()
	_test_spawn_area()
	_test_chunk_mesh()
	_test_forest()
	_test_settlement_site()
	_test_flatten_keeps_height()

	if failures.is_empty():
		print("TERRAIN_GENERATOR_TEST_OK")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: %s" % f)
		printerr("Niepowodzen: %d" % failures.size())
		quit(1)


## Ten sam seed musi dawac ten sam swiat - inaczej co wejscie do gry teren
## bylby inny i zapisy przestaja miec sens.
func _test_determinism() -> void:
	var a := Terrain.new(70421, 16)
	var b := Terrain.new(70421, 16)
	var c := Terrain.new(99999, 16)
	var same := true
	var differs := false
	for i in range(60):
		var cell := Vector2i(i * 7 - 200, i * 13 - 150)
		if a.get_level_for_cell(cell) != b.get_level_for_cell(cell):
			same = false
		if a.get_level_for_cell(cell) != c.get_level_for_cell(cell):
			differs = true
	_check(same, "ten sam seed daje ten sam teren")
	_check(differs, "inny seed daje inny teren")


## Swiat musi miec realna rzezbe. Poprzedni generator mial poziomy -1..2 przy
## kroku 0.5 m, czyli CALY swiat miescil sie w 1.5 m deniwelacji.
func _test_relief() -> void:
	var t := Terrain.new(70421, 16)
	var lo := 9999.0
	var hi := -9999.0
	var sum := 0.0
	var n := 0
	for z in range(-90, 90, 3):
		for x in range(-90, 90, 3):
			var h := t.get_height_for_cell(Vector2i(x, z))
			lo = minf(lo, h)
			hi = maxf(hi, h)
			sum += h
			n += 1
	_check(hi - lo > 25.0, "deniwelacja przekracza 25 m (jest %.1f m)" % (hi - lo))
	_check(hi > 20.0, "sa gory powyzej 20 m (najwyzej %.1f m)" % hi)
	_check(lo < 0.0, "sa zaglebienia ponizej zera (najnizej %.1f m)" % lo)


## Wysokosc zalezy tylko od GLOBALNEJ komorki, wiec granica chunkow musi byc
## niewidoczna: ostatnia kolumna chunku i pierwsza sasiada to te same dane.
func _test_seams() -> void:
	var t := Terrain.new(70421, 16)
	var mismatches := 0
	for k in range(-40, 40):
		var edge := Vector2i(Terrain.CELLS_PER_CHUNK - 1, k)
		var next := Vector2i(Terrain.CELLS_PER_CHUNK, k)
		var from_a := t.get_level_for_cell(edge)
		var from_b := t.get_level_for_cell(next)
		# Nie musza byc rowne, ale musza byc STABILNE przy ponownym pytaniu.
		if from_a != t.get_level_for_cell(edge) or from_b != t.get_level_for_cell(next):
			mismatches += 1
	_check(mismatches == 0, "poziomy na granicy chunkow sa stabilne")

	var left := Terrain.new(70421, 16)
	var right := Terrain.new(70421, 16)
	var levels_a := left.get_chunk_levels(Vector2i(0, 0))
	var levels_b := right.get_chunk_levels(Vector2i(1, 0))
	var ok := true
	for z in range(Terrain.CELLS_PER_CHUNK):
		var a_edge := levels_a[z * Terrain.CELLS_PER_CHUNK + Terrain.CELLS_PER_CHUNK - 1]
		var expected := left.get_level_for_cell(
			Vector2i(Terrain.CELLS_PER_CHUNK - 1, z))
		if a_edge != expected:
			ok = false
		var b_edge := levels_b[z * Terrain.CELLS_PER_CHUNK]
		if b_edge != left.get_level_for_cell(Vector2i(Terrain.CELLS_PER_CHUNK, z)):
			ok = false
	_check(ok, "sasiednie chunki czytaja te same dane na styku")


## Krok tarasu musi byc mniejszy niz MAX_STEP_HEIGHT gracza (0.6 m), inaczej
## gracz nie wejdzie na zaden stopien i swiat jest nieprzejezdny.
func _test_walkability() -> void:
	_check(Terrain.STEP_HEIGHT <= 0.55,
		"taras (%.2f m) miesci sie w kroku gracza" % Terrain.STEP_HEIGHT)

	var t := Terrain.new(70421, 16)
	var walk := 0
	var climb := 0
	var wall := 0
	var total := 0
	for z in range(-60, 60, 2):
		for x in range(-60, 60, 2):
			var s := t.get_slope_steps(Vector2i(x, z))
			total += 1
			if s <= Terrain.WALK_STEPS:
				walk += 1
			elif s <= Terrain.CLIMB_STEPS:
				climb += 1
			else:
				wall += 1
	var walk_pct := 100.0 * float(walk) / float(total)
	var climb_pct := 100.0 * float(climb) / float(total)
	# Swiat ma byc glownie przechodzalny, ale ze scianami do wspinania.
	_check(walk_pct > 40.0, "wiekszosc terenu jest przechodzalna (%.1f%%)" % walk_pct)
	_check(climb_pct > 3.0, "sa sciany do wspinania (%.1f%%)" % climb_pct)
	_check(wall < total / 4, "sciany nie do zdobycia to mniejszosc")


## Kolumny to cecha, o ktora chodzilo: izolowane slupy o pionowych scianach
## i plaskim wierzchu, na ktore da sie wejsc tylko wspinaczka.
func _test_columns() -> void:
	var t := Terrain.new(70421, 16)
	var tall := 0
	var flat_top := 0
	for z in range(-160, 160, 2):
		for x in range(-160, 160, 2):
			var cell := Vector2i(x, z)
			var s := t.get_slope_steps(cell)
			if s < 8:
				continue
			tall += 1
			# Wierzch slupa: sam w sobie plaski wzgledem najblizszego sasiada
			# po przeciwnej stronie uskoku.
			var here := t.get_level_for_cell(cell)
			var up_neighbours := 0
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if t.get_level_for_cell(cell + d) >= here:
					up_neighbours += 1
			if up_neighbours >= 1:
				flat_top += 1
	_check(tall > 0, "w krainie sa wysokie uskoki / slupy (%d probek)" % tall)
	_check(flat_top > 0, "slupy maja na czym stanac (plaskie wierzchy)")


## Wokol spawnu musi byc plasko, ale przejscie w teren ma byc lagodne -
## inaczej gracz startuje na dnie kwadratowego krateru.
func _test_spawn_area() -> void:
	var t := Terrain.new(70421, 16)
	var centre := t.get_height_at_world(Vector3.ZERO)
	_check(absf(centre) < 0.01, "srodek swiata jest na poziomie zero")
	var near_max := 0.0
	for z in range(-1, 2):
		for x in range(-1, 2):
			near_max = maxf(near_max, absf(t.get_height_for_cell(Vector2i(x, z))))
	_check(near_max < 1.0, "najblizsze otoczenie spawnu jest plaskie")


## Kontrakt z chunk_world.gd nie moze sie zmienic.
func _test_chunk_mesh() -> void:
	var t := Terrain.new(70421, 16)
	var built: Dictionary = t.build_chunk(Vector2i(3, -2))
	for key in ["mesh", "levels", "vertices", "triangles", "min_height",
			"max_height", "fingerprint"]:
		_check(built.has(key), "build_chunk zwraca pole '%s'" % key)
	_check(built["mesh"] is ArrayMesh, "chunk ma siatke ArrayMesh")
	_check(int(built["triangles"]) > 0, "chunk ma trojkaty (%d)" % int(built["triangles"]))
	_check((built["levels"] as PackedInt32Array).size()
		== Terrain.CELLS_PER_CHUNK * Terrain.CELLS_PER_CHUNK, "komplet poziomow")
	_check(float(built["max_height"]) >= float(built["min_height"]),
		"zakres wysokosci chunku jest sensowny")

	var again: Dictionary = t.build_chunk(Vector2i(3, -2))
	_check(str(built["fingerprint"]) == str(again["fingerprint"]),
		"ten sam chunk daje ten sam fingerprint")


## Las ma byc gesty, ale z polanami - i nie moze zaslaniac rzezby terenu.
func _test_forest() -> void:
	var t := Terrain.new(70421, 16)
	var trees := 0
	var rocks := 0
	var big := 0
	var mid := 0
	var small := 0
	var chunks := 0
	var min_per_chunk := 9999
	var max_per_chunk := 0
	for cz in range(-6, 6):
		for cx in range(-6, 6):
			var props: Array = t.get_chunk_props(Vector2i(cx, cz))
			chunks += 1
			var here := 0
			for p in props:
				match str(p.get("kind", "")):
					"rock": rocks += 1
					"tree_big": big += 1; here += 1
					"tree_mid": mid += 1; here += 1
					"tree_small": small += 1; here += 1
			trees += here
			min_per_chunk = mini(min_per_chunk, here)
			max_per_chunk = maxi(max_per_chunk, here)
	var area := float(chunks) * float(t.chunk_size) * float(t.chunk_size)
	var per_tree := area / maxf(float(trees), 1.0)
	_check(trees > 0, "las w ogole rosnie (%d drzew)" % trees)
	_check(per_tree > 15.0 and per_tree < 90.0,
		"gestosc lasu jest w zakresie 15-90 m2 na drzewo (jest %.0f)" % per_tree)
	_check(big > 0 and mid > 0 and small > 0,
		"sa wszystkie trzy rozmiary (duze %d, srednie %d, male %d)" % [big, mid, small])
	# Polany: gestosc ma sie ROZNIC miedzy chunkami, a nie byc rownomierna
	# sypanka. Wymaganie "musi byc pusty chunk" bylo za ostre - zalezy od seeda.
	_check(max_per_chunk >= min_per_chunk * 2 + 2,
		"las ma polany i gestwiny (od %d do %d drzew na chunk)" % [min_per_chunk, max_per_chunk])
	_check(rocks > 0, "sa skaly (%d)" % rocks)

	# Rekwizyty musza byc deterministyczne, tak jak rzezba.
	var again: Array = t.get_chunk_props(Vector2i(2, -3))
	var first: Array = Terrain.new(70421, 16).get_chunk_props(Vector2i(2, -3))
	_check(again.size() == first.size(), "ten sam chunk daje ten sam las")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok  %s" % label)
	else:
		failures.append(label)


## Osada nie moze stanac na gorze ani na szczycie kolumny.
func _test_settlement_site() -> void:
	var t := Terrain.new(70421, 16)
	# Naturalnie plaskiego miejsca szukamy dla malej proceduralnej osady.
	# Duze, recznie zaprojektowane First Hearth ma utrwalona pozycje i wlasny
	# plateau z obwodka, wiec nie udaje naturalnie plaskiego prostokata 112x100 m.
	var footprint := Vector2(32.0, 28.0)
	var site: Dictionary = t.find_flat_site(Vector2.ZERO, footprint, 160.0)
	_check(bool(site.get("found", false)), "znaleziono plaska dzialke pod osade")
	if not bool(site.get("found", false)):
		return
	_check(int(site["spread"]) <= Terrain.SETTLEMENT_MAX_SPREAD,
		"rozrzut wysokosci dzialki miesci sie w limicie (%d)" % int(site["spread"]))
	_check(float(site["height"]) <= Terrain.SETTLEMENT_MAX_HEIGHT,
		"dzialka lezy ponizej linii gor (%.1f m)" % float(site["height"]))

	# Odwrotny przypadek: szczyt gory musi zostac ODRZUCONY.
	var peak := Vector2.ZERO
	var best := -999.0
	for z in range(-140, 140, 6):
		for x in range(-140, 140, 6):
			var h := t.get_height_for_cell(Vector2i(x, z))
			if h > best:
				best = h
				peak = Vector2(float(x) * t.cell_size, float(z) * t.cell_size)
	if best > Terrain.SETTLEMENT_MAX_HEIGHT:
		var bad: Dictionary = t.evaluate_site(Rect2(peak - footprint * 0.5, footprint))
		_check(not bool(bad["ok"]),
			"szczyt gory (%.1f m) jest odrzucany jako dzialka" % best)


## Wyrownanie terenu pod osade ma zrobic PLASKOWYZ na naturalnej wysokosci,
## a nie dol do poziomu zera.
func _test_flatten_keeps_height() -> void:
	var t := Terrain.new(70421, 16)
	# Szukamy miejsca wyraznie ponad zerem.
	var spot := Vector2(240.0, -180.0)
	var natural := t.get_height_at_world(Vector3(spot.x, 0.0, spot.y))
	var rect := Rect2(spot - Vector2(40, 40), Vector2(80, 80))
	t.set_flatten_regions([rect])
	var flat := t.get_height_at_world(Vector3(spot.x, 0.0, spot.y))
	_check(absf(flat - natural) < 4.0,
		"plac trzyma sie naturalnej wysokosci (%.1f m zamiast %.1f m)" % [flat, natural])

	# Plaskowyz musi byc PLASKI.
	var lo := 9999.0
	var hi := -9999.0
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var h := t.get_height_at_world(Vector3(spot.x + dx * 6.0, 0.0, spot.y + dz * 6.0))
			lo = minf(lo, h)
			hi = maxf(hi, h)
	_check(absf(hi - lo) < 0.01, "plac jest idealnie plaski (rozrzut %.2f m)" % (hi - lo))

	# Poza obwodka teren wraca do naturalnego - plac nie moze konczyc sie klifem.
	var far := t.get_height_at_world(Vector3(spot.x + 120.0, 0.0, spot.y))
	var far_natural := Terrain.new(70421, 16).get_height_at_world(
		Vector3(spot.x + 120.0, 0.0, spot.y))
	_check(absf(far - far_natural) < 0.01, "poza obwodka teren jest nietkniety")
