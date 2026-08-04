class_name PurrianEquipment
extends RefCounted

## System ekwipunku oparty na socketach i fit-boxach.
##
## IDEA, ktora rozwiazuje problem "zbroje nie pasuja do modelu":
## czesc ekwipunku NIE ma zapisanych zadnych wspolrzednych swiata. Opisuje sie
## ja w przestrzeni ZNORMALIZOWANEJ slotu, gdzie 0.0 = dolna sciana skorupy
## slotu, a 1.0 = gorna. Wartosci spoza 0..1 sa dozwolone (wystajace kolce,
## rondo helmu itp.).
##
## Skutek: ten sam "guard_helm" zalozony na Purrianina, na dwa razy wieksza
## rase albo na przeskalowanego NPC-a zawsze siada idealnie, bo fit-box slotu
## jest jedynym parametrem. Zero recznego dopasowywania per rasa.
##
## Przyklad definicji:
##   {
##     "id": "guard_helm", "slot": "helmet",
##     "palette": {"primary": "metal", "trim": "accent"},
##     "segments": [
##        {"x": [0, 1], "y": [0.78, 1.0], "z": [0, 1], "color": "primary"},
##        {"x": [0.45, 0.55], "y": [1.0, 1.18], "z": [0.2, 0.8], "color": "trim"},
##     ],
##   }

const Rig := preload("res://scripts/avatar/purrian_rig.gd")
const Avatar := preload("res://scripts/avatar/purrian_avatar_v3.gd")


## Szuka socketu najpierw w metadanych (szybka sciezka), a w razie potrzeby po
## nazwie w drzewie. Druga sciezka ratuje przypadki, gdy awatar zostal
## zduplikowany albo wczytany ze sceny - wtedy referencje w meta sa martwe.
static func find_socket(avatar: Node3D, socket_id: String) -> Node3D:
	if avatar == null:
		return null
	var sockets: Dictionary = avatar.get_meta("sockets", {})
	if sockets.has(socket_id):
		var cached: Variant = sockets[socket_id]
		if cached is Node3D and is_instance_valid(cached):
			return cached
	var found := avatar.find_child(socket_id, true, false)
	if found is Node3D:
		sockets[socket_id] = found
		avatar.set_meta("sockets", sockets)
		return found
	return null


## Zaklada czesc ekwipunku. Zwraca zbudowany wezel albo null.
static func equip(avatar: Node3D, slot_id: String, gear: Dictionary) -> Node3D:
	if avatar == null:
		return null
	var race_id := str(avatar.get_meta("race_id", Rig.DEFAULT_RACE))
	var shell: Dictionary = Rig.slot_shell(slot_id, race_id)
	if shell.is_empty():
		return null
	var socket_id: String = shell["socket"]
	var socket := find_socket(avatar, socket_id)
	if socket == null:
		push_warning("PurrianEquipment: brak socketu %s dla slotu %s" % [socket_id, slot_id])
		return null

	unequip(avatar, slot_id)
	var holder := Node3D.new()
	holder.name = "Gear_%s" % slot_id
	holder.set_meta("gear_id", str(gear.get("id", slot_id)))
	holder.set_meta("slot_id", slot_id)
	socket.add_child(holder)

	var colors: Dictionary = avatar.get_meta("palette", {})
	if colors.is_empty():
		colors = Avatar.resolve_palette({"race": race_id})
	var overrides: Dictionary = gear.get("palette", {})
	var vu := Rig.voxel_size(race_id)
	var scale_factor: float = float(avatar.get_meta("voxel_size", vu)) / vu

	var mn: Vector3 = shell["min"]
	var size: Vector3 = shell["size"]
	var index := 0
	for seg in gear.get("segments", []):
		var sx: Array = seg.get("x", [0.0, 1.0])
		var sy: Array = seg.get("y", [0.0, 1.0])
		var sz: Array = seg.get("z", [0.0, 1.0])
		var role := str(seg.get("color", "primary"))
		var mapped := str(overrides.get(role, role))
		var color: Color = colors.get(mapped, colors.get("metal", Color.SLATE_GRAY))
		if seg.has("tint"):
			color = color.lightened(float(seg["tint"])) if float(seg["tint"]) > 0.0 \
				else color.darkened(absf(float(seg["tint"])))
		# Znormalizowane 0..1 -> konkretne VU w ukladzie socketu.
		var box_min := Vector3(
			mn.x + float(sx[0]) * size.x,
			mn.y + float(sy[0]) * size.y,
			mn.z + float(sz[0]) * size.z
		)
		var box_max := Vector3(
			mn.x + float(sx[1]) * size.x,
			mn.y + float(sy[1]) * size.y,
			mn.z + float(sz[1]) * size.z
		)
		emit_segment(
			holder,
			str(seg.get("name", "Seg%02d" % index)),
			box_min, box_max - box_min, color,
			float(seg.get("emission", 0.0)),
			float(seg.get("chamfer", 0.0)),
			int(seg.get("steps", 2)),
			bool(seg.get("round_y", false)),
			scale_factor,
			race_id
		)
		index += 1

	var equipped: Dictionary = avatar.get_meta("equipped", {})
	equipped[slot_id] = holder
	avatar.set_meta("equipped", equipped)
	_apply_hides(avatar, slot_id, shell.get("hides", []))
	return holder


