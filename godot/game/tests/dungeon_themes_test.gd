extends SceneTree

## Motywy lochow: czy paleta faktycznie rozniczkuje lochy, jest deterministyczna
## i nie wypada poza istniejace rodziny materialow.
##
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://tests/dungeon_themes_test.gd

const Themes := preload("res://scripts/world/dungeon_themes.gd")
const VoxelMaterials := preload("res://scripts/materials/voxel_material_library.gd")

## Piec rodzin, ktore biblioteka materialow faktycznie zna.
const FAMILIES := ["stone", "ore", "wood", "fabric", "grass"]
const SURFACES := ["floor", "ceiling", "wall", "ember"]

var failures: Array[String] = []


func _initialize() -> void:
	_check_definitions()
	_check_determinism()
	_check_spread()
	_check_biome_pools()
	_check_materials_build()

	# STRAZNIK CISZY - patrz dungeon_props_test.
	if Themes.THEMES.size() <= 0:
		_fail("straznik: katalog motywow jest pusty - modul nie zadzialal")
	if failures.is_empty():
		print("DUNGEON_THEMES_TEST_OK (%d motywow)" % Themes.THEMES.size())
		quit(0)
	else:
		for line in failures:
			print("FAIL: ", line)
		print("DUNGEON_THEMES_TEST_FAILED (%d bledow)" % failures.size())
		quit(1)


func _fail(message: String) -> void:
	if failures.size() < 25:
		failures.append(message)


## Kazdy motyw musi opisywac wszystkie cztery powierzchnie znanymi rodzinami
## i poprawnymi kolorami - inaczej builder dostanie material zastepczy.
func _check_definitions() -> void:
	if Themes.THEMES.size() < 4:
		_fail("za malo motywow, roznorodnosc nie zadziala: %d" % Themes.THEMES.size())
	for theme_id in Themes.THEMES:
		var theme: Dictionary = Themes.THEMES[theme_id]
		if not theme.has("name") or str(theme["name"]).is_empty():
			_fail("motyw %s bez czytelnej nazwy" % theme_id)
		for key in SURFACES:
			if not theme.has(key):
				_fail("motyw %s nie opisuje powierzchni %s" % [theme_id, key])
				continue
			var surface: Dictionary = theme[key]
			var family := str(surface.get("family", ""))
			if not FAMILIES.has(family):
				_fail("motyw %s: powierzchnia %s uzywa nieznanej rodziny '%s'" % [theme_id, key, family])
			var raw := str(surface.get("color", ""))
			if not raw.begins_with("#") or raw.length() != 7:
				_fail("motyw %s: powierzchnia %s ma podejrzany kolor '%s'" % [theme_id, key, raw])

	# Motyw domyslny musi istniec, bo jest awaryjnym wyjsciem calego modulu.
	if not Themes.THEMES.has(Themes.DEFAULT_THEME):
		_fail("motyw domyslny %s nie istnieje" % Themes.DEFAULT_THEME)


## Ten sam seed musi dac ten sam motyw - inaczej zapis nie odtworzy miejsca,
## ktore gracz zapamietal jako "ten zalany loch".
func _check_determinism() -> void:
	for i in range(120):
		var layout_seed := 300000 + i * 977
		var first: Dictionary = Themes.pick(layout_seed, "")
		var second: Dictionary = Themes.pick(layout_seed, "")
		if first["id"] != second["id"]:
			_fail("seed %d dal dwa rozne motywy: %s vs %s" % [layout_seed, first["id"], second["id"]])
			return
	# Motyw nie moze zalezec od biomu tam, gdzie biom go nie zaweza.
	var unknown_biome: Dictionary = Themes.pick(4242, "biom_ktorego_nie_ma")
	if not Themes.THEMES.has(unknown_biome["id"]):
		_fail("nieznany biom dal nieistniejacy motyw: %s" % unknown_biome["id"])


## Rozne seedy maja realnie rozrzucac motywy. Jeden motyw na wszystko oznacza,
## ze cala ta os roznorodnosci nic nie daje.
func _check_spread() -> void:
	var seen := {}
	for i in range(400):
		var theme: Dictionary = Themes.pick(700000 + i * 313, "")
		seen[theme["id"]] = int(seen.get(theme["id"], 0)) + 1
	if seen.size() < Themes.THEMES.size():
		_fail("400 seedow pokrylo tylko %d z %d motywow" % [seen.size(), Themes.THEMES.size()])
	# Zaden motyw nie powinien zjadac wiecej niz polowy lochow.
	for theme_id in seen:
		if int(seen[theme_id]) > 200:
			_fail("motyw %s dominuje: %d na 400" % [theme_id, seen[theme_id]])


## Biom zaweza pule, ale nigdy do zera i nigdy do motywu spoza katalogu.
func _check_biome_pools() -> void:
	for biome_id in Themes.BIOME_THEMES:
		var pool: Array = Themes.allowed_for(biome_id)
		if pool.is_empty():
			_fail("biom %s ma pusta pule motywow" % biome_id)
			continue
		for theme_id in pool:
			if not Themes.THEMES.has(theme_id):
				_fail("biom %s wskazuje nieistniejacy motyw %s" % [biome_id, theme_id])
		# Loch z tego biomu zawsze wpada w jego pule.
		for i in range(40):
			var theme: Dictionary = Themes.pick(900000 + i * 131, biome_id)
			if not pool.has(theme["id"]):
				_fail("biom %s wylosowal motyw spoza puli: %s" % [biome_id, theme["id"]])
				break


## Kazda powierzchnia kazdego motywu musi dac sie zbudowac jako realny material.
func _check_materials_build() -> void:
	for theme_id in Themes.THEMES:
		var theme: Dictionary = Themes.resolve(theme_id)
		for key in SURFACES:
			var surface: Dictionary = Themes.surface(theme, key)
			var material := VoxelMaterials.create_material(
				str(surface["family"]), Color(str(surface["color"])), 8)
			if material == null:
				_fail("motyw %s: powierzchnia %s nie zbudowala materialu" % [theme_id, key])
			elif material.albedo_texture == null:
				_fail("motyw %s: powierzchnia %s bez tekstury" % [theme_id, key])
