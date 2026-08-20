class_name CubeForgeSteppedTerrain
extends RefCounted

## Generator terenu Krainy I (Las) - proceduralny, deterministyczny, schodkowy.
##
## Cala rzezba wynika z JEDNEGO ziarna. Ta sama komorka zawsze da ten sam
## poziom, wiec sasiednie chunki skladaja sie bez szwow i nic nie trzeba
## zapisywac.
##
## Warstwy wysokosci (kazda to osobny szum):
##   kontynent  - bardzo niska czestotliwosc, wielkie wyniesienia
##   pagorki    - srednia; to one robia "lesny teren"
##   drugie pietro pagorkow - zeby teren nie mial jednej skali
##   detal      - drobne nierownosci
##   gory       - ridged noise przepuszczony przez maske; masywy, nie pasmo
##   kolumny    - szum komorkowy (Worley); izolowane slupy o pionowych scianach
##
## Wysokosc jest na koncu KWANTYZOWANA do stopni po 0.5 m. Stad voxelowy
## wyglad i naturalne scianki wspinaczkowe: 1 stopien to krok, 2-10 (do 5 m)
## wspinaczka, wyzej sciana do obejscia.
##
## Szum jest wlasny (hash + interpolacja), a nie FastNoiseLite, bo dokladnie
## ten sam algorytm siedzi w tools/terrain/terrain_gen.py. Dzieki temu podglad
## renderowany poza Godotem pokazuje TEN SAM teren co gra.

const CELLS_PER_CHUNK := 8
## Krok tarasu MUSI byc mniejszy niz MAX_STEP_HEIGHT gracza (0.6 m w
## player.gd), inaczej gracz nie wejdzie na zaden stopien bez wspinaczki
## i swiat robi sie nieprzejezdny.
const STEP_HEIGHT := 0.5
const MIN_LEVEL := -80
const MAX_LEVEL := 180
const START_CLEAR_RADIUS := 14.0
const START_BLEND_RADIUS := 26.0

## Ile stopni gracz pokonuje krokiem (0.5 m), a ile juz wspinaczka.
const WALK_STEPS := 1
const CLIMB_STEPS := 10

var world_seed: int
var chunk_size: int
var cell_size: float
var _flatten_regions: Array = []
var _carve_regions: Array = []
var _level_cache: Dictionary = {}
var _carve_cache: Dictionary = {}

## Wartownik w cache wyciec: komorka istnieje i ma normalna powierzchnie.
const NOT_CARVED := -2147483648

## Szerokosc obwodki, na ktorej plaski plac przechodzi w naturalny teren.
const FLATTEN_APRON := 6.0


func _init(seed_value: int, chunk_size_value: int) -> void:
	world_seed = seed_value
	chunk_size = chunk_size_value
	cell_size = float(chunk_size) / float(CELLS_PER_CHUNK)


## Rejony wyrownane pod budowle.
##
## Przyjmuje `Rect2` albo `{"rect": Rect2, "level": int, "apron": float}`.
##
## WAZNE: przy samym Rect2 teren wyrownuje sie do MEDIANY wlasnych wysokosci
## w tym prostokacie, a nie do zera. Wersja zerujaca dzialala tylko dopoki
## caly swiat miescil sie w 1.5 m; przy deniwelacji 40 m wioska na wysokosci
## 15 m wpadala w kwadratowy dol z pionowymi scianami.
##
## Wokol placu jest obwodka (`apron`), na ktorej wysokosc przechodzi plynnie
## w teren naturalny - inaczej plac konczy sie klifem.
func set_flatten_regions(regions: Array) -> void:
	_flatten_regions.clear()
	for entry in regions:
		var rect: Rect2
		var level_override := 2147483647
		var apron := FLATTEN_APRON
		if entry is Rect2:
			rect = entry
		elif entry is Dictionary:
			rect = entry.get("rect", Rect2())
			if entry.has("level"):
				level_override = int(entry["level"])
			apron = float(entry.get("apron", FLATTEN_APRON))
		else:
			continue
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		_flatten_regions.append({
			"rect": rect,
			"level": level_override,
			"apron": maxf(apron, 0.0),
		})
	_level_cache.clear()
	_carve_cache.clear()
	# Poziom docelowy liczymy PO wyczyszczeniu cache, korzystajac z terenu
	# naturalnego - stad osobna petla.
	for region in _flatten_regions:
		if int(region["level"]) == 2147483647:
			region["level"] = _median_natural_level(region["rect"])


