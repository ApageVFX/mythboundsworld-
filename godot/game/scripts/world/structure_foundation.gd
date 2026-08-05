class_name CubeForgeStructureFoundation
extends RefCounted

## Fundamenty i schody dla budowli stawianych na nierownym terenie.
##
## Problem, ktory to rozwiazuje: budynek ma jeden poziom podlogi, a teren pod
## nim faluje. Bez fundamentu budynek albo tonie w zboczu, albo wisi w
## powietrzu - przy deniwelacji 40 m potrafi to byc kilkanascie metrow.
##
## Zasada: pod platforme wsuwamy sloupy wypelniajace ODSTEP miedzy terenem
## a podloga, komorka po komorce. Tam, gdzie odstep jest wiekszy niz jeden
## krok gracza, od strony wejscia dobudowujemy schody.

const STEP_RUN := 1.0        # glebokosc jednego stopnia schodow (metry)
const STEP_RISE := 0.5       # wysokosc stopnia = krok tarasu terenu
const PLINTH_MARGIN := 0.5   # o ile fundament wystaje poza obrys budynku


## Buduje fundament pod prostokatna platforme.
##
## `rect`        - obrys budynku w swiecie (metry)
## `floor_y`     - wysokosc podlogi
## `terrain`     - obiekt z get_height_at_world()
## `entrance`    - kierunek wejscia: Vector2(0,-1) = od polnocy (-Z)
##
## Zwraca {"pillars": Array[Transform3D], "steps": Array[Transform3D],
##         "max_gap": float, "needs_stairs": bool}
static func build_data(rect: Rect2, floor_y: float, terrain: Object,
		entrance: Vector2 = Vector2(0, -1), cell: float = 2.0) -> Dictionary:
	var pillars: Array[Transform3D] = []
	var steps: Array[Transform3D] = []
	var max_gap := 0.0

	var grown := rect.grow(PLINTH_MARGIN)
	var nx := maxi(1, int(ceil(grown.size.x / cell)))
	var nz := maxi(1, int(ceil(grown.size.y / cell)))
	var sx := grown.size.x / float(nx)
	var sz := grown.size.y / float(nz)

	for iz in range(nz):
		for ix in range(nx):
			var cx := grown.position.x + (float(ix) + 0.5) * sx
			var cz := grown.position.y + (float(iz) + 0.5) * sz
			var ground := 0.0
			if terrain != null and terrain.has_method("get_height_at_world"):
				ground = float(terrain.call("get_height_at_world",
					Vector3(cx, 0.0, cz)))
			var gap := floor_y - ground
			if gap <= 0.05:
				continue      # teren siega podlogi - slup niepotrzebny
			max_gap = maxf(max_gap, gap)
			# Slup od terenu do podlogi. Lekki zapas w dol chowa styk
			# z tarasem, zeby nie bylo szpary przy krawedzi.
			var height := gap + 0.25
			var centre := Vector3(cx, floor_y - height * 0.5, cz)
			pillars.append(Transform3D(
				Basis.IDENTITY.scaled(Vector3(sx, height, sz)), centre))

	# Schody tylko wtedy, gdy przed wejsciem jest realny uskok.
	var dir := entrance.normalized() if not entrance.is_zero_approx() else Vector2(0, -1)
	var door := Vector2(rect.position.x + rect.size.x * 0.5,
		rect.position.y + rect.size.y * 0.5) + dir * (
			(rect.size.x if absf(dir.x) > absf(dir.y) else rect.size.y) * 0.5)
	var ground_at_door := 0.0
	if terrain != null and terrain.has_method("get_height_at_world"):
		ground_at_door = float(terrain.call("get_height_at_world",
			Vector3(door.x, 0.0, door.y)))
	var rise := floor_y - ground_at_door
	var needs_stairs := rise > STEP_RISE * 1.5

	if needs_stairs:
		var count := maxi(1, int(ceil(rise / STEP_RISE)))
		var width := (rect.size.y if absf(dir.x) > absf(dir.y) else rect.size.x) * 0.45
		for i in range(count):
			# Stopien i-ty liczac od gory: im nizej, tym dalej od budynku.
			var top := floor_y - float(i) * STEP_RISE
			var depth_offset := (float(i) + 0.5) * STEP_RUN
			var p := door + dir * depth_offset
			# Kazdy stopien siega az do terenu - inaczej schody same wisza.
			var under := ground_at_door
			if terrain != null and terrain.has_method("get_height_at_world"):
				under = float(terrain.call("get_height_at_world",
					Vector3(p.x, 0.0, p.y)))
			var h := maxf(top - under, STEP_RISE)
			var size := Vector3(width, h, STEP_RUN)
			if absf(dir.x) > absf(dir.y):
				size = Vector3(STEP_RUN, h, width)
			steps.append(Transform3D(
				Basis.IDENTITY.scaled(size),
				Vector3(p.x, top - h * 0.5, p.y)))

	return {
		"pillars": pillars,
		"steps": steps,
		"max_gap": max_gap,
		"needs_stairs": needs_stairs,
	}


## Wygodny skrot: liczy fundament i od razu wiesza go jako MultiMesh.
static func attach(parent: Node3D, rect: Rect2, floor_y: float, terrain: Object,
		entrance: Vector2 = Vector2(0, -1), cell: float = 2.0,
		plinth_color: Color = Color(0.42, 0.38, 0.34),
		step_color: Color = Color(0.52, 0.48, 0.43)) -> Dictionary:
	var data := build_data(rect, floor_y, terrain, entrance, cell)
	_add_group(parent, "Fundament", data["pillars"], plinth_color)
	_add_group(parent, "Schody", data["steps"], step_color)
	return data


static func _add_group(parent: Node3D, node_name: String,
		transforms: Array, color: Color) -> void:
	if transforms.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in range(transforms.size()):
		multi.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = multi
	node.material_override = material
	parent.add_child(node)
