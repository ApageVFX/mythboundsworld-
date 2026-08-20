extends SceneTree

## SPIKE terenu objetosciowego - czy w ogole stac nas na Cube World.
##
## Po co: obecny teren to POLE WYSOKOSCI (jedna wysokosc na komorke 2 m), wiec
## nie da sie w nim zrobic jaskini ani lochu z sufitem - kolumne mozna zdjac
## tylko w calosci. Cube World ma teren OBJETOSCIOWY i stad ma prawdziwe
## podziemia. Przejscie na voxele usuwa cala te klase obejsc.
##
## Czego ten skrypt NIE robi: nie dotyka gry. Liczy jeden chunk w kilku
## wariantach i podaje trzy liczby, ktore decyduja o wykonalnosci:
##
##   ms/chunk    - ile GDScript mieli jeden chunk. Streaming buduje 2 chunki na
##                 klatke przy budzecie 16.7 ms, wiec powyzej ~6 ms na chunk
##                 zaczynamy zjadac klatke gracza.
##   trojkatow   - po greedy meshingu. Sonda zmierzyla 600 tys. prymitywow przy
##                 60 FPS z zapasem, wiec 221 chunkow musi zmiescic sie w tym
##                 rzedzie wielkosci.
##   voxeli      - ile komorek trzeba bylo odwiedzic. To jest prawdziwy koszt
##                 GDScriptu i rosnie SZESCIENNIE przy zageszczaniu.
##
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://scripts/debug/voxel_terrain_spike.gd

## Bok chunka w metrach - taki sam jak dzis, zeby liczby dalo sie porownac.
const CHUNK_METRES := 16.0
## Pionowy pas, ktory trzeba trzymac w pamieci: teren siega ~30 m, a jaskinie
## i lochy schodza kilkanascie metrow ponizej.
const BAND_METRES := 64.0
## Ile chunkow widzi gracz przy dzisiejszym promieniu 10.
const CHUNKS_IN_VIEW := 221
## Budzet klatki przy 60 FPS.
const FRAME_BUDGET_MS := 16.7

## Warianty do porownania: rozmiar voxela w metrach.
const VOXEL_SIZES := [2.0, 1.0, 0.5]

const WORLD_SEED := 70421


func _initialize() -> void:
	print("SPIKE terenu objetosciowego")
	print("Chunk %.0f x %.0f m, pas pionowy %.0f m, %d chunkow w polu widzenia" % [
		CHUNK_METRES, CHUNK_METRES, BAND_METRES, CHUNKS_IN_VIEW])
	print("")
	print("%-8s %10s %12s %12s %12s %12s" % [
		"voxel", "voxeli", "ms/chunk", "trojkatow", "swiat ms", "swiat tris"])

	var results: Array[Dictionary] = []
	for size_variant in VOXEL_SIZES:
		var voxel_size: float = size_variant
		results.append(_measure(voxel_size))

	print("")
	_verdict(results)
	quit(0)


func _measure(voxel_size: float) -> Dictionary:
	var nx := int(round(CHUNK_METRES / voxel_size))
	var ny := int(round(BAND_METRES / voxel_size))
	var nz := int(round(CHUNK_METRES / voxel_size))

	# Mierzymy trzy chunki i bierzemy mediane - pierwszy bywa obciazony
	# rozgrzewaniem cache, a nas interesuje koszt typowy.
	var times: Array[float] = []
	var triangles := 0
	var solid_count := 0
	for run in range(3):
		var started := Time.get_ticks_usec()
		var grid := _fill_chunk(Vector2i(run, 0), nx, ny, nz, voxel_size)
		var mesh_data := _greedy_mesh(grid, nx, ny, nz)
		var elapsed := float(Time.get_ticks_usec() - started) / 1000.0
		times.append(elapsed)
		triangles = int(mesh_data["triangles"])
		solid_count = int(mesh_data["solid"])
	times.sort()
	var median := times[times.size() / 2]

	var voxels := nx * ny * nz
	print("%6.2f m %10d %10.1fms %12d %10.0fms %12d" % [
		voxel_size, voxels, median, triangles,
		median * float(CHUNKS_IN_VIEW), triangles * CHUNKS_IN_VIEW])
	return {
		"voxel_size": voxel_size,
		"voxels": voxels,
		"ms": median,
		"triangles": triangles,
		"solid": solid_count,
	}