## Wyciecia terenu: kolumny, ktore znikaja, bo ta przestrzen nalezy juz do
## czegos innego - dzis do lochu.
##
## Teren jest POWIERZCHNIA z kolizja, nie brylą. Kiedy powierzchnia przechodzi
## przez wnetrze sali, gracz dostaje w srodku niewidzialna sciane, a rampa
## wejsciowa konczy sie w litym zboczu. Nie da sie usunac "tylko tej czesci
## ziemi" - kolumne mozna albo zostawic, albo zdjac w calosci. Zdjeta kolumna
## odslania to, co jest pod nia: dach lochu ma wlasna kolizje, wiec gracz staje
## na kamieniu zamiast wpasc w dziure.
##
## Przyjmuje `{"rect": Rect2, "min_y": float, "floor_y": float}`:
##   min_y   - kolumna znika, gdy jej powierzchnia lezy PONIZEJ tej wysokosci.
##             Nad komorami podajemy poziom sufitu, wiec wycina sie wylacznie
##             to, co i tak nie miescilo sie pod ziemia - las nad lochem
##             zostaje nietkniety. Bardzo duze min_y wycina bezwarunkowo,
##             i tak kopiemy row przed wejsciem.
##   floor_y - dokad schodza sciany wykopu. Bez tego wyciecie byloby dziura
##             bez krawedzi, widoczna z boku jako nieskonczenie cienka kartka.
func set_carve_regions(regions: Array) -> void:
	_carve_regions.clear()
	for entry in regions:
		if not (entry is Dictionary):
			continue
		var rect: Rect2 = entry.get("rect", Rect2())
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		_carve_regions.append({
			"rect": rect,
			"min_y": float(entry.get("min_y", -1.0e9)),
			"floor_y": float(entry.get("floor_y", -1.0e9)),
		})
	_carve_cache.clear()


## Poziom dna wykopu dla wycietej komorki albo NOT_CARVED, gdy kolumna zostaje.
##
## Przy pustej liscie wyciec wychodzi natychmiast - swiaty bez lochow nie placa
## za ten mechanizm ani jednego porownania.
func carve_floor_level(global_cell: Vector2i) -> int:
	if _carve_regions.is_empty():
		return NOT_CARVED
	if _carve_cache.has(global_cell):
		return _carve_cache[global_cell]
	var sample := Vector2(
		(global_cell.x + 0.5) * cell_size,
		(global_cell.y + 0.5) * cell_size
	)
	var height := float(get_level_for_cell(global_cell)) * STEP_HEIGHT
	var result := NOT_CARVED
	for region in _carve_regions:
		var rect: Rect2 = region["rect"]
		if not rect.has_point(sample):
			continue
		if height >= float(region["min_y"]):
			continue
		result = int(floor(float(region["floor_y"]) / STEP_HEIGHT))
		break
	_carve_cache[global_cell] = result
	return result


## Mediana naturalnych poziomow w prostokacie - odporna na pojedyncza kolumne
## skalna, ktora sredniej by nie wybaczyla.
func _median_natural_level(rect: Rect2) -> int:
	var samples: Array[int] = []
	var steps := 7
	for iz in range(steps):
		for ix in range(steps):
			var p := Vector2(
				rect.position.x + rect.size.x * (float(ix) + 0.5) / float(steps),
				rect.position.y + rect.size.y * (float(iz) + 0.5) / float(steps)
			)
			samples.append(_natural_level_at(p))
	samples.sort()
	return samples[samples.size() / 2]


