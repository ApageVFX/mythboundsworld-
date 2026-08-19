extends RefCounted

## Motywy lochow: paleta i rodziny materialow per loch.
##
## To jest os "motyw i paleta" z docs/DUNGEON_GENERATOR_041.md sekcja 7a -
## wedlug tabeli w kontrakcie NAJMOCNIEJ wplywa na wrazenie "to juz widzialem".
## Gracz nie pamieta grafu ani liczby korytarzy; pamieta, ze jeden loch byl
## kostny i suchy, a drugi zalany i zielony.
##
## Zero nowych modeli. Motyw zmienia wylacznie kolory i rodzine materialu
## (jedna z pieciu istniejacych: stone, ore, wood, fabric, grass), wiec
## dziala od razu na kazdej geometrii, ktora generator juz produkuje.
##
## Wybor jest DETERMINISTYCZNY z layout_seed, wiec ten sam loch zawsze ma ten
## sam motyw - inaczej zapis nie odtwarzalby miejsca, ktore gracz zapamietal.

const Rng := preload("res://scripts/world/dungeon_rng.gd")

## Kazdy motyw opisuje cztery powierzchnie, ktore builder faktycznie rysuje.
## `family` wskazuje teksture proceduralna, `color` ja przebarwia.
const THEMES := {
	"quarry": {
		"name": "Kamieniolom",
		"floor": {"family": "stone", "color": "#817d76"},
		"ceiling": {"family": "stone", "color": "#595a5d"},
		"wall": {"family": "stone", "color": "#6c6965"},
		"ember": {"family": "ore", "color": "#f5a442"},
	},
	"ossuary": {
		"name": "Kostnica",
		"floor": {"family": "stone", "color": "#a09a86"},
		"ceiling": {"family": "stone", "color": "#6b6559"},
		"wall": {"family": "fabric", "color": "#8d8674"},
		"ember": {"family": "ore", "color": "#ffe1a8"},
	},
	"flooded": {
		"name": "Zalane lochy",
		"floor": {"family": "stone", "color": "#4d6d72"},
		"ceiling": {"family": "stone", "color": "#33474d"},
		"wall": {"family": "stone", "color": "#415a60"},
		"ember": {"family": "ore", "color": "#7fd8e8"},
	},
	"overgrown": {
		"name": "Zarosniete korytarze",
		"floor": {"family": "grass", "color": "#5d7a4d"},
		"ceiling": {"family": "stone", "color": "#44503f"},
		"wall": {"family": "stone", "color": "#5b6a51"},
		"ember": {"family": "ore", "color": "#b7f07a"},
	},
	"emberforge": {
		"name": "Zarzewie",
		"floor": {"family": "stone", "color": "#6e4f45"},
		"ceiling": {"family": "stone", "color": "#43302c"},
		"wall": {"family": "ore", "color": "#7d5346"},
		"ember": {"family": "ore", "color": "#ff8a4a"},
	},
	"timbered": {
		"name": "Szalowane sztolnie",
		"floor": {"family": "wood", "color": "#7a6144"},
		"ceiling": {"family": "wood", "color": "#4e3e2c"},
		"wall": {"family": "stone", "color": "#6a6152"},
		"ember": {"family": "ore", "color": "#ffc46b"},
	},
}

## Ktore motywy pasuja do ktorego biomu. Biom zawezajacy pule to sposob na to,
## zeby loch nadal nalezal do swojej krainy - w laki nie wstawiamy zarzewia.
## Biom spoza tabeli dostaje pelna pule zamiast bledu.
const BIOME_THEMES := {
	"zielone_laki": ["quarry", "overgrown", "flooded", "timbered"],
	"purrian_meadow": ["quarry", "overgrown", "ossuary", "timbered"],
}

const DEFAULT_THEME := "quarry"


## Deterministyczny wybor motywu dla lochu.
## `biome_id` moze byc pusty - wtedy losujemy z pelnej puli.
static func pick(layout_seed: int, biome_id: String = "") -> Dictionary:
	var pool := allowed_for(biome_id)
	if pool.is_empty():
		return resolve(DEFAULT_THEME)
	# Sol 613 oddziela ten losowy strumien od ukladu i landmarkow, wiec zmiana
	# motywu nie przestawia korytarzy i odwrotnie.
	var rng := Rng.state(layout_seed, 613)
	var id: String = pool[Rng.range_int(rng, 0, pool.size() - 1)]
	return resolve(id)


static func allowed_for(biome_id: String) -> Array:
	if biome_id != "" and BIOME_THEMES.has(biome_id):
		return (BIOME_THEMES[biome_id] as Array).duplicate()
	return THEMES.keys()


## Zwraca komplet z dopisanym `id` i `name`, gotowy dla buildera.
static func resolve(theme_id: String) -> Dictionary:
	var id := theme_id if THEMES.has(theme_id) else DEFAULT_THEME
	var theme: Dictionary = (THEMES[id] as Dictionary).duplicate(true)
	theme["id"] = id
	return theme


## Pomocnik dla buildera: (rodzina, kolor) dla nazwanej powierzchni.
static func surface(theme: Dictionary, key: String) -> Dictionary:
	if theme.has(key):
		return theme[key]
	return (THEMES[DEFAULT_THEME] as Dictionary)[key]
