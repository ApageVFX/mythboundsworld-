extends RefCounted

## Generator ukladu lochu - CZYSTA LOGIKA. Zero wezlow Godota, zero rysowania.
## Wejscie: { seed, tier, budget_override }. Wyjscie: tablica segmentow.
##
## Kontrakt: docs/DUNGEON_GENERATOR_041.md
##
## Deterministyczna losowosc siedzi w dungeon_rng.gd.

const Rng := preload("res://scripts/world/dungeon_rng.gd")

const KIND_ENTRANCE := "entrance"
const KIND_CORRIDOR := "corridor"
const KIND_ROOM := "room"
const KIND_JUNCTION := "junction"
const KIND_HIDDEN := "hidden"
const KIND_BOSS := "boss_hall"

## Wlasciciel: "loch nigdy nie ma miec 30 segmentow". Dwa segmenty marginesu.
const HARD_SEGMENT_LIMIT := 28

## Budzet per tier zagrozenia. Klucze zgodne z docs/DUNGEON_GENERATOR_041.md.
const TIERS := {
	1: {"min": 8, "max": 11, "hidden": Vector2i(0, 1), "traps": Vector2i(0, 0)},
	2: {"min": 12, "max": 16, "hidden": Vector2i(1, 1), "traps": Vector2i(1, 2)},
	3: {"min": 16, "max": 21, "hidden": Vector2i(1, 2), "traps": Vector2i(2, 4)},
	4: {"min": 21, "max": 27, "hidden": Vector2i(2, 3), "traps": Vector2i(4, 6)},
}

## Rozmiary w komorkach. Korytarz dostaje dlugosc wzdluz kierunku marszu.
const SIZE_ENTRANCE := Vector2i(6, 6)
const SIZE_JUNCTION := Vector2i(6, 6)
const ROOM_MIN := 8
const ROOM_MAX := 14
const HIDDEN_MIN := 5
const HIDDEN_MAX := 7
const BOSS_MIN := 18
const BOSS_MAX := 24
const CORRIDOR_WIDTH := 3
const CORRIDOR_MIN := 6
const CORRIDOR_MAX := 10

## Odstep miedzy prostokatami, zeby sciany dwoch segmentow sie nie zlewaly.
const GAP := 1
## Ile razy probujemy ulozyc caly loch, zanim odpuscimy i zwrocimy krotszy.
const LAYOUT_ATTEMPTS := 24


# ------------------------------------------------------------------ publiczne

## Zwraca { segments, budget, tier, seed, spine_length, hidden_count, trap_slots }.
## Segment: { id, kind, rect, connections, depth, tags }.
static func generate(layout_seed: int, tier: int, budget_override: int = 0) -> Dictionary:
	var clamped_tier := clampi(tier, 1, 4)
	var spec: Dictionary = TIERS[clamped_tier]

	for attempt in range(LAYOUT_ATTEMPTS):
		# Kazda proba miesza seed, ale deterministycznie - ten sam layout_seed
		# zawsze przechodzi te sama sciezke prob.
		var rng := Rng.state(layout_seed, attempt)
		var budget := budget_override
		if budget <= 0:
			budget = Rng.range_int(rng, spec["min"], spec["max"])
		budget = clampi(budget, 3, HARD_SEGMENT_LIMIT)

		var result := _attempt(rng, budget, spec)
		if not result.is_empty():
			result["tier"] = clamped_tier
			result["seed"] = layout_seed
			result["budget"] = budget
			return result

	# Nie powinno sie zdarzyc, ale lepiej oddac minimalny poprawny loch
	# niz pusty slownik, ktory wywroci builder.
	return _fallback(layout_seed, clamped_tier)


static func tier_for_level(level: int) -> int:
	if level <= 2:
		return 1
	if level <= 4:
		return 2
	if level <= 6:
		return 3
	return 4


# -------------------------------------------------------------------- budowa