func _natural_level_at(sample: Vector2) -> int:
	var raw := height_raw(sample.x, sample.y)
	var dist := sample.length()
	if dist < START_BLEND_RADIUS:
		raw *= _smoothstep01(START_CLEAR_RADIUS, START_BLEND_RADIUS, dist)
	return clampi(floori(raw / STEP_HEIGHT), MIN_LEVEL, MAX_LEVEL)


# ----------------------------------------------------------------- szum
## Deterministyczny hash dwoch liczb calkowitych -> [0,1).
static func _hash2(ix: int, iy: int, seed_value: int) -> float:
	var h := ix * 374761393 + iy * 668265263 + seed_value * 2246822519
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0x7FFFFFFF) / 2147483647.0


static func _fade(t: float) -> float:
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


static func _value_noise(x: float, y: float, seed_value: int) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var u := _fade(x - float(ix))
	var v := _fade(y - float(iy))
	var n00 := _hash2(ix, iy, seed_value)
	var n10 := _hash2(ix + 1, iy, seed_value)
	var n01 := _hash2(ix, iy + 1, seed_value)
	var n11 := _hash2(ix + 1, iy + 1, seed_value)
	return (n00 * (1.0 - u) * (1.0 - v) + n10 * u * (1.0 - v)
		+ n01 * (1.0 - u) * v + n11 * u * v)


static func _fbm(x: float, y: float, seed_value: int, freq: float,
		octaves: int = 4, gain: float = 0.5, lacunarity: float = 2.0) -> float:
	var total := 0.0
	var amp := 1.0
	var norm := 0.0
	var f := freq
	for o in range(octaves):
		total += amp * _value_noise(x * f, y * f, seed_value + o * 7919)
		norm += amp
		amp *= gain
		f *= lacunarity
	return total / norm


## Grzbiety gorskie: odwrocony i wyostrzony szum.
static func _ridged(x: float, y: float, seed_value: int, freq: float,
		octaves: int = 4, gain: float = 0.5, lacunarity: float = 2.0) -> float:
	var total := 0.0
	var amp := 1.0
	var norm := 0.0
	var f := freq
	for o in range(octaves):
		var n := _value_noise(x * f, y * f, seed_value + o * 6271)
		n = 1.0 - absf(n * 2.0 - 1.0)
		total += amp * (n * n)
		norm += amp
		amp *= gain
		f *= lacunarity
	return total / norm


static func _smoothstep01(a: float, b: float, t: float) -> float:
	var d := b - a
	if absf(d) < 0.000001:
		d = 0.000001
	var s := clampf((t - a) / d, 0.0, 1.0)
	return s * s * (3.0 - 2.0 * s)


# --------------------------------------------------------------- wysokosc
## Wysokosc ciagla w metrach, przed kwantyzacja.
func height_raw(wx: float, wz: float) -> float:
	var s := world_seed
	# kontynent: bardzo powolne faliowanie
	var base := (_fbm(wx, wz, s + 11, 0.0022, 3) - 0.5) * 18.0
	# pagorki: amplituda i czestotliwosc musza byc na tyle duze, zeby zbocze
	# przechodzilo kilka tarasow na kilku metrach. Przy lagodnym zboczu
	# kwantyzacja daje poziomice jak na mapie, a nie pagorki.
	var hills := (_fbm(wx, wz, s + 23, 0.019, 3, 0.55) - 0.5) * 16.0
	var bumps := (_fbm(wx, wz, s + 29, 0.045, 2, 0.5) - 0.5) * 5.0
	var detail := (_fbm(wx, wz, s + 37, 0.10, 2) - 0.5) * 2.2

	# GORY tylko tam, gdzie maska przekracza prog - dzieki temu powstaja
	# wyrazne masywy zamiast jednolitego pasma przez cala kraine.
	var mask := _smoothstep01(0.52, 0.78, _fbm(wx, wz, s + 51, 0.0016, 2))
	var peaks := _ridged(wx, wz, s + 67, 0.0055, 4, 0.55)
	var mountains := mask * pow(peaks, 1.6) * 46.0

	var h := base + hills + bumps + detail + mountains
	return h + _column_bonus(wx, wz)


