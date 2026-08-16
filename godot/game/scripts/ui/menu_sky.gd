extends CanvasLayer

## Animowane tlo menu glownego: dziesieciominutowy cykl dnia i nocy,
## dryfujace chmury i przelatujace stada ptakow.
##
## Dlaczego 2D, a nie diorama 3D: cala scena to gradient, kilka wielokatow
## i garstka sprite'ow. Na Intel UHD 620 kosztuje ulamek tego, co kosztowala
## obracana geometria z wlasnym swiatlem i mgla.
##
## Rzeczy statyczne (faktura trawy, poswiata, przyciemnienie pod panel) sa
## wypalane RAZ do tekstur. Inaczej faktura trawy to 190 draw_rect na klatke.

const CYCLE_SECONDS := 600.0   ## 5 min dzien -> noc, 5 min noc -> dzien
const HORIZON := 0.615         ## udzial nieba w wysokosci ekranu

## Klatki kluczowe palety - komplet kolorow na pore, wiec w nocy grzbiety
## robia sie granatowe, a nie tylko przyciemnione.
const KEYS := [
	{"p": 0.00, "top": "#3F74BE", "hor": "#C2DBEC", "glow": "#FFE8BA", "gi": 0.50, "ridge": "#2E4A3C", "grass": "#46774B", "deep": "#223328", "stars": 0.0},
	{"p": 0.38, "top": "#3A6DB4", "hor": "#D6DADC", "glow": "#FFDCA8", "gi": 0.56, "ridge": "#30463B", "grass": "#48754A", "deep": "#233126", "stars": 0.0},
	{"p": 0.47, "top": "#2F63A8", "hor": "#F2CFA4", "glow": "#FFC478", "gi": 0.74, "ridge": "#33423A", "grass": "#4A6F45", "deep": "#242C22", "stars": 0.0},
	{"p": 0.55, "top": "#1B2E5C", "hor": "#C99AA8", "glow": "#E68C82", "gi": 0.64, "ridge": "#242E3E", "grass": "#2E463E", "deep": "#161E24", "stars": 0.28},
	{"p": 0.68, "top": "#0B122C", "hor": "#353F62", "glow": "#788CC8", "gi": 0.30, "ridge": "#182131", "grass": "#1B2A2A", "deep": "#10181A", "stars": 1.0},
	{"p": 0.84, "top": "#080E22", "hor": "#222C4A", "glow": "#6E82BE", "gi": 0.24, "ridge": "#161E2E", "grass": "#182624", "deep": "#0E1618", "stars": 1.0},
	{"p": 0.94, "top": "#1B2E5C", "hor": "#C09AAE", "glow": "#E09692", "gi": 0.58, "ridge": "#25303E", "grass": "#2C443C", "deep": "#161E22", "stars": 0.30},
	{"p": 1.00, "top": "#3F74BE", "hor": "#C2DBEC", "glow": "#FFE8BA", "gi": 0.50, "ridge": "#2E4A3C", "grass": "#46774B", "deep": "#223328", "stars": 0.0},
]

const RIDGE_SPECS := [
	{"y": -150.0, "amp": 30, "step": 64, "fade": 0.84, "seed": 11},
	{"y": -108.0, "amp": 26, "step": 50, "fade": 0.68, "seed": 22},
	{"y": -68.0, "amp": 22, "step": 40, "fade": 0.50, "seed": 33},
	{"y": -32.0, "amp": 18, "step": 30, "fade": 0.32, "seed": 44},
	{"y": 2.0, "amp": 14, "step": 24, "fade": 0.16, "seed": 55},
]
const GROUND_BANDS := [[26.0, 0.0], [104.0, 0.18], [210.0, 0.42], [320.0, 0.66]]

