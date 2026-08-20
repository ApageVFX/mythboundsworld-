extends SceneTree

## LOD modeli voxelowych: czy realnie tnie geometrie, nie zmieniajac rozmiaru
## ani sylwetki obiektu.
##
## Kontekst: sonda wydajnosci (scripts/fps_probe.ps1) pokazala 390-510 tysiecy
## prymitywow w otwartym swiecie przy 174 tysiacach w lochu. Drzewa to okolo
## 95% tej roznicy - jedno Drzewo bazowe ma 17 195 voxeli.
##
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://tests/voxel_lod_test.gd

const VoxelLod := preload("res://scripts/world/voxel_lod.gd")

var failures: Array[String] = []
var levels_checked := 0


func _initialize() -> void:
	# Model syntetyczny, nie z bazy. KostkaDB to autoload, a jego _ready()
	# odpala sie PO _initialize() skryptu testowego - w logu widac to jako
	# "wczytano 26 typow danych" wypisane juz po wyniku testu. Pierwsza wersja
	# testu na tym padala. Matematyka LOD nie potrzebuje prawdziwego drzewa,
	# potrzebuje bryly o znanym ksztalcie.
	var asset := _synthetic_tree()
	_check_reduction(asset)
	_check_world_size(asset)
	_check_rings()
	_check_determinism(asset)
	_check_edge_cases()

	# STRAZNIK CISZY - patrz dungeon_props_test.
	if levels_checked <= 0:
		_fail("straznik: zaden poziom LOD nie zostal policzony - modul nie zadzialal")
	if failures.is_empty():
		print("VOXEL_LOD_TEST_OK (%d poziomow)" % levels_checked)
		quit(0)
	else:
		for line in failures:
			print("FAIL: ", line)
		print("VOXEL_LOD_TEST_FAILED (%d bledow)" % failures.size())
		quit(1)


func _fail(message: String) -> void:
	if failures.size() < 20:
		failures.append(message)


## Drzewo zastepcze o proporcjach zblizonych do Drzewa bazowego: pien i korona,
## kilka tysiecy voxeli, cztery kolory. Deterministyczne, wiec test daje ten sam
## wynik przy kazdym uruchomieniu i na kazdej maszynie.
func _synthetic_tree() -> Dictionary:
	var voxels: Array = []
	# Pien 4x4 w podstawie, 18 voxeli wysokosci.
	for y in range(0, 18):
		for x in range(-2, 2):
			for z in range(-2, 2):
				voxels.append({"position": [x, y, z], "color": "#765033" if y % 5 else "#9b6942"})
	# Korona jako splaszczona kula o promieniu 9.
	for y in range(14, 32):
		for x in range(-9, 10):
			for z in range(-9, 10):
				var dy := float(y - 23) * 1.35
				if float(x * x + z * z) + dy * dy <= 81.0:
					voxels.append({"position": [x, y, z],
						"color": "#347f48" if (x + y + z) % 3 else "#50a85b"})
	return {"id": "drzewo_testowe", "voxel_scale": 0.08, "grid_size": 24,
		"max_y": 32, "voxels": voxels}


## Kazdy kolejny poziom musi realnie ciac geometrie, inaczej LOD jest atrapa.
func _check_reduction(asset: Dictionary) -> void:
	var previous := VoxelLod.exposed_faces(asset)
	var base := previous
	print("LOD0: %d voxeli, %d scianek" % [(asset["voxels"] as Array).size(), base])
	for level in range(1, VoxelLod.FACTORS.size()):
		var reduced := VoxelLod.reduce(asset, level)
		var faces := VoxelLod.exposed_faces(reduced)
		var voxels := (reduced["voxels"] as Array).size()
		print("LOD%d: %d voxeli, %d scianek, %.1fx lzejszy" % [
			level, voxels, faces, float(base) / maxf(1.0, float(faces))])
		if faces >= previous:
			_fail("LOD%d nie zmniejszyl geometrii: %d scianek wobec %d" % [level, faces, previous])
		previous = faces
		levels_checked += 1
	# Najgrubszy poziom ma byc co najmniej piec razy lzejszy, inaczej nie warto.
	var coarsest := VoxelLod.reduce(asset, VoxelLod.FACTORS.size() - 1)
	var ratio := float(base) / maxf(1.0, float(VoxelLod.exposed_faces(coarsest)))
	if ratio < 5.0:
		_fail("najgrubszy LOD tylko %.1fx lzejszy - za malo, zeby ratowac klatki" % ratio)