## Slupy skalne. Ostra krawedz profilu daje po kwantyzacji pionowa sciane.
func _column_bonus(wx: float, wz: float) -> float:
	var freq := 0.010
	var gx := wx * freq
	var gz := wz * freq
	var ix := floori(gx)
	var iz := floori(gz)
	var best := 9.9
	var best_id := 0
	for oz in range(-1, 2):
		for ox in range(-1, 2):
			var cx := ix + ox
			var cz := iz + oz
			var px := float(cx) + _hash2(cx, cz, world_seed + 91)
			var pz := float(cz) + _hash2(cx, cz, world_seed + 91 + 1013)
			var d := sqrt((gx - px) * (gx - px) + (gz - pz) * (gz - pz))
			if d < best:
				best = d
				best_id = (cx * 73856093) ^ (cz * 19349663)
	# Tylko czesc komorek dostaje slup - inaczej swiat wyglada jak grzybnia.
	if _hash2(best_id, best_id >> 7, world_seed + 137) <= 0.72:
		return 0.0
	var radius := 0.10 + 0.10 * _hash2(best_id, best_id >> 11, world_seed + 149)
	var height := 6.0 + 16.0 * _hash2(best_id, best_id >> 13, world_seed + 151)
	return _smoothstep01(radius, radius * 0.55, best) * height


# ------------------------------------------------------------------- API
func get_height_at_world(world_position: Vector3) -> float:
	var global_cell := Vector2i(
		floori(world_position.x / cell_size),
		floori(world_position.z / cell_size)
	)
	return get_height_for_cell(global_cell)


func get_height_for_cell(global_cell: Vector2i) -> float:
	return float(get_level_for_cell(global_cell)) * STEP_HEIGHT


func get_level_for_cell(global_cell: Vector2i) -> int:
	if _level_cache.has(global_cell):
		return _level_cache[global_cell]
	var sample := Vector2(
		(global_cell.x + 0.5) * cell_size,
		(global_cell.y + 0.5) * cell_size
	)
	var level := _natural_level_at(sample)
	for region in _flatten_regions:
		var rect: Rect2 = region["rect"]
		var target := int(region["level"])
		if rect.has_point(sample):
			level = target
			break
		var apron := float(region["apron"])
		if apron <= 0.0:
			continue
		# Poza placem, ale w obwodce: wysokosc przechodzi plynnie w teren.
		var grown := rect.grow(apron)
		if not grown.has_point(sample):
			continue
		var edge := _distance_outside_rect(rect, sample)
		var t := _smoothstep01(0.0, apron, edge)
		level = int(round(lerpf(float(target), float(level), t)))
	_level_cache[global_cell] = level
	return level


static func _distance_outside_rect(rect: Rect2, p: Vector2) -> float:
	var dx := maxf(maxf(rect.position.x - p.x, 0.0), p.x - (rect.position.x + rect.size.x))
	var dz := maxf(maxf(rect.position.y - p.y, 0.0), p.y - (rect.position.y + rect.size.y))
	return sqrt(dx * dx + dz * dz)


# ------------------------------------------------------- szukanie dzialki
## Powyzej tej wysokosci to juz gora - osady sie tam nie stawia.
const SETTLEMENT_MAX_HEIGHT := 18.0
## Najwiekszy dopuszczalny uskok wewnatrz dzialki, w stopniach.
const SETTLEMENT_MAX_SLOPE := 4
## Najwieksza dopuszczalna roznica poziomow miedzy najnizszym a najwyzszym
## punktem dzialki. Wiecej znaczy, ze budynki wisialyby w powietrzu.
const SETTLEMENT_MAX_SPREAD := 6


