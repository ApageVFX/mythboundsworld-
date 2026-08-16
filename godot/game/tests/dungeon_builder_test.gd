extends SceneTree

## Test lochu: czy jest ZAMKNIETY (sciany + sufit), PODZIEMNY i 2x wiekszy.
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://tests/dungeon_builder_test.gd

const Dungeon := preload("res://scripts/world/zapomniany_gaj_builder.gd")

var failures: Array[String] = []


func _initialize() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var d: Node3D = Dungeon.build(root, 200731)

	_test_enclosed(d)
	_test_underground(d)
	_test_size(d)
	_test_contract(d)
	_test_determinism(root)

	if failures.is_empty():
		print("DUNGEON_BUILDER_TEST_OK")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: %s" % f)
		printerr("Niepowodzen: %d" % failures.size())
		quit(1)


## Loch nie moze byc otwarty. Poprzednia wersja byla sama posadzka pod niebem.
func _test_enclosed(d: Node3D) -> void:
	var ceilings := int(d.get_meta("ceiling_instance_count", 0))
	var walls := int(d.get_meta("wall_instance_count", 0))
	var floors := int(d.get_meta("floor_instance_count", 0))
	_check(ceilings > 0, "loch ma sufit (%d plyt)" % ceilings)
	_check(walls > 0, "loch ma sciany (%d bryl)" % walls)
	# Sufit musi przykrywac KAZDA komorke podlogi, nie tylko czesc.
	_check(ceilings == floors,
		"sufit przykrywa cala podloge (%d sufit / %d podloga)" % [ceilings, floors])
	_check(d.get_node_or_null("CeilingSlabs") != null, "grupa CeilingSlabs istnieje")
	_check(d.get_node_or_null("Walls") != null, "grupa Walls istnieje")
	# Skorupa musi miec kolizje - inaczej gracz przejdzie przez sciane.
	var shell := d.get_node_or_null("DungeonShellCollision")
	_check(shell != null and shell.get_child_count() > 0,
		"skorupa ma kolizje (%d ksztaltow)" % (shell.get_child_count() if shell else 0))


## Loch to jedyna struktura, ktora moze schodzic pod ziemie.
func _test_underground(d: Node3D) -> void:
	_check(bool(d.get_meta("is_underground", false)), "loch jest oznaczony jako podziemny")
	var depth := float(d.get_meta("floor_depth", 0.0))
	_check(depth < -5.0, "posadzka lezy pod ziemia (%.1f m)" % depth)

	# Boss stoi na posadzce, a wejscie na powierzchni - inaczej rampa donikad.
	var boss := d.get_node_or_null("BossSpawn") as Marker3D
	var entrance := d.get_node_or_null("EntranceMarker") as Marker3D
	_check(boss != null and entrance != null, "sa markery bossa i wejscia")
	if boss != null and entrance != null:
		_check(boss.position.y < -5.0, "boss jest pod ziemia (%.1f m)" % boss.position.y)
		_check(absf(entrance.position.y) < 1.0,
			"wejscie jest na powierzchni (%.1f m)" % entrance.position.y)
		_check(d.get_node_or_null("EntranceRamp") != null,
			"jest rampa laczaca wejscie z posadzka")


## Uklad v2 ma byc dwa razy wiekszy liniowo niz v1 (arena 13x13 -> 27x26).
func _test_size(d: Node3D) -> void:
	_check(int(d.get_meta("layout_version", 0)) == 2, "wersja ukladu to 2")
	var cells := int(d.get_meta("interior_cell_count", 0))
	# v1 mial ~169 komorek areny + ~85 korytarza = okolo 254.
	_check(cells > 254 * 3,
		"wnetrze jest wielokrotnie wieksze niz v1 (%d komorek)" % cells)
	_check(Dungeon.ARENA_HALF * 2 + 1 >= 26,
		"arena ma co najmniej 26 m szerokosci (%d)" % (Dungeon.ARENA_HALF * 2 + 1))
	_check(Dungeon.CORRIDOR_END >= 30,
		"korytarz ma co najmniej 30 m (%d)" % Dungeon.CORRIDOR_END)


## Kontrakt z game.gd nie moze sie zmienic.
func _test_contract(d: Node3D) -> void:
	_check(d.name == "ZapomnianyGajDungeon", "nazwa wezla bez zmian")
	for node_name in ["EntranceMarker", "BossSpawn", "DiscoveryArea",
			"FloorTiles", "RuinsStone", "MossAccents"]:
		_check(d.get_node_or_null(node_name) != null, "wezel '%s' istnieje" % node_name)
	var area := d.get_node_or_null("DiscoveryArea") as Area3D
	_check(area != null and str(area.get_meta("location_id", "")) == "zapomniany_gaj",
		"DiscoveryArea ma location_id")
	for key in ["dungeon_id", "dungeon_name", "layout_version", "seed",
			"draw_group_count", "collision_shape_count", "layout_fingerprint"]:
		_check(d.has_meta(key), "metadana '%s' istnieje" % key)


func _test_determinism(root: Node3D) -> void:
	var a: Node3D = Dungeon.build(root, 4242)
	var b: Node3D = Dungeon.build(root, 4242)
	var c: Node3D = Dungeon.build(root, 9999)
	_check(str(a.get_meta("layout_fingerprint")) == str(b.get_meta("layout_fingerprint")),
		"ten sam seed daje ten sam loch")
	_check(str(a.get_meta("layout_fingerprint")) != str(c.get_meta("layout_fingerprint")),
		"inny seed zmienia detale")
	# Uklad scian NIE moze zalezec od ziarna - inaczej kolizje rozjezdzaja sie
	# z geometria przy kazdym wczytaniu.
	_check(int(a.get_meta("wall_instance_count")) == int(c.get_meta("wall_instance_count")),
		"ziarno nie rusza ukladu scian")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok  %s" % label)
	else:
		failures.append(label)
