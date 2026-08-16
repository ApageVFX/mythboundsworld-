extends SceneTree

## Tlo menu glownego: czy sie buduje, czy cykl chodzi i czy nie zamraza startu.
##
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://tests/menu_sky_test.gd

const MenuSky := preload("res://scripts/ui/menu_sky.gd")

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var started := Time.get_ticks_msec()
	var sky = MenuSky.new()
	get_root().add_child(sky)
	await process_frame
	var build_ms := Time.get_ticks_msec() - started

	# Wypalanie tekstur nie moze zatrzymac wejscia do menu. Faktura trawy
	# przez set_pixel w petli trwala sekundy - stad ten prog.
	_check(build_ms < 400, "budowa tla ponizej 400 ms (bylo %d ms)" % build_ms)

	_check(sky.get_node_or_null("SkyPainter") != null, "warstwa nieba istnieje")
	_check(sky.get_node_or_null("GlowPainter") != null, "warstwa poswiaty istnieje")
	_check(sky.get_node_or_null("ScenePainter") != null, "warstwa sceny istnieje")
	_check(sky.layer == 0, "tlo siedzi pod interfejsem (layer 0)")

	var glow := sky.get_node("GlowPainter") as Node2D
	_check(glow.material is CanvasItemMaterial, "poswiata ma wlasny material")
	_check((glow.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
		"poswiata dodaje sie do nieba zamiast ja przykrywac")

	_check(sky._ridges.size() == 5, "piec grzbietow gor")
	_check(sky._clouds.size() == 28, "28 pasm chmur")
	_check(sky._stars.size() == 150, "150 gwiazd")

	# Paleta musi byc ciagla przez caly cykl - zadna pora nie moze dac czerni
	# ani wyskoczyc poza zakres.
	var dark_at := -1.0
	for i in range(200):
		sky.phase = float(i) / 200.0
		var p: Dictionary = sky._palette()
		var top: Color = p["top"]
		if top.r + top.g + top.b < 0.05:
			dark_at = sky.phase
		if p["stars"] < 0.0 or p["stars"] > 1.0:
			_fail("gwiazdy poza zakresem 0-1 przy fazie %.2f" % sky.phase)
	_check(dark_at < 0.0, "zadna pora dnia nie gasi nieba do czerni")

	# Dzien ma byc jasniejszy od nocy - inaczej klatki kluczowe sa pomylone.
	sky.phase = 0.0
	var day: Color = sky._palette()["top"]
	sky.phase = 0.84
	var night: Color = sky._palette()["top"]
	_check(day.get_luminance() > night.get_luminance() * 2.0, "dzien wyraznie jasniejszy od nocy")

	# Cykl: pelen obrot w CYCLE_SECONDS, faza zawsze w 0-1.
	sky.phase = 0.0
	for i in range(120):
		sky._process(1.0)
		if sky.phase < 0.0 or sky.phase >= 1.0:
			_fail("faza wyszla poza 0-1: %f" % sky.phase)
	var expected := 120.0 / MenuSky.CYCLE_SECONDS
	_check(absf(sky.phase - expected) < 0.001,
		"po 120 s faza wynosi %.3f (oczekiwano %.3f)" % [sky.phase, expected])

	# Ptaki maja sie pojawiac i znikac, a nie rosnac w nieskonczonosc.
	for i in range(400):
		sky._process(1.0)
	_check(sky._flocks.size() < 12, "stada ptakow nie kumuluja sie (%d)" % sky._flocks.size())

	sky.queue_free()
	await process_frame

	if failures.is_empty():
		print("MENU_SKY_TEST_OK")
		quit(0)
	else:
		for line in failures:
			print("FAIL: ", line)
		print("MENU_SKY_TEST_FAILED (%d)" % failures.size())
		quit(1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_fail(label)


func _fail(message: String) -> void:
	failures.append(message)