## Ocena konkretnego prostokata jako dzialki pod budowle.
##
## Zwraca {"ok", "level", "spread", "max_slope", "min_h", "max_h"}.
func evaluate_site(rect: Rect2) -> Dictionary:
	var lo := 1 << 30
	var hi := -(1 << 30)
	var worst_slope := 0
	var samples: Array[int] = []
	var steps := 7
	for iz in range(steps):
		for ix in range(steps):
			var p := Vector2(
				rect.position.x + rect.size.x * (float(ix) + 0.5) / float(steps),
				rect.position.y + rect.size.y * (float(iz) + 0.5) / float(steps)
			)
			var cell := Vector2i(floori(p.x / cell_size), floori(p.y / cell_size))
			var lv := get_level_for_cell(cell)
			lo = mini(lo, lv)
			hi = maxi(hi, lv)
			worst_slope = maxi(worst_slope, get_slope_steps(cell))
			samples.append(lv)
	samples.sort()
	var median: int = samples[samples.size() / 2]
	var spread := hi - lo
	var max_h := float(hi) * STEP_HEIGHT
	return {
		"ok": (spread <= SETTLEMENT_MAX_SPREAD
			and worst_slope <= SETTLEMENT_MAX_SLOPE
			and max_h <= SETTLEMENT_MAX_HEIGHT),
		"level": median,
		"spread": spread,
		"max_slope": worst_slope,
		"min_h": float(lo) * STEP_HEIGHT,
		"max_h": max_h,
	}


## Szuka najlepszej plaskiej dzialki w promieniu od punktu startowego.
##
## Osada NIE MOZE stanac na gorze ani na szczycie kolumny - budynki wisialyby
## nad przepascia albo tonely w zboczu. Kryteria: maly rozrzut wysokosci, brak
## stromych uskokow i wysokosc ponizej linii gor.
##
## Zwraca {"found", "centre": Vector2, "rect": Rect2, "level": int, ...}.
func find_flat_site(preferred_centre: Vector2, footprint: Vector2,
		search_radius: float = 96.0) -> Dictionary:
	var best := {"found": false}
	var best_score := -1.0
	var stride := maxf(cell_size * 2.0, 4.0)
	var rings := int(search_radius / stride)
	for ring in range(rings + 1):
		for iz in range(-ring, ring + 1):
			for ix in range(-ring, ring + 1):
				# tylko obwod pierscienia - srodek juz sprawdzony
				if ring > 0 and absi(ix) != ring and absi(iz) != ring:
					continue
				var centre := preferred_centre + Vector2(ix, iz) * stride
				var rect := Rect2(centre - footprint * 0.5, footprint)
				var info := evaluate_site(rect)
				if not bool(info["ok"]):
					continue
				# Im rowniej i im blizej punktu startowego, tym lepiej.
				var distance := centre.distance_to(preferred_centre)
				var score := 100.0 - float(int(info["spread"])) * 8.0 \
					- float(int(info["max_slope"])) * 4.0 \
					- distance / maxf(search_radius, 1.0) * 25.0
				if score > best_score:
					best_score = score
					best = {
						"found": true,
						"centre": centre,
						"rect": rect,
						"level": int(info["level"]),
						"spread": int(info["spread"]),
						"max_slope": int(info["max_slope"]),
						"height": float(int(info["level"])) * STEP_HEIGHT,
						"score": score,
					}
		# Pierwszy pierscien z trafieniem wystarczy - nie ma sensu odchodzic
		# dalej od preferowanego miejsca, jesli blisko jest dobra dzialka.
		if best.get("found", false) and ring >= 2:
			break
	return best


# ------------------------------------------------------------ roslinnosc
## Gestosc lasu. ~1 drzewo na 38 m2 w gestwinie, polany pomiedzy.
##
## Prog 0.42 z gainem 0.16 dawal 1 drzewo na 164 m2 - to byl rzadki zagajnik,
## a nie las. Odwrotny skrajny przypadek (1 na 22 m2) zakrywal kolumny
## i pagorki, czyli to, po co ten teren w ogole powstal.
const TREE_DENSITY_THRESHOLD := 0.32
const TREE_DENSITY_GAIN := 0.30
const TREE_DENSITY_CAP := 0.125
const TREE_MAX_SLOPE_STEPS := 2