## Wypelnia chunk gestoscia. Powierzchnia pochodzi z tego samego rodzaju szumu
## co dzisiejszy teren, wiec ksztalt swiata sie nie zmienia - dochodzi tylko
## trzeci wymiar i jaskinie, ktorych pole wysokosci nie potrafilo wyrazic.
func _fill_chunk(chunk_coord: Vector2i, nx: int, ny: int, nz: int,
		voxel_size: float) -> PackedByteArray:
	var grid := PackedByteArray()
	grid.resize(nx * ny * nz)
	var origin_x := float(chunk_coord.x) * CHUNK_METRES
	var origin_z := float(chunk_coord.y) * CHUNK_METRES
	# Pas zaczyna sie ponizej zera, zeby zmiescic jaskinie i komory lochow.
	var band_bottom := -BAND_METRES * 0.35

	for iz in range(nz):
		var wz := origin_z + (float(iz) + 0.5) * voxel_size
		for ix in range(nx):
			var wx := origin_x + (float(ix) + 0.5) * voxel_size
			# Wysokosc powierzchni liczona RAZ na kolumne, nie na voxel.
			# Bez tego koszt rosnie o rzad wielkosci na darmo.
			var surface := _surface_height(wx, wz)
			for iy in range(ny):
				var wy := band_bottom + (float(iy) + 0.5) * voxel_size
				if wy > surface:
					continue
				# Jaskinie: trojwymiarowy szum, ktorego pole wysokosci nie umie
				# wyrazic. To jest CALY powod tej przebudowy.
				if _cave_density(wx, wy, wz) > 0.62:
					continue
				grid[(iy * nz + iz) * nx + ix] = 1
	return grid


## Greedy meshing: scala sasiadujace scianki o tym samym kierunku w jeden quad.
## Bez tego kazdy voxel dawalby szesc kwadratow i licznik trojkatow bylby
## bezuzyteczny jako prognoza.
func _greedy_mesh(grid: PackedByteArray, nx: int, ny: int, nz: int) -> Dictionary:
	var quads := 0
	var solid := 0
	for index in range(grid.size()):
		if grid[index] != 0:
			solid += 1

	# Trzy osie, dwa kierunki kazda.
	for axis in range(3):
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var dims := [nx, ny, nz]
		var d_axis: int = dims[axis]
		var d_u: int = dims[u]
		var d_v: int = dims[v]

		for slice in range(d_axis + 1):
			# Maska plastra: 1 gdy scianka patrzy w plus, -1 gdy w minus.
			var mask := PackedByteArray()
			mask.resize(d_u * d_v)
			for iv in range(d_v):
				for iu in range(d_u):
					var here := _solid_at(grid, nx, ny, nz, axis, slice - 1, u, iu, v, iv)
					var there := _solid_at(grid, nx, ny, nz, axis, slice, u, iu, v, iv)
					if here != there:
						mask[iv * d_u + iu] = 1
			quads += _merge_mask(mask, d_u, d_v)

	return {"triangles": quads * 2, "solid": solid}


## Scala prostokaty w masce metoda zachlanna: rosnie w szerz, potem w gore.
func _merge_mask(mask: PackedByteArray, d_u: int, d_v: int) -> int:
	var quads := 0
	for iv in range(d_v):
		var iu := 0
		while iu < d_u:
			if mask[iv * d_u + iu] == 0:
				iu += 1
				continue
			var width := 1
			while iu + width < d_u and mask[iv * d_u + iu + width] != 0:
				width += 1
			var height := 1
			var growing := true
			while iv + height < d_v and growing:
				for k in range(width):
					if mask[(iv + height) * d_u + iu + k] == 0:
						growing = false
						break
				if growing:
					height += 1
			for h in range(height):
				for k in range(width):
					mask[(iv + h) * d_u + iu + k] = 0
			quads += 1
			iu += width
	return quads


func _solid_at(grid: PackedByteArray, nx: int, ny: int, nz: int,
		axis: int, a: int, u: int, iu: int, v: int, iv: int) -> bool:
	if a < 0:
		return false
	var coord := [0, 0, 0]
	coord[axis] = a
	coord[u] = iu
	coord[v] = iv
	var x: int = coord[0]
	var y: int = coord[1]
	var z: int = coord[2]
	if x < 0 or y < 0 or z < 0 or x >= nx or y >= ny or z >= nz:
		return false
	return grid[(y * nz + z) * nx + x] != 0


