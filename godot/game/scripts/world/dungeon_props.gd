extends RefCounted

## Wykonczenie lochu: skrzynie, kosci i gruz.
##
## To jest ta warstwa, o ktora prosil wlasciciel przy pierwszym opisie lochow -
## "jakies akcesoria, skrzynie w rogu, jakies szkielety, kosci, takie
## wykonczeniowki". Bez niej korytarze sa czyste jak nowe i martwe.
##
## Swiadome ograniczenie: propsy NIE usuwaja komorek podlogi i nie dostaja
## kolizji. Dzieki temu nie moga odciac trasy ani rozdac fizyce setek nowych
## ksztaltow - a to wlasnie kolizje, nie rysowanie, sa waskim gardlem tego
## lochu (260 ksztaltow przy limicie, 320 wezlow calego runtime).
## Skrzynie zwracaja osobno pozycje na markery, zeby interakcja mogla dojsc
## pozniej bez ruszania tego modulu.
##
## Zero nowych modeli: kazdy props to prostopadloscian w kolorze motywu,
## rysowany w jednej z trzech grup MultiMesh.

const Layout := preload("res://scripts/world/dungeon_layout.gd")
const Rng := preload("res://scripts/world/dungeon_rng.gd")

## Skala propsow w metrach. Celowo male - to detal przy scianie, nie mebel.
const CHEST_SIZE := Vector3(0.72, 0.52, 0.5)
const BONE_SIZE := Vector3(0.42, 0.12, 0.42)
const DEBRIS_SIZE := Vector3(0.36, 0.24, 0.36)

## Ile kosci i gruzu na komnate, w zaleznosci od motywu.
## Kostnica jest gesta od szczatkow, zarzewie od gruzu, zalane lochy puste.
const THEME_DRESSING := {
	"ossuary": {"bones": 5, "debris": 2},
	"emberforge": {"bones": 1, "debris": 5},
	"overgrown": {"bones": 2, "debris": 4},
	"flooded": {"bones": 1, "debris": 2},
	"timbered": {"bones": 1, "debris": 4},
	"quarry": {"bones": 2, "debris": 3},
}
const DEFAULT_DRESSING := {"bones": 2, "debris": 3}


## Zwraca { chests, bones, debris, chest_positions }.
## Trzy pierwsze to Array[Transform3D] dla grup MultiMesh, ostatnie to
## pozycje na markery skrzyn.
static func place(layout: Dictionary, cells: Dictionary, theme_id: String,
		floor_y: float) -> Dictionary:
	var chests: Array[Transform3D] = []
	var bones: Array[Transform3D] = []
	var debris: Array[Transform3D] = []
	var chest_positions: Array[Vector3] = []

	var segments: Array = layout.get("segments", [])
	if segments.is_empty() or cells.is_empty():
		return {"chests": chests, "bones": bones, "debris": debris,
			"chest_positions": chest_positions}

	# Sol 337 - wlasny strumien losowy, zeby dodanie propsow nie przestawilo
	# ani ukladu, ani landmarkow, ani motywu.
	var rng := Rng.state(int(layout.get("seed", 0)), 337)
	var dressing: Dictionary = THEME_DRESSING.get(theme_id, DEFAULT_DRESSING)

	for segment_variant in segments:
		var segment: Dictionary = segment_variant
		var kind := str(segment.get("kind", ""))
		# Wejscie zostawiamy czyste - to pierwsze wrazenie i punkt powrotu.
		if kind == Layout.KIND_ENTRANCE:
			continue
		var rect: Rect2i = segment.get("rect", Rect2i())

		# D-053: skrzynia na koncu kazdego lochu. Ukryte pokoje dostaja swoja
		# jako nagrode za znalezienie.
		if kind == Layout.KIND_BOSS or kind == Layout.KIND_HIDDEN:
			var spot := _corner_cell(cells, rect, rng)
			if not spot.is_empty():
				var cell: Vector2i = spot[0]
				var position := Vector3(float(cell.x), floor_y + CHEST_SIZE.y * 0.5, float(cell.y))
				chests.append(Transform3D(Basis.IDENTITY, position))
				chest_positions.append(position)

		if kind == Layout.KIND_CORRIDOR:
			# Korytarze dostaja tylko gruz przy scianach, zeby nie zaslaniac trasy.
			_scatter(debris, cells, rect, rng, 1, floor_y + DEBRIS_SIZE.y * 0.5, true)
			continue

		_scatter(bones, cells, rect, rng, int(dressing.get("bones", 2)),
			floor_y + BONE_SIZE.y * 0.5, false)
		_scatter(debris, cells, rect, rng, int(dressing.get("debris", 3)),
			floor_y + DEBRIS_SIZE.y * 0.5, true)

	return {"chests": chests, "bones": bones, "debris": debris,
		"chest_positions": chest_positions}