## Rozstawienie roslinnosci dla chunku - z tego samego szumu co rzezba, wiec
## las jest deterministyczny i identyczny przy kazdym wejsciu do gry.
##
## Zwraca tablice slownikow:
##   {"kind": "tree_big"|"tree_mid"|"tree_small"|"rock",
##    "local": Vector3 (wzgledem poczatku chunku, y = wysokosc terenu),
##    "scale": float}
func get_chunk_props(chunk_coord: Vector2i) -> Array:
	var out: Array = []
	var s := world_seed
	for local_z in range(CELLS_PER_CHUNK):
		for local_x in range(CELLS_PER_CHUNK):
			var cell := chunk_coord * CELLS_PER_CHUNK + Vector2i(local_x, local_z)
			var wx := (cell.x + 0.5) * cell_size
			var wz := (cell.y + 0.5) * cell_size
			var slope := get_slope_steps(cell)
			var height := get_height_for_cell(cell)
			var local := Vector3(
				float(local_x) * cell_size + cell_size * 0.5,
				height,
				float(local_z) * cell_size + cell_size * 0.5
			)
			var jitter := _hash2(floori(wx), floori(wz), s + 223)
			var roll := _hash2(floori(wx), floori(wz), s + 227)

			# drzewa
			if slope <= TREE_MAX_SLOPE_STEPS:
				var dens := _fbm(wx, wz, s + 211, 0.006, 2)
				if dens > TREE_DENSITY_THRESHOLD:
					var p := minf((dens - TREE_DENSITY_THRESHOLD) * TREE_DENSITY_GAIN,
						TREE_DENSITY_CAP)
					if jitter < p:
						var kind := "tree_small"
						var scale := 0.6 + 0.3 * roll
						if roll > 0.86:
							kind = "tree_big"
							scale = 1.5 + 0.4 * roll
						elif roll > 0.52:
							kind = "tree_mid"
							scale = 1.0 + 0.3 * roll
						out.append({"kind": kind, "local": local, "scale": scale})
						continue

			# skaly - preferuja uskoki
			var rock_roll := _hash2(floori(wx) + 7919, floori(wz), s + 233)
			if rock_roll > 0.9965 and (slope >= 2 or rock_roll > 0.9985):
				out.append({"kind": "rock", "local": local,
					"scale": 0.7 + 1.6 * rock_roll})
	return out


## Najwiekszy skok do sasiada w stopniach - miara "czy tu wejde".
func get_slope_steps(global_cell: Vector2i) -> int:
	var here := get_level_for_cell(global_cell)
	var worst := 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		worst = maxi(worst, absi(here - get_level_for_cell(global_cell + d)))
	return worst


## Czy z tej komorki da sie wejsc na sasiada bez wspinania.
func is_walkable_between(a: Vector2i, b: Vector2i) -> bool:
	return absi(get_level_for_cell(a) - get_level_for_cell(b)) <= WALK_STEPS


func get_chunk_levels(chunk_coord: Vector2i) -> PackedInt32Array:
	var levels := PackedInt32Array()
	levels.resize(CELLS_PER_CHUNK * CELLS_PER_CHUNK)
	for local_z in range(CELLS_PER_CHUNK):
		for local_x in range(CELLS_PER_CHUNK):
			var global_cell := chunk_coord * CELLS_PER_CHUNK + Vector2i(local_x, local_z)
			levels[local_z * CELLS_PER_CHUNK + local_x] = get_level_for_cell(global_cell)
	return levels


# ------------------------------------------------------------- kolorystyka
const GRASS_LOW := Color(0.29, 0.52, 0.23)
const GRASS := Color(0.40, 0.66, 0.28)
const GRASS_HI := Color(0.52, 0.73, 0.36)
const ROCK := Color(0.50, 0.49, 0.47)
const ROCK_DARK := Color(0.38, 0.37, 0.35)
const SNOW := Color(0.91, 0.93, 0.96)
const DIRT := Color(0.48, 0.36, 0.24)
const GRASS_SIDE := Color(0.28, 0.48, 0.21)
const LITTER := Color(0.31, 0.27, 0.16)   # sciolka pod koronami drzew