static func _attempt(rng: Array, budget: int, spec: Dictionary) -> Dictionary:
	var segments: Array[Dictionary] = []
	var occupied: Array[Rect2i] = []

	# Wejscie zawsze w (0,0) i zawsze pierwsze.
	var entrance := _make_segment(0, KIND_ENTRANCE, Rect2i(Vector2i.ZERO, SIZE_ENTRANCE), 0)
	segments.append(entrance)
	occupied.append(entrance["rect"])

	var head := 0
	var dir: Vector2i = Rng.DIRS[Rng.range_int(rng, 0, 3)]
	# Jeden segment budzetu rezerwujemy na sale bossa.
	var spine_target := budget - 1
	var placed_spine := 1

	while placed_spine < spine_target:
		var kind := _next_spine_kind(rng, segments[head]["kind"])
		var size := _size_for(rng, kind, dir)
		var placement := _place(rng, occupied, segments[head]["rect"], dir, size)
		if placement.is_empty():
			# Slepy zaulek geometryczny - sprobuj innego kierunku, potem odpusc.
			var turned := false
			for candidate in Rng.shuffled_dirs(rng):
				var retry := _place(rng, occupied, segments[head]["rect"], candidate, _size_for(rng, kind, candidate))
				if not retry.is_empty():
					dir = candidate
					placement = retry
					turned = true
					break
			if not turned:
				break

		var segment := _make_segment(segments.size(), kind, placement["rect"], segments[head]["depth"] + 1)
		segments.append(segment)
		occupied.append(segment["rect"])
		_connect(segments, head, segment["id"])
		head = segment["id"]
		placed_spine += 1
		# Rzadka zmiana kierunku lamie korytarz w litere L zamiast prostej rury.
		if Rng.range_int(rng, 0, 99) < 34:
			dir = Rng.turn(rng, dir)

	# Sala bossa musi istniec - bez niej loch nie ma zakonczenia.
	var boss_size := _size_for(rng, KIND_BOSS, dir)
	var boss_placement := _place(rng, occupied, segments[head]["rect"], dir, boss_size)
	if boss_placement.is_empty():
		for candidate in Rng.shuffled_dirs(rng):
			boss_placement = _place(rng, occupied, segments[head]["rect"], candidate, _size_for(rng, KIND_BOSS, candidate))
			if not boss_placement.is_empty():
				break
	if boss_placement.is_empty():
		return {}

	# Kregoslup potrafi sie zakleszczyc geometrycznie i urwac w polowie. Bez tego
	# odrzucenia ~3,5% lochow tieru 4 wychodzilo dlugosci 11 zamiast 21-27,
	# czyli deepwild dawal loch krotszy niz startowy. Niech petla prob poszuka
	# innego ulozenia zamiast po cichu oddawac kadlubek.
	if placed_spine < spine_target:
		return {}

	var boss := _make_segment(segments.size(), KIND_BOSS, boss_placement["rect"], segments[head]["depth"] + 1)
	segments.append(boss)
	occupied.append(boss["rect"])
	_connect(segments, head, boss["id"])

	var spine_length := segments.size()
	var hidden_count := _add_hidden(rng, segments, occupied, spec["hidden"])

	if segments.size() > HARD_SEGMENT_LIMIT:
		return {}

	return {
		"segments": segments,
		"spine_length": spine_length,
		"hidden_count": hidden_count,
		"trap_slots": Rng.range_int(rng, spec["traps"].x, spec["traps"].y),
	}


## Ukryte pokoje wisza jako liscie na komnatach - wzorzec "pokoj B -> ukryty -> pokoj B".
static func _add_hidden(rng: Array, segments: Array[Dictionary], occupied: Array[Rect2i], span: Vector2i) -> int:
	var wanted := Rng.range_int(rng, span.x, span.y)
	if wanted <= 0:
		return 0
	var hosts: Array[int] = []
	for segment in segments:
		if segment["kind"] == KIND_ROOM:
			hosts.append(segment["id"])
	if hosts.is_empty():
		return 0

	var added := 0
	for i in range(wanted):
		if segments.size() >= HARD_SEGMENT_LIMIT:
			break
		var host: int = hosts[Rng.range_int(rng, 0, hosts.size() - 1)]
		for candidate in Rng.shuffled_dirs(rng):
			var size := _size_for(rng, KIND_HIDDEN, candidate)
			var placement := _place(rng, occupied, segments[host]["rect"], candidate, size)
			if placement.is_empty():
				continue
			var hidden := _make_segment(segments.size(), KIND_HIDDEN, placement["rect"], segments[host]["depth"] + 1)
			hidden["tags"].append("concealed")
			segments.append(hidden)
			occupied.append(hidden["rect"])
			_connect(segments, host, hidden["id"])
			# Gospodarz staje sie rozwidleniem - ma teraz co najmniej trzy wyjscia.
			if segments[host]["connections"].size() >= 3:
				segments[host]["tags"].append("junction_like")
			added += 1
			break
	return added