# ------------------------------------------------------------------ szum
func _surface_height(wx: float, wz: float) -> float:
	var base := _fbm2(wx, wz, WORLD_SEED, 0.008, 3) * 26.0
	var detail := _fbm2(wx, wz, WORLD_SEED + 91, 0.035, 2) * 4.0
	return base + detail


func _cave_density(wx: float, wy: float, wz: float) -> float:
	# Dwie oktawy wystarcza na ocene kosztu; ksztalt jaskin dobierzemy pozniej.
	var a := _value3(wx * 0.035, wy * 0.05, wz * 0.035, WORLD_SEED + 313)
	var b := _value3(wx * 0.07, wy * 0.1, wz * 0.07, WORLD_SEED + 577)
	return a * 0.65 + b * 0.35


static func _hash3(ix: int, iy: int, iz: int, seed_value: int) -> float:
	var h := ix * 374761393 + iy * 668265263 + iz * 2147483647 + seed_value * 144665
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFFFF) / 65535.0


static func _fade(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


static func _value3(x: float, y: float, z: float, seed_value: int) -> float:
	var ix := int(floor(x))
	var iy := int(floor(y))
	var iz := int(floor(z))
	var fx := _fade(x - float(ix))
	var fy := _fade(y - float(iy))
	var fz := _fade(z - float(iz))
	var c000 := _hash3(ix, iy, iz, seed_value)
	var c100 := _hash3(ix + 1, iy, iz, seed_value)
	var c010 := _hash3(ix, iy + 1, iz, seed_value)
	var c110 := _hash3(ix + 1, iy + 1, iz, seed_value)
	var c001 := _hash3(ix, iy, iz + 1, seed_value)
	var c101 := _hash3(ix + 1, iy, iz + 1, seed_value)
	var c011 := _hash3(ix, iy + 1, iz + 1, seed_value)
	var c111 := _hash3(ix + 1, iy + 1, iz + 1, seed_value)
	var x00 := lerpf(c000, c100, fx)
	var x10 := lerpf(c010, c110, fx)
	var x01 := lerpf(c001, c101, fx)
	var x11 := lerpf(c011, c111, fx)
	return lerpf(lerpf(x00, x10, fy), lerpf(x01, x11, fy), fz)


static func _fbm2(x: float, y: float, seed_value: int, freq: float, octaves: int) -> float:
	var total := 0.0
	var amplitude := 1.0
	var norm := 0.0
	var f := freq
	for i in range(octaves):
		total += _value3(x * f, 0.0, y * f, seed_value + i * 17) * amplitude
		norm += amplitude
		amplitude *= 0.5
		f *= 2.0
	return total / maxf(0.001, norm)


func _verdict(results: Array[Dictionary]) -> void:
	print("Jak to czytac:")
	print("  Streaming buduje 2 chunki na klatke. Zeby nie zjadac klatki gracza,")
	print("  jeden chunk musi miescic sie ponizej ~%.1f ms." % (FRAME_BUDGET_MS / 2.0 * 0.7))
	print("  Sonda zmierzyla 600 tys. prymitywow przy 60 FPS z zapasem.")
	print("")
	var viable := false
	for entry in results:
		var ms := float(entry["ms"])
		var world_tris := int(entry["triangles"]) * CHUNKS_IN_VIEW
		var fits_time := ms <= FRAME_BUDGET_MS / 2.0 * 0.7
		var fits_geometry := world_tris <= 900000
		if fits_time and fits_geometry:
			viable = true
			print("  voxel %.2f m: MIESCI SIE (%.1f ms/chunk, %d trojkatow w swiecie)" % [
				float(entry["voxel_size"]), ms, world_tris])
		elif not fits_time:
			print("  voxel %.2f m: ZA WOLNO - %.1f ms na chunk to %.0f ms na klatke" % [
				float(entry["voxel_size"]), ms, ms * 2.0])
		else:
			print("  voxel %.2f m: ZA CIEZKO - %d trojkatow w polu widzenia" % [
				float(entry["voxel_size"]), world_tris])
	print("")
	if viable:
		print("SPIKE_OK co najmniej jeden wariant jest wykonalny w GDScripcie")
	else:
		print("SPIKE_BLOCKED zaden wariant nie miesci sie w budzecie.")
		print("Wnioski: albo generowanie schodzi z watku glownego, albo teren")
		print("objetosciowy tylko wokol lochow i jaskin, a reszta zostaje polem")
		print("wysokosci. To jest decyzja do podjecia PO zobaczeniu tych liczb.")
