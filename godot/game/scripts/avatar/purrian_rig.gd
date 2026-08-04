class_name PurrianRig
extends RefCounted

## Rig rasy Purrian zbudowany ze specyfikacji res://data/purrian_body_spec.json.
##
## Swiadomie NIE uzywamy Skeleton3D. Model voxelowy jest zlozony z sztywnych
## bryl - skinning nie wnosi nic, a kosztuje. Zamiast tego kazda "kosc" to
## zwykly Node3D-pivot, a bryly sa jego dziecmi. Animacja = obrot pivota,
## dokladnie jak w Cube World / Minecraft.
##
## Kluczowa czesc: SOCKETY. Zaden element ekwipunku nie jest doklejany do
## bryly ciala - kazdy wiesza sie na sockecie. Dzieki temu wymiana zbroi,
## rasy albo proporcji nie wymaga ruszania kodu ekwipunku.

const RACES_DIR := "res://data/races"
const MANIFEST_PATH := "res://data/races/races_manifest.json"
const DEFAULT_RACE := "purrianie"

static var _spec_cache: Dictionary = {}     # race_id -> Dictionary
static var _manifest_cache: Dictionary = {}
static var _unit_cube: BoxMesh = null
static var _material_cache: Dictionary = {}


## Wczytuje (i cache'uje) specyfikacje wskazanej rasy.
static func get_spec(race_id := DEFAULT_RACE) -> Dictionary:
	if race_id.is_empty():
		race_id = DEFAULT_RACE
	if _spec_cache.has(race_id):
		return _spec_cache[race_id]
	var path := "%s/%s.json" % [RACES_DIR, race_id]
	if not FileAccess.file_exists(path):
		push_error("PurrianRig: brak specyfikacji rasy %s (%s)" % [race_id, path])
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		push_error("PurrianRig: %s nie jest poprawnym JSON-em" % path)
		return {}
	_spec_cache[race_id] = parsed
	return parsed


## Lista dostepnych ras: [{id, name, height_m, body_parts, note, palettes}, ...]
static func get_races() -> Array:
	if not _manifest_cache.is_empty():
		return _manifest_cache.get("races", [])
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_warning("PurrianRig: brak manifestu ras %s" % MANIFEST_PATH)
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if parsed is Dictionary:
		_manifest_cache = parsed
	return _manifest_cache.get("races", [])


static func has_race(race_id: String) -> bool:
	for entry in get_races():
		if str(entry.get("id", "")) == race_id:
			return true
	return false


static func voxel_size(race_id := DEFAULT_RACE) -> float:
	return float(get_spec(race_id).get("voxel_size", 0.0625))


## Buduje drzewo kosci + socketow.
## Zwraca { "root": Node3D, "bones": {id: Node3D}, "sockets": {id: Node3D} }.
static func build_rig(scale_factor := 1.0, race_id := DEFAULT_RACE) -> Dictionary:
	var spec := get_spec(race_id)
	var vu := voxel_size(race_id) * scale_factor
	var root := Node3D.new()
	root.name = "Rig"
	var bones: Dictionary = {}
	var sockets: Dictionary = {}

	for entry in spec.get("bones", []):
		var bone_id := str(entry.get("id", ""))
		if bone_id.is_empty():
			continue
		var node := Node3D.new()
		node.name = bone_id
		var off: Array = entry.get("offset_vu", [0, 0, 0])
		node.position = Vector3(float(off[0]), float(off[1]), float(off[2])) * vu
		var rot: Array = entry.get("rotation_deg", [0, 0, 0])
		node.rotation = Vector3(
			deg_to_rad(float(rot[0])), deg_to_rad(float(rot[1])), deg_to_rad(float(rot[2]))
		)
		var parent_id := str(entry.get("parent", ""))
		if parent_id.is_empty():
			root.add_child(node)
		elif bones.has(parent_id):
			(bones[parent_id] as Node3D).add_child(node)
		else:
			push_warning("PurrianRig: kosc %s wskazuje na nieznanego rodzica %s" % [bone_id, parent_id])
			root.add_child(node)
		bones[bone_id] = node

	for entry in spec.get("sockets", []):
		var socket_id := str(entry.get("id", ""))
		var bone_id2 := str(entry.get("bone", ""))
		if not bones.has(bone_id2):
			push_warning("PurrianRig: socket %s wskazuje na nieznana kosc %s" % [socket_id, bone_id2])
			continue
		var socket := Node3D.new()
		socket.name = socket_id
		var soff: Array = entry.get("offset_vu", [0, 0, 0])
		socket.position = Vector3(float(soff[0]), float(soff[1]), float(soff[2])) * vu
		(bones[bone_id2] as Node3D).add_child(socket)
		sockets[socket_id] = socket

	return {"root": root, "bones": bones, "sockets": sockets}