# ------------------------------------------------------------------ geometria

static func _place(rng: Array, occupied: Array[Rect2i], from: Rect2i, dir: Vector2i, size: Vector2i) -> Dictionary:
	# Segment przykleja sie do sciany poprzednika z odstepem GAP, a przesuniecie
	# wzdluz tej sciany losujemy, zeby korytarze nie wychodzily zawsze ze srodka.
	var origin := Vector2i.ZERO
	if dir.x != 0:
		var x := from.position.x + from.size.x + GAP if dir.x > 0 else from.position.x - GAP - size.x
		var slide := Rng.range_int(rng, -maxi(0, size.y - 2), maxi(0, from.size.y - 2))
		origin = Vector2i(x, from.position.y + slide)
	else:
		var y := from.position.y + from.size.y + GAP if dir.y > 0 else from.position.y - GAP - size.y
		var slide := Rng.range_int(rng, -maxi(0, size.x - 2), maxi(0, from.size.x - 2))
		origin = Vector2i(from.position.x + slide, y)

	var rect := Rect2i(origin, size)
	for taken in occupied:
		# Rozrost o GAP wylapuje takze stykajace sie sciany, nie tylko nachodzenie.
		if taken.grow(GAP).intersects(rect):
			return {}
	return {"rect": rect}


static func _size_for(rng: Array, kind: String, dir: Vector2i) -> Vector2i:
	match kind:
		KIND_CORRIDOR:
			var length := Rng.range_int(rng, CORRIDOR_MIN, CORRIDOR_MAX)
			return Vector2i(length, CORRIDOR_WIDTH) if dir.x != 0 else Vector2i(CORRIDOR_WIDTH, length)
		KIND_ROOM:
			return Vector2i(Rng.range_int(rng, ROOM_MIN, ROOM_MAX), Rng.range_int(rng, ROOM_MIN, ROOM_MAX))
		KIND_HIDDEN:
			return Vector2i(Rng.range_int(rng, HIDDEN_MIN, HIDDEN_MAX), Rng.range_int(rng, HIDDEN_MIN, HIDDEN_MAX))
		KIND_BOSS:
			var side := Rng.range_int(rng, BOSS_MIN, BOSS_MAX)
			return Vector2i(side, Rng.range_int(rng, BOSS_MIN, BOSS_MAX))
		KIND_JUNCTION:
			return SIZE_JUNCTION
	return SIZE_ENTRANCE


## Rytm trasy: po korytarzu czesciej komnata, po komnacie czesciej korytarz,
## ale seria "korytarz korytarz" i "pokoj pokoj" musi byc mozliwa - wlasciciel
## podal ja wprost w przykladzie ukladu.
static func _next_spine_kind(rng: Array, previous: String) -> String:
	var roll := Rng.range_int(rng, 0, 99)
	if previous == KIND_CORRIDOR:
		return KIND_CORRIDOR if roll < 30 else KIND_ROOM
	return KIND_ROOM if roll < 25 else KIND_CORRIDOR


# -------------------------------------------------------------------- pomocne

static func _make_segment(id: int, kind: String, rect: Rect2i, depth: int) -> Dictionary:
	return {
		"id": id,
		"kind": kind,
		"rect": rect,
		"connections": [] as Array[int],
		"depth": depth,
		"tags": [] as Array[String],
	}


static func _connect(segments: Array[Dictionary], a: int, b: int) -> void:
	if not segments[a]["connections"].has(b):
		segments[a]["connections"].append(b)
	if not segments[b]["connections"].has(a):
		segments[b]["connections"].append(a)


static func _fallback(layout_seed: int, tier: int) -> Dictionary:
	var entrance := _make_segment(0, KIND_ENTRANCE, Rect2i(Vector2i.ZERO, SIZE_ENTRANCE), 0)
	var corridor := _make_segment(1, KIND_CORRIDOR, Rect2i(Vector2i(7, 1), Vector2i(8, CORRIDOR_WIDTH)), 1)
	var boss := _make_segment(2, KIND_BOSS, Rect2i(Vector2i(16, -6), Vector2i(BOSS_MIN, BOSS_MIN)), 2)
	var segments: Array[Dictionary] = [entrance, corridor, boss]
	_connect(segments, 0, 1)
	_connect(segments, 1, 2)
	return {
		"segments": segments, "spine_length": 3, "hidden_count": 0, "trap_slots": 0,
		"tier": tier, "seed": layout_seed, "budget": 3,
	}
