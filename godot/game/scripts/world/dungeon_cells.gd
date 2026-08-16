extends RefCounted

## Krok 2 bloku lochow: zamiana segmentow na komorki podlogi.
##
## To jest MOST. Wynik ma dokladnie ten sam ksztalt co `_layout_cells()`
## w zapomniany_gaj_builder.gd - slownik Vector2i -> true. Dzieki temu sciany,
## sufit i kolizje jada juz istniejaca, sprawdzona sciezka i nie da sie dodac
## sali, zapominajac o scianie.
##
## Dlaczego w ogole trzeba drazyc przejscia: generator ukladu zostawia miedzy
## prostokatami odstep jednej komorki (GAP), zeby sciany dwoch segmentow sie
## nie zlewaly. Ten odstep trzeba przebic w miejscu polaczenia - inaczej loch
## jest zbiorem szczelnych pudelek bez ani jednych drzwi.

const Layout := preload("res://scripts/world/dungeon_layout.gd")

## Szerokosc przejscia miedzy segmentami, w komorkach.
const DOORWAY_WIDTH := 3


## Zwraca { cells, doorways, bounds, cell_count }.
## cells    - Dictionary Vector2i -> true, gotowy dla buildera
## doorways - Array[Dictionary] { from, to, cells } dla luków i drzwi w kroku 3
static func from_layout(layout: Dictionary) -> Dictionary:
	var cells := {}
	var doorways: Array[Dictionary] = []
	if layout.is_empty() or not layout.has("segments"):
		return {"cells": cells, "doorways": doorways, "bounds": Rect2i(), "cell_count": 0}

	var segments: Array = layout["segments"]
	for segment in segments:
		_fill_rect(cells, segment["rect"])

	# Kazde polaczenie przebijamy raz. Pary trzymamy w slowniku, bo lista
	# sasiadow jest dwukierunkowa i inaczej drazylibysmy kazde przejscie dwa razy.
	var done := {}
	for segment in segments:
		var neighbours: Array = segment["connections"]
		for other_id in neighbours:
			var key := Vector2i(mini(segment["id"], other_id), maxi(segment["id"], other_id))
			if done.has(key):
				continue
			done[key] = true
			var passage := _carve(cells, segment["rect"], segments[other_id]["rect"])
			if not passage.is_empty():
				doorways.append({"from": segment["id"], "to": other_id, "cells": passage})

	return {
		"cells": cells,
		"doorways": doorways,
		"bounds": _bounds(cells),
		"cell_count": cells.size(),
	}


## Sprawdzenie przejezdnosci: czy z komorki startowej da sie dojsc wszedzie.
## Uzywane przez testy i przez krok 4, zanim postawi propsy blokujace.
static func layout_is_connected(cells: Dictionary, start: Vector2i) -> bool:
	return reachable(cells, start).size() == cells.size()


static func reachable(cells: Dictionary, start: Vector2i) -> Dictionary:
	var seen := {}
	if not cells.has(start):
		return seen
	var queue: Array[Vector2i] = [start]
	seen[start] = true
	var sides := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for side in sides:
			var next: Vector2i = current + side
			if cells.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen


## Dowolna komorka wejscia - punkt startowy dla kontroli przejezdnosci.
static func entrance_cell(layout: Dictionary) -> Vector2i:
	var segments: Array = layout.get("segments", [])
	for segment in segments:
		if segment["kind"] == Layout.KIND_ENTRANCE:
			var rect: Rect2i = segment["rect"]
			return rect.position + rect.size / 2
	return Vector2i.ZERO


# -------------------------------------------------------------------- wnetrze

static func _fill_rect(cells: Dictionary, rect: Rect2i) -> void:
	for x in range(rect.position.x, rect.position.x + rect.size.x):
		for z in range(rect.position.y, rect.position.y + rect.size.y):
			cells[Vector2i(x, z)] = true


## Drazy przejscie przez odstep miedzy dwoma prostokatami. Zwraca komorki
## przejscia albo pusta tablice, jesli prostokaty nie sasiaduja zadna sciana.
static func _carve(cells: Dictionary, a: Rect2i, b: Rect2i) -> Array[Vector2i]:
	var carved: Array[Vector2i] = []

	# Sasiedztwo w poziomie: jeden konczy sie tam, gdzie drugi zaczyna, z odstepem.
	var horizontal := _overlap(a.position.y, a.size.y, b.position.y, b.size.y)
	if horizontal.y > 0:
		var gap_from := 0
		var gap_to := 0
		if a.position.x + a.size.x <= b.position.x:
			gap_from = a.position.x + a.size.x
			gap_to = b.position.x
		elif b.position.x + b.size.x <= a.position.x:
			gap_from = b.position.x + b.size.x
			gap_to = a.position.x
		else:
			return carved
		var span := _door_span(horizontal)
		for x in range(gap_from, gap_to):
			for z in range(span.x, span.x + span.y):
				var cell := Vector2i(x, z)
				cells[cell] = true
				carved.append(cell)
		return carved

	# Sasiedztwo w pionie.
	var vertical := _overlap(a.position.x, a.size.x, b.position.x, b.size.x)
	if vertical.y > 0:
		var gap_from := 0
		var gap_to := 0
		if a.position.y + a.size.y <= b.position.y:
			gap_from = a.position.y + a.size.y
			gap_to = b.position.y
		elif b.position.y + b.size.y <= a.position.y:
			gap_from = b.position.y + b.size.y
			gap_to = a.position.y
		else:
			return carved
		var span := _door_span(vertical)
		for z in range(gap_from, gap_to):
			for x in range(span.x, span.x + span.y):
				var cell := Vector2i(x, z)
				cells[cell] = true
				carved.append(cell)
	return carved


## Zwraca (poczatek, dlugosc) wspolnej czesci dwoch odcinkow.
static func _overlap(a_start: int, a_size: int, b_start: int, b_size: int) -> Vector2i:
	var low := maxi(a_start, b_start)
	var high := mini(a_start + a_size, b_start + b_size)
	return Vector2i(low, maxi(0, high - low))


## Przejscie wysrodkowane we wspolnej scianie, ale nigdy szersze niz ona.
static func _door_span(overlap: Vector2i) -> Vector2i:
	var width := mini(DOORWAY_WIDTH, overlap.y)
	var start := overlap.x + (overlap.y - width) / 2
	return Vector2i(start, width)


static func _bounds(cells: Dictionary) -> Rect2i:
	if cells.is_empty():
		return Rect2i()
	var low := Vector2i(1 << 30, 1 << 30)
	var high := Vector2i(-(1 << 30), -(1 << 30))
	for key in cells:
		var cell: Vector2i = key
		low.x = mini(low.x, cell.x)
		low.y = mini(low.y, cell.y)
		high.x = maxi(high.x, cell.x)
		high.y = maxi(high.y, cell.y)
	return Rect2i(low, high - low + Vector2i.ONE)