## Wspoldzielony szescian jednostkowy. Jedna siatka na caly model zamiast
## setki osobnych BoxMesh - to byla realna dziura wydajnosciowa w wersji v2.
static func unit_cube() -> BoxMesh:
	if _unit_cube == null:
		_unit_cube = BoxMesh.new()
		_unit_cube.size = Vector3.ONE
	return _unit_cube


## Materialy tez sa wspoldzielone, kluczem jest kolor + emisja.
static func get_material(color: Color, emission_energy := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(false), emission_energy]
	if _material_cache.has(key):
		return _material_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.86
	mat.metallic_specular = 0.12
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_energy
		mat.roughness = 0.45
	_material_cache[key] = mat
	return mat


## Dodaje bryle opisana MIN-CORNER + SIZE w VU. Tak wlasnie zapisana jest
## cala specyfikacja, wiec nic nie trzeba przeliczac recznie i wszystko
## laduje na siatce.
static func add_voxel_box(
	parent: Node3D,
	node_name: String,
	min_vu: Vector3,
	size_vu: Vector3,
	color: Color,
	emission_energy := 0.0,
	scale_factor := 1.0,
	race_id := DEFAULT_RACE
) -> MeshInstance3D:
	var vu := voxel_size(race_id) * scale_factor
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = unit_cube()
	instance.scale = size_vu * vu
	instance.position = (min_vu + size_vu * 0.5) * vu
	instance.material_override = get_material(color, emission_energy)
	parent.add_child(instance)
	return instance


## Bryla podana ZAKRESAMI (x0,x1),(y0,y1),(z0,z1) - wygodniejsze przy
## krojeniu zbroi z fit-boxa niz liczenie srodkow.
static func add_voxel_range(
	parent: Node3D,
	node_name: String,
	x: Vector2,
	y: Vector2,
	z: Vector2,
	color: Color,
	emission_energy := 0.0,
	scale_factor := 1.0,
	race_id := DEFAULT_RACE
) -> MeshInstance3D:
	var mn := Vector3(minf(x.x, x.y), minf(y.x, y.y), minf(z.x, z.y))
	var sz := Vector3(absf(x.y - x.x), absf(y.y - y.x), absf(z.y - z.x))
	return add_voxel_box(parent, node_name, mn, sz, color, emission_energy,
		scale_factor, race_id)


## Zewnetrzna skorupa slotu: fit-box ciala rozdmuchany o `shell`.
## To jest kanoniczna objetosc, w ktorej ma sie zmiescic dana czesc zbroi.
static func slot_shell(slot_id: String, race_id := DEFAULT_RACE) -> Dictionary:
	var slots: Dictionary = get_spec(race_id).get("equipment_slots", {})
	if not slots.has(slot_id):
		push_warning("PurrianRig: rasa %s nie ma slotu %s" % [race_id, slot_id])
		return {}
	var s: Dictionary = slots[slot_id]
	var shell := float(s.get("shell", 0.0))
	var fm: Array = s.get("fit_min", [0, 0, 0])
	var fs: Array = s.get("fit_size", [1, 1, 1])
	var mn := Vector3(float(fm[0]), float(fm[1]), float(fm[2])) - Vector3.ONE * shell
	var sz := Vector3(float(fs[0]), float(fs[1]), float(fs[2])) + Vector3.ONE * shell * 2.0
	return {
		"socket": str(s.get("socket", "")),
		"kind": str(s.get("kind", "armor")),
		"min": mn,
		"max": mn + sz,
		"size": sz,
		"hides": s.get("hides", []),
	}


