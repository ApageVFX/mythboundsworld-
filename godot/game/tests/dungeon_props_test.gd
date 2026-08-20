extends SceneTree

## Wykonczenie lochu: skrzynie, kosci i gruz.
##
## Najwazniejsze kontrakty: skrzynia na koncu KAZDEGO lochu (D-053), zaden
## props nie wisi poza podloga, wejscie zostaje czyste, a motyw realnie
## zmienia gestosc szczatkow.
##
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://tests/dungeon_props_test.gd

const Layout := preload("res://scripts/world/dungeon_layout.gd")
const Cells := preload("res://scripts/world/dungeon_cells.gd")
const Landmarks := preload("res://scripts/world/dungeon_landmarks.gd")
const Themes := preload("res://scripts/world/dungeon_themes.gd")
const Props := preload("res://scripts/world/dungeon_props.gd")

const SEEDS := 30
const TIERS := [1, 2, 3, 4]

var failures: Array[String] = []
var checked := 0
var chests_total := 0
var props_total := 0


func _initialize() -> void:
	for tier in TIERS:
		for i in range(SEEDS):
			var layout_seed: int = 400000 + i * 5381 + tier * 17
			_check(layout_seed, tier)

	_check_theme_density()
	_check_determinism()

	print("Skrzyn: %d, propsow dekoracyjnych: %d w %d lochach" % [chests_total, props_total, checked])

	# STRAZNIK CISZY. Bez tego test raportuje sukces nawet wtedy, gdy modul
	# w ogole sie nie skompilowal: kazde _check() przerywa sie na pierwszym
	# bledzie skryptu, do asercji nigdy nie dochodzi i lista bledow zostaje
	# pusta. Zdarzylo sie naprawde - "Skrzyn: 0 ... TEST_OK".
	if checked <= 0:
		_fail("straznik", "zaden loch nie zostal sprawdzony")
	if chests_total <= 0:
		_fail("straznik", "zero skrzyn we wszystkich lochach - modul nie zadzialal")
	if props_total <= 0:
		_fail("straznik", "zero propsow dekoracyjnych - modul nie zadzialal")

	if failures.is_empty():
		print("DUNGEON_PROPS_TEST_OK (%d lochow)" % checked)
		quit(0)
	else:
		for line in failures:
			print("FAIL: ", line)
		print("DUNGEON_PROPS_TEST_FAILED (%d bledow)" % failures.size())
		quit(1)


func _fail(context: String, message: String) -> void:
	if failures.size() < 25:
		failures.append("%s - %s" % [context, message])


func _check(layout_seed: int, tier: int) -> void:
	checked += 1
	var ctx := "seed=%d tier=%d" % [layout_seed, tier]
	var layout := Layout.generate(layout_seed, tier)
	var data := Cells.from_layout(layout)
	var cells: Dictionary = data["cells"]
	Landmarks.apply(layout, cells)
	var theme: Dictionary = Themes.pick(layout_seed, "")
	var props := Props.place(layout, cells, str(theme["id"]), 0.0)

	var chests: Array = props["chests"]
	var bones: Array = props["bones"]
	var debris: Array = props["debris"]
	chests_total += chests.size()
	props_total += bones.size() + debris.size()

	# 1. D-053: skrzynia na koncu kazdego lochu. Sala bossa istnieje zawsze,
	#    wiec zero skrzyn oznacza zepsuty kontrakt nagrody.
	if chests.is_empty():
		_fail(ctx, "loch bez ani jednej skrzyni")

	# 2. Liczba skrzyn = sala bossa + ukryte pokoje.
	var expected := 0
	var segments: Array = layout["segments"]
	for segment in segments:
		if segment["kind"] == Layout.KIND_BOSS or segment["kind"] == Layout.KIND_HIDDEN:
			expected += 1
	if chests.size() > expected:
		_fail(ctx, "skrzyn %d, a nagradzanych komnat %d" % [chests.size(), expected])

	# 3. Zaden props nie moze wisiec poza podloga. Grupy skladamy w jedna
	#    typowana liste - iterowanie po literale tablic daje Varianty.
	var all_props: Array = []
	all_props.append_array(chests)
	all_props.append_array(bones)
	all_props.append_array(debris)
	for transform_variant in all_props:
		var origin: Vector3 = (transform_variant as Transform3D).origin
		var cell := Vector2i(roundi(origin.x), roundi(origin.z))
		if not cells.has(cell):
			_fail(ctx, "props poza podloga w %s" % cell)
			break

	# 4. Wejscie zostaje czyste - to pierwsze wrazenie i punkt powrotu.
	for segment in segments:
		if segment["kind"] != Layout.KIND_ENTRANCE:
			continue
		var rect: Rect2i = segment["rect"]
		for transform_variant in all_props:
			var origin: Vector3 = (transform_variant as Transform3D).origin
			if rect.has_point(Vector2i(roundi(origin.x), roundi(origin.z))):
				_fail(ctx, "props postawiony w wejsciu")
				break

	# 5. Wykonczenie nie moze urosnac do drugiego lochu - to nadal detal.
	if bones.size() + debris.size() > 220:
		_fail(ctx, "za duzo propsow: %d" % [bones.size() + debris.size()])


## Motyw ma realnie zmieniac gestosc szczatkow, inaczej tabela jest martwa.
func _check_theme_density() -> void:
	var layout := Layout.generate(123456, 4)
	var ossuary_bones := 0
	var flooded_bones := 0
	for i in range(12):
		var seeded := Layout.generate(123456 + i * 71, 4)
		var a := Cells.from_layout(seeded)
		var b := Cells.from_layout(seeded)
		ossuary_bones += (Props.place(seeded, a["cells"], "ossuary", 0.0)["bones"] as Array).size()
		flooded_bones += (Props.place(seeded, b["cells"], "flooded", 0.0)["bones"] as Array).size()
	if ossuary_bones <= flooded_bones:
		_fail("gestosc", "kostnica ma %d kosci, zalane lochy %d - motyw nic nie zmienia"
			% [ossuary_bones, flooded_bones])
	if layout.is_empty():
		_fail("gestosc", "generator nie oddal ukladu kontrolnego")


## Ten sam seed musi dac to samo wykonczenie - inaczej skrzynia wedruje po
## komnacie przy kazdym wejsciu do lochu.
func _check_determinism() -> void:
	for tier in TIERS:
		var layout := Layout.generate(8888, tier)
		var first := Cells.from_layout(layout)
		var second := Cells.from_layout(layout)
		Landmarks.apply(layout, first["cells"])
		Landmarks.apply(layout, second["cells"])
		var a := Props.place(layout, first["cells"], "quarry", 0.0)
		var b := Props.place(layout, second["cells"], "quarry", 0.0)
		for key in ["chests", "bones", "debris"]:
			var left: Array = a[key]
			var right: Array = b[key]
			if left.size() != right.size():
				_fail("determinizm tier=%d" % tier, "%s: %d vs %d" % [key, left.size(), right.size()])
				continue
			for i in range(left.size()):
				if not (left[i] as Transform3D).origin.is_equal_approx((right[i] as Transform3D).origin):
					_fail("determinizm tier=%d" % tier, "%s: props %d w innym miejscu" % [key, i])
					break