## Kolory propsow biora sie z motywu, zeby wykonczenie nalezalo do lochu,
## a nie wygladalo jak doklejone z innej gry.
static func colors(theme_id: String) -> Dictionary:
	match theme_id:
		"ossuary":
			return {"chest": "#8a7d63", "bone": "#e6dfc9", "debris": "#9a9384"}
		"flooded":
			return {"chest": "#4f6b6a", "bone": "#c9d4cf", "debris": "#4a5f63"}
		"overgrown":
			return {"chest": "#6b5c3a", "bone": "#d8d6bd", "debris": "#5c6b4c"}
		"emberforge":
			return {"chest": "#7b4f3a", "bone": "#d9c3ab", "debris": "#6b4a3d"}
		"timbered":
			return {"chest": "#8a6b45", "bone": "#ded6c0", "debris": "#6f5e46"}
	return {"chest": "#7d6647", "bone": "#ddd6c2", "debris": "#7c766c"}


## Rog komnaty, ktory faktycznie ma podloge.
##
## Same cztery naroza nie wystarcza: landmark `octagon_hall` zabudowuje
## WSZYSTKIE cztery, a `inner_sanctum` potrafi odgrodzic srodek. Bez cofania
## sie w glab komnaty loch tieru 4 potrafilby zostac bez skrzyni, czyli bez
## nagrody z D-053. Dlatego od kazdego naroza schodzimy po przekatnej do
## srodka, az trafimy na podloge.
static func _corner_cell(cells: Dictionary, rect: Rect2i, rng: Array) -> Array[Vector2i]:
	var inset := 1
	var far := rect.position + rect.size - Vector2i.ONE
	var corners := [
		{"at": Vector2i(rect.position.x + inset, rect.position.y + inset), "step": Vector2i(1, 1)},
		{"at": Vector2i(far.x - inset, rect.position.y + inset), "step": Vector2i(-1, 1)},
		{"at": Vector2i(rect.position.x + inset, far.y - inset), "step": Vector2i(1, -1)},
		{"at": Vector2i(far.x - inset, far.y - inset), "step": Vector2i(-1, -1)},
	]
	var depth := maxi(1, mini(rect.size.x, rect.size.y) / 2)
	var start := Rng.range_int(rng, 0, corners.size() - 1)
	for offset in range(corners.size()):
		var corner: Dictionary = corners[(start + offset) % corners.size()]
		var candidate: Vector2i = corner["at"]
		var step: Vector2i = corner["step"]
		for i in range(depth):
			if cells.has(candidate):
				return [candidate] as Array[Vector2i]
			candidate += step
	return [] as Array[Vector2i]


## Rozsypuje `count` propsow po komnacie. `near_wall` trzyma je przy krawedzi,
## zeby srodek pomieszczenia zostal wolny na walke.
static func _scatter(out: Array[Transform3D], cells: Dictionary, rect: Rect2i,
		rng: Array, count: int, y: float, near_wall: bool) -> void:
	if count <= 0 or rect.size.x < 3 or rect.size.y < 3:
		return
	var attempts := count * 4
	var placed := 0
	for attempt in range(attempts):
		if placed >= count:
			return
		var cell := Vector2i(
			Rng.range_int(rng, rect.position.x, rect.position.x + rect.size.x - 1),
			Rng.range_int(rng, rect.position.y, rect.position.y + rect.size.y - 1))
		if not cells.has(cell):
			continue
		if near_wall and not _touches_wall(cells, cell):
			continue
		# Lekkie przesuniecie w komorce, zeby rzad propsow nie wygladal jak siatka.
		var jitter_x := float(Rng.range_int(rng, -25, 25)) * 0.01
		var jitter_z := float(Rng.range_int(rng, -25, 25)) * 0.01
		out.append(Transform3D(Basis.IDENTITY,
			Vector3(float(cell.x) + jitter_x, y, float(cell.y) + jitter_z)))
		placed += 1


static func _touches_wall(cells: Dictionary, cell: Vector2i) -> bool:
	for dir in Rng.DIRS:
		if not cells.has(cell + dir):
			return true
	return false