## Progi liczymy w METRACH uskoku, nie w stopniach tarasu - inaczej zmiana
## wysokosci kroku wywraca cala kolorystyke swiata.
##
## `tint` to powolny szum lamiacy jednolita zielen na plamy, `litter` to
## sciolka pod gestymi koronami. Bez tego laka jest jedna plama koloru
## i teren wyglada plasko mimo rzezby.
func _surface_color(height: float, slope: int, tint: float, litter: float) -> Color:
	var drop_m := float(slope) * STEP_HEIGHT
	if height > 34.0:
		return SNOW
	if drop_m > 5.0:
		return ROCK_DARK
	if drop_m > 2.5 or height > 26.0:
		return ROCK
	var base := GRASS
	if height > 16.0:
		base = GRASS_HI
	elif height < 1.0:
		base = GRASS_LOW
	base = base * (0.86 + 0.28 * tint)
	return base.lerp(LITTER, litter)


## Sciana boczna zalezy od WYSOKOSCI USKOKU, nie od nachylenia okolicy.
## Male uskoki dostaja ciemniejsza trawe - inaczej kazdy taras obrysowuje sie
## brazowa kreska i teren czyta sie jak mapa poziomicowa.
func _wall_color(height: float, drop_steps: int, tint: float) -> Color:
	var drop_m := float(drop_steps) * STEP_HEIGHT
	if height > 30.0 or drop_m >= 3.0:
		return ROCK_DARK
	if drop_m >= 1.5:
		return DIRT
	return GRASS_SIDE * (0.88 + 0.24 * tint)


func build_chunk(chunk_coord: Vector2i) -> Dictionary:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var levels := get_chunk_levels(chunk_coord)
	var min_level := MAX_LEVEL
	var max_level := MIN_LEVEL

	for local_z in range(CELLS_PER_CHUNK):
		for local_x in range(CELLS_PER_CHUNK):
			var global_cell := chunk_coord * CELLS_PER_CHUNK + Vector2i(local_x, local_z)
			# Kolumna wycieta nie dostaje ani gornej scianki, ani wlasnych scian
			# bocznych. Znika razem z kolizja, bo kolizja terenu powstaje z tej
			# samej siatki - to wlasnie otwiera row wejsciowy i zdejmuje
			# niewidzialna sciane z wnetrza lochu.
			if carve_floor_level(global_cell) != NOT_CARVED:
				continue
			var level := levels[local_z * CELLS_PER_CHUNK + local_x]
			min_level = mini(min_level, level)
			max_level = maxi(max_level, level)
			var height := float(level) * STEP_HEIGHT
			var x0 := local_x * cell_size
			var x1 := x0 + cell_size
			var z0 := local_z * cell_size
			var z1 := z0 + cell_size
			var slope := get_slope_steps(global_cell)
			var jitter := _cell_jitter(global_cell)
			var wx := (global_cell.x + 0.5) * cell_size
			var wz := (global_cell.y + 0.5) * cell_size
			var tint := _fbm(wx, wz, world_seed + 401, 0.03, 2)
			# Sciolka bierze sie z TEGO SAMEGO szumu co gestosc lasu, wiec
			# ciemna ziemia jest dokladnie tam, gdzie stoja drzewa.
			var litter := clampf((_fbm(wx, wz, world_seed + 211, 0.006, 2) - 0.34) * 2.4,
				0.0, 0.55)
			var top_tint: Color = _surface_color(height, slope, tint, litter) * jitter
			_append_quad(
				vertices, normals, colors, indices,
				Vector3(x0, height, z0), Vector3(x0, height, z1),
				Vector3(x1, height, z1), Vector3(x1, height, z0),
				Vector3.UP, top_tint
			)
			for direction in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				_add_step_wall(vertices, normals, colors, indices, global_cell,
					direction, x0, x1, z0, z1, height, level, jitter, tint)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	# Chunk w calosci wyciety nie ma ani jednego wierzcholka, a dodanie pustej
	# powierzchni jest bledem w Godocie. Zwracamy pusta siatke - kolizja tez
	# z niej powstaje, wiec w tym miejscu po prostu nie ma terenu.
	if not vertices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	else:
		min_level = 0
		max_level = 0
	return {
		"mesh": mesh,
		"levels": levels,
		"vertices": vertices.size(),
		"triangles": indices.size() / 3,
		"min_height": float(min_level) * STEP_HEIGHT,
		"max_height": float(max_level) * STEP_HEIGHT,
		"fingerprint": _levels_fingerprint(levels),
	}


