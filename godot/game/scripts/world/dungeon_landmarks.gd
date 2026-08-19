extends RefCounted

## Komnaty-landmarki: autorskie ksztalty wnetrza stemplowane na wygenerowane
## komnaty.
##
## Po co: sama topologia nasyca sie szybko. Gracz nie widzi grafu, tylko
## sylwetke i punkty orientacyjne, wiec trzydziesci lochow roznicych sie
## wylacznie liczba korytarzy jest odbierane jako trzy albo cztery.
## To jest os "komnaty-landmarki" z docs/DUNGEON_GENERATOR_041.md sekcja 7a.
##
## Wazne: te wzory nie potrzebuja ZADNYCH nowych modeli. Operuja na komorkach
## podlogi, czyli zmieniaja sam ksztalt wnetrza. Assety moga dojsc pozniej
## i beda tylko dekoracja na gotowej bryle.
##
## Niezmiennik nadrzedny: po ostemplowaniu loch MUSI zostac przejezdny.
## Kazdy wzor jest sprawdzany i cofany, jesli odcina cokolwiek od wejscia.

const Layout := preload("res://scripts/world/dungeon_layout.gd")
const Cells := preload("res://scripts/world/dungeon_cells.gd")
const Rng := preload("res://scripts/world/dungeon_rng.gd")

## UWAGA na kierunek dzialania: usuniecie komorki z `cells` NIE robi dziury
## w podlodze, tylko zostawia LITY KAMIEN - sciany generuja sie automatycznie
## wokol kazdej pustki. Dlatego wzory nazywaja sie tym, czym faktycznie sa.
const KIND_PILLARS := "pillar_hall"     ## siatka filarow od podlogi po sufit
const KIND_MONOLITH := "monolith_hall"  ## lity blok posrodku, obchodzi sie go
const KIND_OCTAGON := "octagon_hall"    ## sciete naroza - sala osmioboczna
const KIND_SANCTUM := "inner_sanctum"   ## komnata w komnacie, jedno wejscie

const KINDS := [KIND_PILLARS, KIND_MONOLITH, KIND_OCTAGON, KIND_SANCTUM]

## Minimalny bok komnaty, zeby wzor mial sens. Ponizej tego zostawiamy pustke.
const MIN_ROOM_SIDE := 9
## Ile landmarkow probujemy postawic w danym tierze.
const LANDMARKS_PER_TIER := {1: 1, 2: 1, 3: 2, 4: 3}


## Stempluje landmarki na gotowym wyniku Cells.from_layout().
## Modyfikuje `cells` w miejscu i zwraca opis postawionych komnat:
## [{ segment, kind, rect, feature_cells }]
static func apply(layout: Dictionary, cells: Dictionary) -> Array[Dictionary]:
	var placed: Array[Dictionary] = []
	if layout.is_empty() or cells.is_empty():
		return placed

	var tier: int = int(layout.get("tier", 1))
	var wanted: int = int(LANDMARKS_PER_TIER.get(tier, 1))
	if wanted <= 0:
		return placed

	# Ten sam seed lochu daje te same landmarki - inaczej uklad przestalby byc
	# odtwarzalny z zapisu.
	var rng := Rng.state(int(layout.get("seed", 0)), 991)
	var entrance: Vector2i = Cells.entrance_cell(layout)

	var candidates := _candidates(layout)
	if candidates.is_empty():
		return placed

	for i in range(candidates.size()):
		if placed.size() >= wanted:
			break
		var segment: Dictionary = candidates[i]
		var kind: String = KINDS[Rng.range_int(rng, 0, KINDS.size() - 1)]
		var carved := _stamp(cells, segment["rect"], kind, rng)
		if carved.is_empty():
			continue
		# Wzor moglby odciac fragment lochu - wtedy cofamy go w calosci.
		if not Cells.layout_is_connected(cells, entrance):
			for cell in carved:
				cells[cell] = true
			continue
		placed.append({
			"segment": segment["id"],
			"kind": kind,
			"rect": segment["rect"],
			"feature_cells": carved,
		})
	return placed