var phase := 0.0
var _size := Vector2(1280, 720)
var _horizon := 443.0
var _ridges: Array = []          ## [{ pts: PackedVector2Array, fade, y }]
var _clouds: Array = []
var _stars: Array = []
var _flocks: Array = []
var _next_flock := 3.0
var _glow_tex: ImageTexture
var _tuft_tex: ImageTexture
var _shade_tex: ImageTexture
var _sky: Node2D
var _glow: Node2D
var _scene: Node2D


func _ready() -> void:
	layer = 0
	_sky = _painter("SkyPainter", _draw_sky)
	_glow = _painter("GlowPainter", _draw_glow)
	# Poswiata slonca dodaje sie do nieba zamiast je przykrywac - tak samo
	# jak w projekcie graficznym, gdzie blask byl sumowany na pikselach.
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = additive
	_scene = _painter("ScenePainter", _draw_scene)
	_rebuild(get_viewport().get_visible_rect().size)
	get_viewport().size_changed.connect(_on_resized)


func _painter(node_name: String, handler: Callable) -> Node2D:
	var node := Node2D.new()
	node.name = node_name
	node.draw.connect(handler.bind(node))
	add_child(node)
	return node


func _process(delta: float) -> void:
	phase = fposmod(phase + delta / CYCLE_SECONDS, 1.0)
	for cloud in _clouds:
		cloud.x -= cloud.speed * delta
		if cloud.x + cloud.width < -80.0:
			cloud.x = _size.x + 80.0 + randf() * 260.0
	_next_flock -= delta
	if _next_flock <= 0.0:
		_spawn_flock()
		_next_flock = 14.0 + randf() * 26.0
	var survivors := []
	for flock in _flocks:
		flock.x += flock.speed * flock.dir * delta
		flock.beat += delta * 7.0
		if flock.x > -170.0 and flock.x < _size.x + 170.0:
			survivors.append(flock)
	_flocks = survivors
	_sky.queue_redraw()
	_glow.queue_redraw()
	_scene.queue_redraw()


func _on_resized() -> void:
	_rebuild(get_viewport().get_visible_rect().size)

# ------------------------------------------------------------- generowanie

func _rebuild(size: Vector2) -> void:
	_size = size
	_horizon = size.y * HORIZON
	var rng := RandomNumberGenerator.new()

	_ridges.clear()
	for spec in RIDGE_SPECS:
		rng.seed = spec["seed"]
		var pts := PackedVector2Array([Vector2(0.0, size.y)])
		var base: float = _horizon + spec["y"]
		var height := base
		var x := 0.0
		var amp: float = spec["amp"]
		var step: float = spec["step"]
		while x < size.x + step:
			height += (1.0 if rng.randf() < 0.5 else -1.0) * rng.randi_range(0, int(amp))
			height = clampf(height, base - amp * 3.0, base + amp * 2.0)
			pts.append(Vector2(x, height))
			pts.append(Vector2(x + step, height))
			x += step
		pts.append(Vector2(size.x, size.y))
		_ridges.append({"pts": pts, "fade": spec["fade"], "y": base})

	rng.seed = 3
	_clouds.clear()
	for i in range(28):
		_clouds.append({
			"x": rng.randf() * size.x * 1.5 - 300.0,
			"y": pow(rng.randf(), 1.7) * _horizon * 0.92,
			"width": 260.0 + rng.randf() * 640.0,
			"height": 6.0 + rng.randf() * 15.0,
			"alpha": 0.06 + rng.randf() * 0.13,
			"speed": 1.2 + rng.randf() * 3.4,
		})

	rng.seed = 7
	_stars.clear()
	for i in range(150):
		_stars.append(Vector3(rng.randf() * size.x, rng.randf() * _horizon * 0.88, rng.randf() * 1.7 + 0.4))

	_glow_tex = _make_glow()
	_tuft_tex = _make_tufts(size)
	_shade_tex = _make_shade(size)


