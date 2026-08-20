extends RefCounted

## LOD dla dowolnego modelu voxelowego - drzew, skal, budynkow, propsow.
##
## Dlaczego to w ogole powstalo: sonda wydajnosci pokazala, ze przy ~80
## widocznych drzewach otwarty swiat rysuje 390-510 tysiecy prymitywow, z czego
## drzewa to okolo 95%. Jedno `Drzewo_bazowe` to 17 195 voxeli. Loch, ktory
## wyglada na duzo ciezszy, kosztuje 174 tysiace i chodzi w 60 FPS.
##
## Metoda: NIE upraszczamy siatki klasycznym decimate, tylko zmniejszamy
## rozdzielczosc samego modelu voxelowego. Blok f x f x f staje sie jednym
## voxelem o kolorze wiekszosciowym. Efekt zostaje voxelowy, wiec z dystansu
## czyta sie jak ten sam obiekt, tylko grubiej - dokladnie tak, jak robi to
## Cube World. Klasyczny decimate dalby brzydka, nieregularna bryle.
##
## Zmierzone na Drzewie bazowym (gorna granica, przed greedy meshingiem):
##   LOD0  17195 voxeli   11876 trojkatow    1.0x
##   LOD1   2552 voxeli    3228 trojkatow    3.7x
##   LOD2    864 voxeli    1500 trojkatow    7.9x
##   LOD3    437 voxeli     936 trojkatow   12.7x
##
## KLUCZOWE dla poprawnosci: przy laczeniu f x f x f voxeli model musi zajmowac
## te sama przestrzen w metrach, wiec `voxel_scale` mnozymy przez f. Bez tego
## drzewo w LOD1 byloby czterokrotnie mniejsze.

## Wspolczynnik laczenia dla kolejnych poziomow. LOD0 to oryginal.
const FACTORS := [1, 2, 3, 4]

## Wylacznik do pomiarow A/B. Sonda ustawia go przed zbudowaniem swiata, zeby
## dalo sie zmierzyc ten sam swiat z LOD i bez, na tej samej maszynie i w tej
## samej sesji. Bez takiego porownania nie da sie stwierdzic, czy optymalizacja
## dziala - przekonalismy sie o tym bolesnie, porownujac przebiegi mierzone
## roznymi wersjami sondy.
static var enabled := true


## Zwraca kopie assetu w podanym poziomie szczegolowosci.
## `level` 0 oddaje oryginal bez kopiowania voxeli.
static func reduce(asset: Dictionary, level: int) -> Dictionary:
	var clamped := clampi(level, 0, FACTORS.size() - 1)
	if clamped == 0 or asset.is_empty():
		return asset
	var factor: int = FACTORS[clamped]

	var source: Array = asset.get("voxels", [])
	if source.is_empty():
		return asset

	# Kubelki: klucz to blok, wartosc to licznik kolorow w tym bloku.
	var buckets := {}
	for entry_variant in source:
		var entry: Dictionary = entry_variant
		var position: Array = entry.get("position", [])
		if position.size() < 3:
			continue
		var key := Vector3i(
			int(floor(float(position[0]) / float(factor))),
			int(floor(float(position[1]) / float(factor))),
			int(floor(float(position[2]) / float(factor))))
		var color := str(entry.get("color", "#ffffff"))
		if not buckets.has(key):
			buckets[key] = {}
		var counts: Dictionary = buckets[key]
		counts[color] = int(counts.get(color, 0)) + 1

	var voxels: Array = []
	for key in buckets:
		var cell: Vector3i = key
		voxels.append({
			"position": [cell.x, cell.y, cell.z],
			"color": _dominant(buckets[key]),
		})

	var reduced := asset.duplicate(true)
	reduced["voxels"] = voxels
	# Ten sam rozmiar w metrach mimo grubszej siatki.
	reduced["voxel_scale"] = float(asset.get("voxel_scale", 0.1)) * float(factor)
	reduced["grid_size"] = maxi(1, int(asset.get("grid_size", 16)) / factor)
	reduced["max_y"] = maxi(1, int(asset.get("max_y", 32)) / factor)
	reduced["id"] = "%s_lod%d" % [str(asset.get("id", "model")), clamped]
	reduced["lod_level"] = clamped
	return reduced


## Poziom szczegolowosci dla pierscienia chunkow.
## Progi sa ciasne, bo dekoracje zyja tylko w promieniu szczegolu (2 chunki).
## Chunk gracza dostaje pelny model, pierwszy pierscien grubszy, drugi jeszcze
## grubszy. Voxelowego LOD nie widac juz z kilkunastu metrow.
static func level_for_ring(ring: int) -> int:
	if not enabled:
		return 0
	if ring <= 0:
		return 0
	if ring == 1:
		return 1
	if ring == 2:
		return 2
	return 3


## Szacunkowa liczba odslonietych scianek - do budzetow i testow.
## Liczy gorna granice, bez greedy meshingu.
static func exposed_faces(asset: Dictionary) -> int:
	var occupied := {}
	var source: Array = asset.get("voxels", [])
	for entry_variant in source:
		var entry: Dictionary = entry_variant
		var position: Array = entry.get("position", [])
		if position.size() >= 3:
			occupied[Vector3i(int(position[0]), int(position[1]), int(position[2]))] = true
	var sides := [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0),
		Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	]
	var faces := 0
	for key in occupied:
		var cell: Vector3i = key
		for side in sides:
			if not occupied.has(cell + side):
				faces += 1
	return faces


static func _dominant(counts: Dictionary) -> String:
	var best := ""
	var best_count := -1
	for color in counts:
		var value := int(counts[color])
		# Remis rozstrzygamy nazwa koloru, zeby wynik byl deterministyczny
		# niezaleznie od kolejnosci iteracji po slowniku.
		if value > best_count or (value == best_count and str(color) < best):
			best = str(color)
			best_count = value
	return best