## Komnaty nadajace sie pod landmark: zwykle pokoje i sala bossa, dostatecznie
## duze, w kolejnosci od najglebszych - landmark ma byc nagroda za wejscie
## w glab, nie pierwsza rzecza za drzwiami.
static func _candidates(layout: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var segments: Array = layout.get("segments", [])
	for segment in segments:
		var kind: String = segment["kind"]
		if kind != Layout.KIND_ROOM and kind != Layout.KIND_BOSS:
			continue
		var rect: Rect2i = segment["rect"]
		if mini(rect.size.x, rect.size.y) < MIN_ROOM_SIDE:
			continue
		out.append(segment)
	out.sort_custom(func(a, b): return int(a["depth"]) > int(b["depth"]))
	return out


## Wycina wzor z komnaty. Zwraca usuniete komorki, zeby dalo sie cofnac.
static func _stamp(cells: Dictionary, rect: Rect2i, kind: String, rng: Array) -> Array[Vector2i]:
	match kind:
		KIND_PILLARS:
			return _pillars(cells, rect, rng)
		KIND_MONOLITH:
			return _monolith(cells, rect)
		KIND_OCTAGON:
			return _octagon(cells, rect, rng)
		KIND_SANCTUM:
			return _sanctum(cells, rect, rng)
	return [] as Array[Vector2i]


## Siatka filarow z marginesem przy scianach. Filary stoja co trzecia komorke,
## wiec miedzy nimi zawsze zostaje przejscie.
static func _pillars(cells: Dictionary, rect: Rect2i, rng: Array) -> Array[Vector2i]:
	var removed: Array[Vector2i] = []
	var step := 3
	var margin := 2
	var jitter := Rng.range_int(rng, 0, 1)
	for x in range(rect.position.x + margin + jitter, rect.position.x + rect.size.x - margin, step):
		for z in range(rect.position.y + margin, rect.position.y + rect.size.y - margin, step):
			var cell := Vector2i(x, z)
			if cells.has(cell):
				cells.erase(cell)
				removed.append(cell)
	return removed


## Monolit: lity blok kamienia posrodku komnaty. Trasa prowadzi dookola,
## a bryla jest widoczna z kazdego wejscia - najprostszy punkt orientacyjny.
static func _monolith(cells: Dictionary, rect: Rect2i) -> Array[Vector2i]:
	var removed: Array[Vector2i] = []
	var margin := 3
	if rect.size.x <= margin * 2 + 1 or rect.size.y <= margin * 2 + 1:
		return removed
	for x in range(rect.position.x + margin, rect.position.x + rect.size.x - margin):
		for z in range(rect.position.y + margin, rect.position.y + rect.size.y - margin):
			var cell := Vector2i(x, z)
			if cells.has(cell):
				cells.erase(cell)
				removed.append(cell)
	return removed


## Sciete naroza: cztery rogi zabudowane kamieniem, wiec sala czyta sie jako
## osmiobok zamiast pudelka. Nic nie odcina, bo naroznik nigdy nie lezy na
## jedynej trasie przez pomieszczenie.
static func _octagon(cells: Dictionary, rect: Rect2i, rng: Array) -> Array[Vector2i]:
	var removed: Array[Vector2i] = []
	var depth := 1 + Rng.range_int(rng, 0, 1)
	var corners := [
		rect.position,
		Vector2i(rect.position.x + rect.size.x - depth, rect.position.y),
		Vector2i(rect.position.x, rect.position.y + rect.size.y - depth),
		Vector2i(rect.position.x + rect.size.x - depth, rect.position.y + rect.size.y - depth),
	]
	for corner in corners:
		for x in range(corner.x, corner.x + depth):
			for z in range(corner.y, corner.y + depth):
				var cell := Vector2i(x, z)
				if cells.has(cell):
					cells.erase(cell)
					removed.append(cell)
	return removed


## Komnata w komnacie: wewnetrzny pierscien scian z JEDNYM wejsciem.
##
## Pierwsza wersja zostawiala wnetrze celowo odciete, jako skarbiec pod zagadke
## z D-053. To bylo bledne: nieosiagalna komorka lamie niezmiennik
## przejezdnosci, wiec kontrola cofalaby ten wzor za kazdym razem i sanktuarium
## nigdy by sie nie pojawilo. Jedno przejscie zachowuje niezmiennik, a sala
## z pojedynczym podejsciem czyta sie jak skarbiec i jest lepszym landmarkiem.
static func _sanctum(cells: Dictionary, rect: Rect2i, rng: Array) -> Array[Vector2i]:
	var removed: Array[Vector2i] = []
	var margin := 3
	if rect.size.x <= margin * 2 + 3 or rect.size.y <= margin * 2 + 3:
		return removed
	var inner := Rect2i(rect.position + Vector2i(margin, margin),
		rect.size - Vector2i(margin * 2, margin * 2))
	var far := inner.position + inner.size - Vector2i.ONE
	# Wejscie na srodku losowo wybranej sciany wewnetrznego pierscienia.
	var side := Rng.range_int(rng, 0, 3)
	var entry := Vector2i(inner.position.x + inner.size.x / 2, inner.position.y)
	if side == 1:
		entry = Vector2i(inner.position.x + inner.size.x / 2, far.y)
	elif side == 2:
		entry = Vector2i(inner.position.x, inner.position.y + inner.size.y / 2)
	elif side == 3:
		entry = Vector2i(far.x, inner.position.y + inner.size.y / 2)

	for x in range(inner.position.x, inner.position.x + inner.size.x):
		for z in range(inner.position.y, inner.position.y + inner.size.y):
			var on_edge := x == inner.position.x or x == far.x or z == inner.position.y or z == far.y
			if not on_edge:
				continue
			var cell := Vector2i(x, z)
			if cell == entry:
				continue
			if cells.has(cell):
				cells.erase(cell)
				removed.append(cell)
	return removed