## Poswiata jako jedna tekstura - inaczej kazda klatka rysowalaby setki kregow.
## 128 px wystarcza, bo i tak rozciagamy ja na 600 px rozmytej plamy.
func _make_glow() -> ImageTexture:
	var side := 128
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var mid := side * 0.5
	for y in range(side):
		for x in range(side):
			var dist := Vector2(x - mid, y - mid).length() / mid
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(clampf(1.0 - dist, 0.0, 1.0), 2.3)))
	return ImageTexture.create_from_image(image)


## Faktura trawy wypalona raz. Kolor bierzemy potem przez modulate.
## fill_rect zamiast set_pixel w petli: 190 smug po ~500x9 px to prawie milion
## pikseli, a set_pixel z GDScriptu zamrozilby wejscie do menu na sekundy.
func _make_tufts(size: Vector2) -> ImageTexture:
	var w := int(max(2.0, size.x))
	var h := int(max(2.0, size.y - _horizon))
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(190):
		var yy := int(pow(rng.randf(), 1.5) * h)
		var hh := rng.randi_range(3, 9)
		var xx := int(rng.randf() * w * 1.2) - 160
		var ww := rng.randi_range(140, 520)
		var rect := Rect2i(maxi(0, xx), yy, mini(ww, w - maxi(0, xx)), mini(hh, h - yy))
		if rect.size.x <= 0 or rect.size.y <= 0:
			continue
		image.fill_rect(rect, Color(1, 1, 1, 1) if rng.randf() < 0.5 else Color(0, 0, 0, 1))
	return ImageTexture.create_from_image(image)


## Przyciemnienie lewej kolumny pod panel menu (72-462 px przy bazie 1280).
func _make_shade(size: Vector2) -> ImageTexture:
	var w := int(max(2.0, size.x * 0.56))
	var image := Image.create(w, 2, false, Image.FORMAT_RGBA8)
	for x in range(w):
		var a := 0.80 * pow(1.0 - float(x) / float(w), 1.15)
		image.set_pixel(x, 0, Color(0.031, 0.063, 0.086, a))
		image.set_pixel(x, 1, Color(0.031, 0.063, 0.086, a))
	return ImageTexture.create_from_image(image)


func _spawn_flock() -> void:
	var count := randi_range(3, 7)
	var dir := 1.0 if randf() < 0.5 else -1.0
	var members := []
	for i in range(count):
		members.append(Vector2(-i * 22.0 * dir + randf_range(-5.0, 5.0), i * 9.0 + randf_range(-6.0, 6.0)))
	_flocks.append({
		"x": -90.0 if dir > 0.0 else _size.x + 90.0,
		"y": 55.0 + randf() * _horizon * 0.5,
		"dir": dir, "speed": 26.0 + randf() * 22.0, "beat": 0.0, "members": members,
	})

# ------------------------------------------------------------------ paleta

func _palette() -> Dictionary:
	var i := 0
	while i < KEYS.size() - 2 and phase > float(KEYS[i + 1]["p"]):
		i += 1
	var a: Dictionary = KEYS[i]
	var b: Dictionary = KEYS[i + 1]
	var span: float = float(b["p"]) - float(a["p"])
	var u := 0.0 if span <= 0.0 else (phase - float(a["p"])) / span
	return {
		"top": Color(a["top"]).lerp(Color(b["top"]), u),
		"hor": Color(a["hor"]).lerp(Color(b["hor"]), u),
		"glow": Color(a["glow"]).lerp(Color(b["glow"]), u),
		"gi": lerpf(a["gi"], b["gi"], u),
		"ridge": Color(a["ridge"]).lerp(Color(b["ridge"]), u),
		"grass": Color(a["grass"]).lerp(Color(b["grass"]), u),
		"deep": Color(a["deep"]).lerp(Color(b["deep"]), u),
		"stars": lerpf(a["stars"], b["stars"], u),
	}


func _body_position(angle: float) -> Vector2:
	return Vector2(_size.x * 0.5 + cos(angle) * _size.x * 0.40,
		_horizon * 0.95 + sin(angle) * _horizon * 0.84)