# ------------------------------------------------------------ scalanie siatek
## Sciete krawedzie kosztuja: jedna logiczna bryla to 5-9 klockow, wiec w pelni
## wyposazona postac ma ~350 wezlow MeshInstance3D. Dla gracza to nieistotne,
## ale dla tlumu NPC-ow juz tak.
##
## bake_node scala bryly o TYM SAMYM rodzicu, grupie i roli koloru w jedna
## siatke ArrayMesh. Kosci zostaja nietkniete, wiec rig i animacje dzialaja
## dalej; traci sie jedynie mozliwosc chowania POJEDYNCZYCH bryl po nazwie -
## dlatego bake robi sie PO zalozeniu ekwipunku.
static func bake_node(root: Node3D) -> Dictionary:
	var before := _count_mesh_instances(root)
	_bake_recursive(root)
	var after := _count_mesh_instances(root)
	return {"before": before, "after": after}


static func _bake_recursive(node: Node3D) -> void:
	for child in node.get_children():
		if child is Node3D and not (child is MeshInstance3D):
			_bake_recursive(child)
	var buckets: Dictionary = {}
	for child in node.get_children():
		if not (child is MeshInstance3D):
			continue
		var m: MeshInstance3D = child
		if not m.visible or m.material_override == null:
			continue
		var key := "%s|%s|%d" % [
			str(m.get_meta("body_group", "")),
			str(m.get_meta("color_role", "")),
			m.material_override.get_instance_id(),
		]
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(m)

	for key in buckets.keys():
		var list: Array = buckets[key]
		if list.size() < 2:
			continue
		var first: MeshInstance3D = list[0]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for m in list:
			_append_box(st, (m as MeshInstance3D).position, (m as MeshInstance3D).scale)
		st.index()
		var merged := MeshInstance3D.new()
		merged.name = "%s_%s_merged" % [
			str(first.get_meta("body_group", "Part")),
			str(first.get_meta("color_role", "mat")),
		]
		merged.mesh = st.commit()
		merged.material_override = first.material_override
		merged.set_meta("body_group", first.get_meta("body_group", ""))
		merged.set_meta("color_role", first.get_meta("color_role", ""))
		merged.set_meta("baked_from", list.size())
		node.add_child(merged)
		for m in list:
			node.remove_child(m)
			m.queue_free()


const _FACE_DIRS := [
	[Vector3(0, 0, 1), [Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1)]],
	[Vector3(0, 0, -1), [Vector3(1, 0, 0), Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0)]],
	[Vector3(1, 0, 0), [Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1)]],
	[Vector3(-1, 0, 0), [Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0)]],
	[Vector3(0, 1, 0), [Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0), Vector3(0, 1, 0)]],
	[Vector3(0, -1, 0), [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]],
]


static func _append_box(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	for face in _FACE_DIRS:
		var normal: Vector3 = face[0]
		var corners: Array = face[1]
		var p: Array = []
		for c in corners:
			p.append(center + ((c as Vector3) - Vector3.ONE * 0.5) * size)
		for tri in [[0, 1, 2], [0, 2, 3]]:
			for i in tri:
				st.set_normal(normal)
				st.add_vertex(p[i])


static func _count_mesh_instances(node: Node) -> int:
	var count := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		count += _count_mesh_instances(child)
	return count


static func slot_ids(race_id := DEFAULT_RACE) -> PackedStringArray:
	var out := PackedStringArray()
	for key in get_spec(race_id).get("equipment_slots", {}).keys():
		out.append(str(key))
	return out