## Obiekt musi zajmowac TE SAMA przestrzen w metrach. Bez przeskalowania
## voxel_scale drzewo w LOD1 byloby czterokrotnie mniejsze od swojego pnia.
func _check_world_size(asset: Dictionary) -> void:
	var base_scale := float(asset.get("voxel_scale", 0.1))
	var base_span := _span_in_metres(asset, base_scale)
	for level in range(1, VoxelLod.FACTORS.size()):
		var reduced := VoxelLod.reduce(asset, level)
		var scale := float(reduced.get("voxel_scale", 0.1))
		var factor: int = VoxelLod.FACTORS[level]
		if not is_equal_approx(scale, base_scale * float(factor)):
			_fail("LOD%d ma voxel_scale %.4f zamiast %.4f" % [level, scale, base_scale * factor])
		var span := _span_in_metres(reduced, scale)
		# Prawdziwa granica to DWA grube voxele na os, nie jeden: kubelkowanie
		# przez floor(x / f) moze dolozyc po pol voxela na kazdym koncu, gdy
		# skrajne voxele wypadaja tuz za granica bloku. Pierwsza wersja miala
		# 1.05 i padala na LOD3. Asercja i tak lapie blad, dla ktorego powstala
		# - zapomniane przeskalowanie voxel_scale daje pomylke czterokrotna,
		# nie o dwa grube voxele.
		var tolerance := scale * 2.05
		if absf(span.y - base_span.y) > tolerance:
			_fail("LOD%d zmienil wysokosc: %.2f m wobec %.2f m" % [level, span.y, base_span.y])
		if absf(span.x - base_span.x) > tolerance:
			_fail("LOD%d zmienil szerokosc: %.2f m wobec %.2f m" % [level, span.x, base_span.x])


## Chunk gracza pelny, dalsze pierscienie coraz grubsze i nigdy odwrotnie.
func _check_rings() -> void:
	if VoxelLod.level_for_ring(0) != 0:
		_fail("chunk gracza musi dostac pelny model")
	var previous := -1
	for ring in range(0, 8):
		var level := VoxelLod.level_for_ring(ring)
		if level < previous:
			_fail("pierscien %d dostal drobniejszy LOD niz blizszy" % ring)
		if level < 0 or level >= VoxelLod.FACTORS.size():
			_fail("pierscien %d dal poziom %d poza zakresem" % [ring, level])
		previous = level


## Ten sam model musi dac ten sam LOD - inaczej siatki roznilyby sie miedzy
## uruchomieniami i chunki migalyby przy przeladowaniu.
func _check_determinism(asset: Dictionary) -> void:
	for level in range(1, VoxelLod.FACTORS.size()):
		var first := VoxelLod.reduce(asset, level)
		var second := VoxelLod.reduce(asset, level)
		var a: Array = first["voxels"]
		var b: Array = second["voxels"]
		if a.size() != b.size():
			_fail("LOD%d niedeterministyczny: %d vs %d voxeli" % [level, a.size(), b.size()])
			continue
		for i in range(a.size()):
			if (a[i] as Dictionary)["color"] != (b[i] as Dictionary)["color"]:
				_fail("LOD%d: voxel %d dostal inny kolor miedzy przebiegami" % [level, i])
				break


## Modul nie moze wywracac sie na pustym albo dziwnym wejsciu - jest wolany
## przy starcie swiata dla kazdego wariantu drzewa.
func _check_edge_cases() -> void:
	if not VoxelLod.reduce({}, 2).is_empty():
		_fail("pusty asset powinien wrocic pusty")
	var empty := {"voxels": [], "voxel_scale": 0.1}
	if (VoxelLod.reduce(empty, 2)["voxels"] as Array).size() != 0:
		_fail("asset bez voxeli powinien przejsc bez zmian")
	var one := {"voxels": [{"position": [0, 0, 0], "color": "#ffffff"}], "voxel_scale": 0.1}
	var reduced := VoxelLod.reduce(one, 3)
	if (reduced["voxels"] as Array).size() != 1:
		_fail("pojedynczy voxel powinien zostac pojedynczym voxelem")
	# Poziom poza zakresem ma sie przyciac, nie wywalic.
	if VoxelLod.reduce(one, 99).is_empty():
		_fail("poziom poza zakresem powinien zostac przyciety")


func _span_in_metres(asset: Dictionary, scale: float) -> Vector3:
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	var source: Array = asset.get("voxels", [])
	for entry_variant in source:
		var position: Array = (entry_variant as Dictionary)["position"]
		var point := Vector3(float(position[0]), float(position[1]), float(position[2]))
		# Skladowe wprost zamiast Vector3.min/max - te metody doszly dopiero
		# w Godot 4.3 i nie chcemy zaleznosci od wersji w tescie budzetowym.
		low = Vector3(minf(low.x, point.x), minf(low.y, point.y), minf(low.z, point.z))
		high = Vector3(maxf(high.x, point.x), maxf(high.y, point.y), maxf(high.z, point.z))
	if source.is_empty():
		return Vector3.ZERO
	return (high - low + Vector3.ONE) * scale