# -------------------------------------------------------- sciete krawedzie
## Emituje jeden segment zbroi. Jesli `cut` > 0, zamiast pudelka z ostrym
## katem 90 stopni powstaje schodek z `steps` stopni na kazdym naroznikiem -
## ta sama mechanika, ktora ma cialo, zeby zbroja nie odstawala stylem.
##
## Plyty SASIADUJA, nie nachodza na siebie - inaczej wspolplaszczyznowe
## scianki zaczynaja migotac.
static func emit_segment(
	parent: Node3D, node_name: String, mn: Vector3, size: Vector3, color: Color,
	emission := 0.0, cut := 0.0, steps := 2, round_y := false, scale_factor := 1.0,
	race_id := Rig.DEFAULT_RACE
) -> int:
	var smallest: float = minf(size.x, minf(size.y, size.z))
	while steps > 0 and smallest <= 2.0 * cut * float(steps):
		steps -= 1
	if cut <= 0.0 or steps <= 0:
		Rig.add_voxel_box(parent, node_name, mn, size, color, emission, scale_factor, race_id)
		return 1
	var total := cut * float(steps)
	var made := 0
	if round_y:
		made += _emit_ring(parent, node_name,
			Vector3(mn.x, mn.y + total, mn.z),
			Vector3(size.x, size.y - 2.0 * total, size.z),
			color, emission, cut, steps, scale_factor, race_id)
		for k in range(steps):
			var ins := cut * float(steps - k)
			var cap := Vector3(size.x - 2.0 * ins, cut, size.z - 2.0 * ins)
			Rig.add_voxel_box(parent, "%s_yb%d" % [node_name, k + 1],
				Vector3(mn.x + ins, mn.y + cut * k, mn.z + ins), cap, color, emission, scale_factor, race_id)
			Rig.add_voxel_box(parent, "%s_yt%d" % [node_name, k + 1],
				Vector3(mn.x + ins, mn.y + size.y - cut * (k + 1), mn.z + ins),
				cap, color, emission, scale_factor, race_id)
			made += 2
	else:
		made += _emit_ring(parent, node_name, mn, size, color, emission, cut, steps,
			scale_factor, race_id)
	return made


static func _emit_ring(
	parent: Node3D, node_name: String, mn: Vector3, size: Vector3, color: Color,
	emission: float, cut: float, steps: int, scale_factor: float,
	race_id := Rig.DEFAULT_RACE
) -> int:
	var inset := cut * float(steps)
	Rig.add_voxel_box(parent, node_name,
		Vector3(mn.x + inset, mn.y, mn.z), Vector3(size.x - 2.0 * inset, size.y, size.z),
		color, emission, scale_factor, race_id)
	for k in range(steps):
		var zi := cut * float(steps - k)
		var slab := Vector3(cut, size.y, size.z - 2.0 * zi)
		Rig.add_voxel_box(parent, "%s_l%d" % [node_name, k + 1],
			Vector3(mn.x + cut * k, mn.y, mn.z + zi), slab, color, emission, scale_factor, race_id)
		Rig.add_voxel_box(parent, "%s_r%d" % [node_name, k + 1],
			Vector3(mn.x + size.x - cut * (k + 1), mn.y, mn.z + zi),
			slab, color, emission, scale_factor, race_id)
	return 1 + steps * 2


## Zdejmuje czesc ekwipunku i przywraca zakryte partie ciala.
static func unequip(avatar: Node3D, slot_id: String) -> bool:
	if avatar == null:
		return false
	var equipped: Dictionary = avatar.get_meta("equipped", {})
	if not equipped.has(slot_id):
		return false
	var holder: Node = equipped[slot_id]
	if is_instance_valid(holder):
		holder.queue_free()
	equipped.erase(slot_id)
	avatar.set_meta("equipped", equipped)
	_release_hides(avatar, slot_id)
	return true


