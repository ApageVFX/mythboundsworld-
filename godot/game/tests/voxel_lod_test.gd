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


func _initialize() -> void:
	var asset := _tree_asset()
	if asset.is_empty():
		print("VOXEL_LOD_TEST_FAILED brak modelu drzewa w bazie")
		quit(1)
		return

	_check_reduction(asset)
	_check_world_size(asset)
	_check_rings()
	_check_determinism(asset)
	_check_edge_cases()

	if failures.is_empty():
		print("VOXEL_LOD_TEST_OK")
		quit(0)
	else:
		for line in failures:
			print("FAIL: ", line)
		print("VOXEL_LOD_TEST_FAILED (%d bledow)" % failures.size())
		quit(1)


func _fail(message: String) -> void:
	if failures.size() < 20:
		failures.append(message)


func _tree_asset() -> Dictionary:
	var database := root.get_node_or_null("KostkaDB")
	if database == null:
		return {}
	return database.get_model_asset("cubeforge://models/drzewo_bazowe")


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
		# Zaokraglanie bloku moze dolozyc najwyzej jeden gruby voxel na os.
		var tolerance := scale * 1.05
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