func _add_step_wall(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	colors: PackedColorArray,
	indices: PackedInt32Array,
	global_cell: Vector2i,
	direction: Vector2i,
	x0: float, x1: float, z0: float, z1: float,
	height: float, level: int, jitter: float, tint: float
) -> void:
	var neighbour := global_cell + direction
	# Sasiad wyciety nie ma juz powierzchni, wiec sciana schodzi do dna wykopu.
	# Bez tego row wejsciowy bylby dziura o zerowej grubosci krawedzi.
	var carved := carve_floor_level(neighbour)
	var neighbor_level := carved if carved != NOT_CARVED else get_level_for_cell(neighbour)
	if neighbor_level >= level:
		return
	var neighbor_height := float(neighbor_level) * STEP_HEIGHT
	var wall: Color = _wall_color(height, level - neighbor_level, tint) * jitter
	if direction == Vector2i(-1, 0):
		_append_quad(vertices, normals, colors, indices,
			Vector3(x0, height, z0), Vector3(x0, neighbor_height, z0),
			Vector3(x0, neighbor_height, z1), Vector3(x0, height, z1),
			Vector3.LEFT, wall.darkened(0.10))
	elif direction == Vector2i(1, 0):
		_append_quad(vertices, normals, colors, indices,
			Vector3(x1, height, z1), Vector3(x1, neighbor_height, z1),
			Vector3(x1, neighbor_height, z0), Vector3(x1, height, z0),
			Vector3.RIGHT, wall.darkened(0.10))
	elif direction == Vector2i(0, -1):
		_append_quad(vertices, normals, colors, indices,
			Vector3(x1, height, z0), Vector3(x1, neighbor_height, z0),
			Vector3(x0, neighbor_height, z0), Vector3(x0, height, z0),
			Vector3.FORWARD, wall.darkened(0.14))
	else:
		_append_quad(vertices, normals, colors, indices,
			Vector3(x0, height, z1), Vector3(x0, neighbor_height, z1),
			Vector3(x1, neighbor_height, z1), Vector3(x1, height, z1),
			Vector3.BACK, wall.darkened(0.14))


func _append_quad(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	colors: PackedColorArray,
	indices: PackedInt32Array,
	a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	normal: Vector3, color: Color
) -> void:
	var start := vertices.size()
	vertices.append_array(PackedVector3Array([a, b, c, d]))
	normals.append_array(PackedVector3Array([normal, normal, normal, normal]))
	colors.append_array(PackedColorArray([color, color, color, color]))
	# Godot traktuje trojkaty zgodne z ruchem wskazowek jako przednie sciany.
	indices.append_array(PackedInt32Array([start, start + 2, start + 1, start, start + 3, start + 2]))


## Cztery bardzo bliskie odcienie rozbijaja wielka plaska powierzchnie, ale
## nie zdradzaja granic chunkow - hash jest globalny.
func _cell_jitter(global_cell: Vector2i) -> float:
	var mixed := absi(global_cell.x * 73856093 ^ global_cell.y * 19349663 ^ world_seed)
	return [0.95, 0.98, 1.01, 1.04][mixed & 3]


func _levels_fingerprint(levels: PackedInt32Array) -> String:
	var hash_value := 2166136261
	for level in levels:
		hash_value = int((hash_value ^ (level + 17)) * 16777619) & 0x7fffffff
	return "%08x" % hash_value