static func is_equipped(avatar: Node3D, slot_id: String) -> bool:
	if avatar == null:
		return false
	return (avatar.get_meta("equipped", {}) as Dictionary).has(slot_id)


static func equipped_slots(avatar: Node3D) -> PackedStringArray:
	var out := PackedStringArray()
	if avatar == null:
		return out
	for key in (avatar.get_meta("equipped", {}) as Dictionary).keys():
		out.append(str(key))
	return out


## Zaklada caly zestaw naraz: {"helmet": gear_def, "chest": gear_def, ...}
static func equip_set(avatar: Node3D, set_def: Dictionary) -> int:
	var count := 0
	for slot_id in set_def.keys():
		if equip(avatar, str(slot_id), set_def[slot_id]) != null:
			count += 1
	return count


static func unequip_all(avatar: Node3D) -> void:
	for slot_id in equipped_slots(avatar):
		unequip(avatar, slot_id)


# ------------------------------------------------------ ukrywanie ciala
# Licznik referencji: jesli dwa sloty ukrywaja te sama bryle (np. buty i
# nogawice zakrywaja golen), zdjecie jednego nie odslania jej przedwczesnie.
static func _apply_hides(avatar: Node3D, slot_id: String, patterns: Array) -> void:
	if patterns.is_empty():
		return
	var nodes := _match_nodes(avatar, patterns)
	var refs: Dictionary = avatar.get_meta("hide_refs", {})
	var owned: Array = []
	for node in nodes:
		var key := str(node.get_instance_id())
		refs[key] = int(refs.get(key, 0)) + 1
		node.visible = false
		owned.append(node)
	avatar.set_meta("hide_refs", refs)
	var by_slot: Dictionary = avatar.get_meta("hidden_by_slot", {})
	by_slot[slot_id] = owned
	avatar.set_meta("hidden_by_slot", by_slot)


static func _release_hides(avatar: Node3D, slot_id: String) -> void:
	var by_slot: Dictionary = avatar.get_meta("hidden_by_slot", {})
	if not by_slot.has(slot_id):
		return
	var refs: Dictionary = avatar.get_meta("hide_refs", {})
	for node in by_slot[slot_id]:
		if not is_instance_valid(node):
			continue
		var key := str(node.get_instance_id())
		var left := int(refs.get(key, 1)) - 1
		if left <= 0:
			refs.erase(key)
			node.visible = true
		else:
			refs[key] = left
	by_slot.erase(slot_id)
	avatar.set_meta("hide_refs", refs)
	avatar.set_meta("hidden_by_slot", by_slot)


## Wzorce maja postac "Grupa.Nazwa", "Grupa.*" albo "Grupa.Prefiks*".
static func _match_nodes(avatar: Node3D, patterns: Array) -> Array:
	var out: Array = []
	for raw in patterns:
		var pattern := str(raw)
		var dot := pattern.find(".")
		var group := pattern if dot < 0 else pattern.substr(0, dot)
		var name_part := "*" if dot < 0 else pattern.substr(dot + 1)
		_walk(avatar, group, name_part, out)
	return out


static func _walk(node: Node, group: String, name_part: String, out: Array) -> void:
	for child in node.get_children():
		var matched := false
		if child is MeshInstance3D:
			var child_group := str(child.get_meta("body_group", ""))
			if child_group == group or child_group.is_empty():
				matched = _name_matches(str(child.name), name_part)
				if child_group.is_empty() and matched:
					# Bryly bez grupy (np. fryzura) rozpoznajemy po rodzicu.
					matched = str(child.get_parent().name) == group
		if matched and not out.has(child):
			out.append(child)
		# Nawet jesli rodzic pasuje nazwa, schodzimy do bryl. Ukrycie samego
		# pivotu zmienia wynik renderu, ale pozostawia MeshInstance.visible=true
		# i utrudnia poprawne liczenie referencji kilku nakladajacych sie slotow.
		_walk(child, group, name_part, out)


static func _name_matches(node_name: String, pattern: String) -> bool:
	if pattern == "*":
		return true
	if pattern.ends_with("*"):
		return node_name.begins_with(pattern.substr(0, pattern.length() - 1))
	return node_name == pattern