# --------------------------------------------------------------- rysowanie

func _draw_sky(node: Node2D) -> void:
	var p := _palette()
	# Gradient w pasach - wykladnik 1.5 daje glebie, ktorej liniowy nie ma.
	var bands := 48
	for i in range(bands):
		var u := float(i) / float(bands)
		var y := u * _horizon
		node.draw_rect(Rect2(0.0, y, _size.x, _horizon / bands + 1.0),
			p["top"].lerp(p["hor"], pow(u, 1.5)))
	if p["stars"] > 0.01:
		for star in _stars:
			var twinkle := 0.65 + 0.35 * sin(phase * 900.0 + star.x * 0.05)
			node.draw_rect(Rect2(star.x, star.y, star.z, star.z),
				Color(0.86, 0.91, 1.0, p["stars"] * twinkle * 0.7))


func _draw_glow(node: Node2D) -> void:
	var p := _palette()
	var angle := phase * TAU - PI * 0.5
	for body in [{"a": angle, "c": p["glow"], "i": float(p["gi"])},
			{"a": angle + PI, "c": Color("#788CC8"), "i": 0.30}]:
		var pos: Vector2 = _body_position(body["a"])
		if pos.y > _horizon + 50.0:
			continue
		var radius := 300.0
		var tint: Color = body["c"]
		tint.a = clampf(float(body["i"]) * 0.95, 0.0, 1.0)
		node.draw_texture_rect(_glow_tex,
			Rect2(pos - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0)), false, tint)


func _draw_scene(node: Node2D) -> void:
	var p := _palette()
	var angle := phase * TAU - PI * 0.5

	for body in [{"a": angle, "c": Color("#FFF6E6"), "r": 23.0},
			{"a": angle + PI, "c": Color("#A8C4E8"), "r": 17.0}]:
		var pos: Vector2 = _body_position(body["a"])
		if pos.y <= _horizon + 50.0:
			node.draw_circle(pos, float(body["r"]), body["c"])

	for cloud in _clouds:
		var tint: Color = p["hor"]
		tint.a = cloud.alpha
		node.draw_rect(Rect2(cloud.x, cloud.y, cloud.width, cloud.height), tint)
		node.draw_rect(Rect2(cloud.x + cloud.width * 0.22, cloud.y - cloud.height * 0.8,
			cloud.width * 0.5, cloud.height * 0.85), tint)

	for ridge in _ridges:
		node.draw_colored_polygon(ridge["pts"], p["ridge"].lerp(p["hor"], ridge["fade"]))
		var mist: Color = p["hor"]
		mist.a = 0.21
		node.draw_rect(Rect2(0.0, ridge["y"] - 9.0, _size.x, 80.0), mist)

	for band in GROUND_BANDS:
		var y := _horizon + float(band[0])
		node.draw_rect(Rect2(0.0, y, _size.x, _size.y - y), p["grass"].lerp(p["deep"], float(band[1])))
	node.draw_texture_rect(_tuft_tex, Rect2(0.0, _horizon, _size.x, _size.y - _horizon),
		false, Color(1, 1, 1, 0.10))

	var ink := Color(0.07, 0.086, 0.11, 0.45 + 0.35 * (1.0 - float(p["stars"])))
	for flock in _flocks:
		for i in range(flock.members.size()):
			var member: Vector2 = flock.members[i]
			var beat: float = flock.beat + float(i)
			var pos := Vector2(flock.x + member.x, flock.y + member.y + sin(beat * 0.5) * 3.0)
			var wing := sin(beat) * 5.0
			node.draw_polyline(PackedVector2Array([
				pos + Vector2(-7.0, wing), pos + Vector2(0.0, -2.0), pos + Vector2(7.0, wing),
			]), ink, 2.0)

	node.draw_texture_rect(_shade_tex, Rect2(0.0, 0.0, _size.x * 0.56, _size.y), false)
