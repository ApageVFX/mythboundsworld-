extends SceneTree

## Test rigu, proporcji i systemu slotow rasy Purrian (v3).
## Uruchomienie:
##   Godot_v4.7-stable_win64_console.exe --headless --path godot/game \
##       --script res://tests/purrian_avatar_v3_test.gd

const Rig := preload("res://scripts/avatar/purrian_rig.gd")
const Avatar := preload("res://scripts/avatar/purrian_avatar_v3.gd")
const Gear := preload("res://scripts/avatar/purrian_equipment.gd")
const Library := preload("res://scripts/avatar/purrian_gear_library.gd")

var failures: Array[String] = []


func _initialize() -> void:
	_test_spec()
	_test_rig()
	_test_body()
	_test_eyes()
	_test_grid_alignment()
	_test_chamfer()
	_test_equipment()
	_test_bake()
	_test_cross_scale_fit()

	_test_all_races()

	if failures.is_empty():
		print("PURRIAN_AVATAR_V3_TEST_OK")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: %s" % f)
		printerr("Niepowodzen: %d" % failures.size())
		quit(1)


# ------------------------------------------------------------- specyfikacja
func _test_spec() -> void:
	var spec := Rig.get_spec()
	_check(not spec.is_empty(), "specyfikacja rasy sie wczytuje")
	_check(str(spec.get("schema", "")) == "cubeforge.race-body-spec.v4", "schema v4")
	_check(float(spec.get("voxel_size", 0.0)) > 0.0, "voxel_size jest dodatni")
	_check((spec.get("bones", []) as Array).size() >= 20, "rig ma pelny zestaw kosci")
	_check((spec.get("body_parts", []) as Array).size() >= 25, "cialo ma komplet bryl")

	# Kazda bryla musi wskazywac na istniejaca kosc.
	var bone_ids: Dictionary = {}
	for b in spec.get("bones", []):
		bone_ids[str(b.get("id", ""))] = true
	var orphans := 0
	for p in spec.get("body_parts", []):
		if not bone_ids.has(str(p.get("bone", ""))):
			orphans += 1
	_check(orphans == 0, "zadna bryla nie wisi na nieistniejacej kosci (sierot: %d)" % orphans)

	# Kazdy slot musi wskazywac na istniejacy socket.
	var socket_ids: Dictionary = {}
	for s in spec.get("sockets", []):
		socket_ids[str(s.get("id", ""))] = true
	var bad_slots := PackedStringArray()
	for slot_id in spec.get("equipment_slots", {}).keys():
		var slot: Dictionary = spec["equipment_slots"][slot_id]
		if not socket_ids.has(str(slot.get("socket", ""))):
			bad_slots.append(str(slot_id))
	_check(bad_slots.is_empty(), "kazdy slot ma prawidlowy socket (zle: %s)" % str(bad_slots))


# ---------------------------------------------------------------------- rig
func _test_rig() -> void:
	var rig := Rig.build_rig()
	var bones: Dictionary = rig["bones"]
	var sockets: Dictionary = rig["sockets"]
	_check(bones.has("Root") and bones.has("Head") and bones.has("HandR"), "kluczowe kosci istnieja")
	_check(sockets.size() >= 20, "rig ma komplet socketow")
	for required in ["SOCKET_Head", "SOCKET_Chest", "SOCKET_HandL", "SOCKET_ShinR",
			"SOCKET_RingL", "SOCKET_Belt", "SOCKET_Back", "SOCKET_GripR"]:
		_check(sockets.has(required), "socket %s istnieje" % required)

	# Hierarchia: obrot barku musi ruszac dlonia.
	var root: Node3D = rig["root"]
	root.name = "RigTest"
	var hand: Node3D = bones["HandR"]
	var before := _position_below(hand, root)
	(bones["ShoulderR"] as Node3D).rotation.z = deg_to_rad(35)
	var after := _position_below(hand, root)
	_check(before.distance_to(after) > 0.05, "obrot barku przenosi sie na dlon (rig dziala)")
	root.free()


# --------------------------------------------------------------------- cialo
func _test_body() -> void:
	var avatar := Avatar.build_avatar({"name": "TestPurrian", "palette": "ocean"})
	get_root().add_child(avatar)
	_check(bool(avatar.get_meta("cube_forge_avatar", false)), "znacznik CubeForge")
	_check(str(avatar.get_meta("visual_id", "")) == "purrian_rigged_voxel_avatar_v3", "visual_id v3")
	_check(str(avatar.get_meta("race_id", "")) == "purrianie", "rasa Purrianie")

	var meshes := _collect_meshes(avatar)
	_check(meshes.size() >= 25, "model ma co najmniej 25 bryl (jest %d)" % meshes.size())

	# Proporcje chibi: glowa musi byc co najmniej 30% wzrostu.
	var spec := Rig.get_spec()
	var lm: Dictionary = spec.get("landmarks_vu", {})
	var head_h := float(lm.get("body_top", 28)) - float(lm.get("neck", 18)) - 1.0
	var total := float(lm.get("body_top", 28))
	_check(head_h / total >= 0.28, "glowa to >=28%% wzrostu (jest %.1f%%)" % (100.0 * head_h / total))

	# Jedna wspoldzielona siatka zamiast setki osobnych BoxMesh.
	var unique_meshes: Dictionary = {}
	for m in meshes:
		unique_meshes[(m as MeshInstance3D).mesh.get_instance_id()] = true
	_check(unique_meshes.size() <= 2, "wszystkie bryly dziela jedna siatke (unikalnych: %d)"
		% unique_meshes.size())

	# Czaszka i tulow sa woksowanymi brylami, nie pudelkami - stad duzo malych
	# prostopadloscianow scalonych zachlannie.
	var skull := _meshes_named(avatar, "Skull")
	var muzzle := _meshes_named(avatar, "Muzzle")
	_check(skull.size() >= 3, "czaszka ma sciete narozniki (%d klockow)" % skull.size())
	_check(_meshes_named(avatar, "Torso").size() >= 1, "tulow istnieje")
	_check(muzzle.size() >= 1, "pysk istnieje (%d)" % muzzle.size())

	# Tyl czaszki ma byc ZAOKRAGLONY: tylna sciana nie moze byc jedna plaszczyzna.
	var back_planes: Dictionary = {}
	var deepest := 0.0
	for m in skull:
		var back: float = snappedf((m as Node3D).position.z - (m as MeshInstance3D).scale.z * 0.5, 0.001)
		back_planes[back] = true
		deepest = minf(deepest, back)
	_check(back_planes.size() >= 2,
		"tyl glowy ma sciete narozniki (%d roznych glebokosci)" % back_planes.size())

	# Pysk musi wystawac przed plaszczyzne twarzy.
	var face_front := 0.0
	for m in skull:
		face_front = maxf(face_front, (m as Node3D).position.z + (m as MeshInstance3D).scale.z * 0.5)
	var muzzle_front := 0.0
	for m in muzzle:
		muzzle_front = maxf(muzzle_front, (m as Node3D).position.z + (m as MeshInstance3D).scale.z * 0.5)
	_check(muzzle_front > face_front + 0.02, "pysk wystaje przed twarz (%.3f > %.3f)"
		% [muzzle_front, face_front])

	# Bryla glowy musi miescic sie w fit-boxie helmu, inaczej pancerz przestanie pasowac.
	var shell: Dictionary = Rig.slot_shell("helmet")
	var vu := float(avatar.get_meta("voxel_size", 0.0625))
	var widest := 0.0
	for m in skull:
		widest = maxf(widest, absf((m as Node3D).position.x) + (m as MeshInstance3D).scale.x * 0.5)
	_check(widest <= (shell["size"].x * 0.5) * vu + 0.001,
		"czaszka nie wychodzi poza skorupe helmu")

	# Warianty nie moga zmieniac bryly glowy - inaczej helmy przestana pasowac.
	var head_a := _meshes_named(Avatar.build_avatar({"face_index": 0, "hair_index": 0}), "Skull")
	var head_b := _meshes_named(Avatar.build_avatar({"face_index": 17, "hair_index": 13}), "Skull")
	_check(head_a.size() == head_b.size(),
		"warianty twarzy/fryzur nie zmieniaja bryly glowy (%d vs %d)" % [head_a.size(), head_b.size()])
	avatar.queue_free()


# --------------------------------------------------------- oczy i kolory
func _test_eyes() -> void:
	var avatar := Avatar.build_avatar({"palette": "ocean"})
	get_root().add_child(avatar)

	# Oczy sa pelnymi swiecacymi krazkami - zadnej zrenicy.
	_check(_find_mesh(avatar, "EyePupilL") == null, "oczy nie maja zrenicy")
	_check(_find_mesh(avatar, "EyeL") != null and _find_mesh(avatar, "EyeRimL") != null,
		"oko to swiecacy voxel w ciemnej obwodce")
	var eye := _find_mesh(avatar, "EyeL")
	if eye != null:
		var mat: StandardMaterial3D = eye.material_override
		_check(mat != null and mat.emission_enabled, "oczy swieca (emission)")

	# Presety do kreatora.
	var presets := Avatar.get_eye_color_presets()
	_check(presets.size() >= 6, "jest co najmniej 6 presetow koloru oczu (%d)" % presets.size())

	# Podmiana koloru na zywym modelu.
	var changed := Avatar.set_eye_color(avatar, Color("#5ce0a8"))
	_check(changed == 6, "set_eye_color trafia w 6 segmentow dwojga okraglych oczu (trafil %d)" % changed)
	if eye != null:
		var mat2: StandardMaterial3D = eye.material_override
		_check(mat2 != null and mat2.albedo_color.is_equal_approx(Color("#5ce0a8")),
			"kolor oczu faktycznie sie zmienil")

	# Zmiana oczu nie moze ruszyc futra ani szala.
	var fur := _find_mesh(avatar, "Skull01")
	var scarf := _find_mesh(avatar, "Tunic")
	if fur != null and scarf != null:
		var fur_mat: StandardMaterial3D = fur.material_override
		var scarf_mat: StandardMaterial3D = scarf.material_override
		_check(not fur_mat.albedo_color.is_equal_approx(Color("#5ce0a8")), "futro bez zmian")
		_check(not scarf_mat.albedo_color.is_equal_approx(Color("#5ce0a8")), "szal bez zmian")

	# Preset po ID przy budowaniu.
	var violet := Avatar.build_avatar({"eye_color_id": "violet"})
	var veye := _find_mesh(violet, "EyeR")
	_check(veye != null and (veye.material_override as StandardMaterial3D)
		.albedo_color.is_equal_approx(Color("#c48bf0")), "eye_color_id dziala przy budowaniu")

	avatar.queue_free()
	violet.queue_free()


# ------------------------------------------------------------ siatka voxeli
func _test_grid_alignment() -> void:
	## To jest sedno poprawki wzgledem v2: kazda bryla musi lezec na siatce
	## 0.25 VU. Dowolne rozmiary typu 0.0125 powodowaly z-fighting i efekt
	## naklejonych detali.
	var avatar := Avatar.build_avatar({})
	get_root().add_child(avatar)
	var vu := float(avatar.get_meta("voxel_size", 0.0625))
	var quantum := vu * 0.25
	var off_grid := PackedStringArray()
	for m in _collect_meshes(avatar):
		var mesh: MeshInstance3D = m
		for axis in range(3):
			var s: float = mesh.scale[axis] / quantum
			if absf(s - roundf(s)) > 0.02:
				off_grid.append(str(mesh.name))
				break
	_check(off_grid.size() == 0, "wszystkie bryly leza na siatce 0.25 VU (poza: %s)"
		% str(off_grid).substr(0, 200))
	avatar.queue_free()


# ------------------------------------------------- kanon niskiej rozdzielczosci
func _test_chamfer() -> void:
	## Niska rozdzielczosc jest CELEM. Model ma miec kilkadziesiat duzych
	## voxeli, a nie tysiac malych - inaczej sylwetka czyta sie jak gladki
	## model 3D, a nie jak Cube World.
	var spec := Rig.get_spec()
	var vu := float(spec.get("voxel_size", 0.0))
	_check(absf(vu - 0.0875) < 0.001, "voxel ma 0.0875 m (jest %.4f)" % vu)

	var lm: Dictionary = spec.get("landmarks_vu", {})
	var height_vu := float(lm.get("body_top", 0))
	_check(absf(height_vu - 20.0) < 1.5,
		"postac ma ~20 voxeli wzrostu (jest %.1f)" % height_vu)

	var head_vu := height_vu - float(lm.get("neck", 0))
	_check(head_vu / maxf(height_vu, 1.0) > 0.34,
		"glowa to ponad 34%% wzrostu (jest %.1f%%)" % (100.0 * head_vu / height_vu))

	var avatar := Avatar.build_avatar({})
	get_root().add_child(avatar)
	var meshes := _collect_meshes(avatar)
	_check(meshes.size() < 120, "cale cialo miesci sie w <120 brylach (jest %d)" % meshes.size())

	# Kazda bryla musi lezec na siatce pol voxela.
	var quantum := vu * 0.5
	var off_grid := PackedStringArray()
	for m in meshes:
		var mesh: MeshInstance3D = m
		for axis in range(3):
			var q: float = mesh.scale[axis] / quantum
			if absf(q - roundf(q)) > 0.02:
				off_grid.append(str(mesh.name))
				break
	_check(off_grid.is_empty(), "wszystko lezy na siatce pol voxela (poza: %s)"
		% str(off_grid).substr(0, 160))

	# Czaszka ma sciete narozniki, ale poza tym jest pelnym pudlem.
	var skull := _meshes_named(avatar, "Skull")
	_check(skull.size() >= 3 and skull.size() <= 30,
		"czaszka to kilka duzych bryl, nie setka malych (jest %d)" % skull.size())
	avatar.queue_free()


# ------------------------------------------------------- scalanie siatek
func _test_bake() -> void:
	var avatar := Avatar.build_avatar({})
	get_root().add_child(avatar)
	Gear.equip_set(avatar, Library.guard_set())
	var before := _collect_meshes(avatar).size()
	var stats := Avatar.bake(avatar)
	var after := _collect_meshes(avatar).size()
	_check(before > 80, "przed scaleniem jest ponad 80 bryl (%d)" % before)
	_check(after < before, "scalanie zmniejsza liczbe wezlow (%d -> %d)" % [before, after])
	_check(int(stats.get("before", 0)) == before and int(stats.get("after", 0)) == after,
		"bake raportuje poprawne liczby")

	# Rig i sockety musza przezyc scalenie.
	_check(Gear.find_socket(avatar, "SOCKET_Head") != null, "sockety zyja po scaleniu")
	var bones: Dictionary = avatar.get_meta("bones", {})
	_check(bones.has("HandR") and is_instance_valid(bones["HandR"]), "kosci zyja po scaleniu")
	avatar.queue_free()


# ------------------------------------------------------------------ zbroja
func _test_equipment() -> void:
	var avatar := Avatar.build_avatar({"palette": "ocean"})
	get_root().add_child(avatar)

	var helm := Gear.equip(avatar, "helmet", Library.guard_helm())
	_check(helm != null, "helm daje sie zalozyc")
	_check(Gear.is_equipped(avatar, "helmet"), "slot helmet jest zajety")
	_check(helm.get_child_count() >= 5, "helm sklada sie z segmentow, nie z jednego klocka")

	# Helm musi wisiec na sockecie glowy, nie w dowolnym miejscu drzewa.
	var head_socket := Gear.find_socket(avatar, "SOCKET_Head")
	_check(head_socket != null and helm.get_parent() == head_socket,
		"helm wisi na SOCKET_Head")

	# Ukrywanie kolidujacych czesci ciala.
	var boot := Gear.equip(avatar, "boot_l", Library.guard_boot("l"))
	_check(boot != null, "but daje sie zalozyc")
	var foot_parts := _meshes_named(avatar, "FootL")
	_check(not foot_parts.is_empty() and _all_meshes_have_visibility(foot_parts, false),
		"but ukrywa wszystkie segmenty stopy pod spodem")
	Gear.unequip(avatar, "boot_l")
	_check(_all_meshes_have_visibility(foot_parts, true), "zdjecie buta przywraca cala stope")

	# Caly komplet.
	var count := Gear.equip_set(avatar, Library.guard_set())
	_check(count >= 12, "caly zestaw startowy sie zaklada (%d czesci)" % count)
	for slot_id in ["helmet", "chest", "belt", "glove_r", "boot_r", "ring_l", "back"]:
		_check(Gear.is_equipped(avatar, slot_id), "slot %s zajety po zalozeniu kompletu" % slot_id)

	# Zbroja musi miescic sie w skorupie slotu (z zapasem na celowe wystajace
	# detale typu grzebien helmu).
	var shell: Dictionary = Rig.slot_shell("chest")
	var vu := float(avatar.get_meta("voxel_size", 0.0625))
	var chest_holder: Node3D = (avatar.get_meta("equipped", {}) as Dictionary)["chest"]
	var overflow := 0
	for child in chest_holder.get_children():
		var m: MeshInstance3D = child
		var half: Vector3 = m.scale * 0.5
		var lo: Vector3 = (m.position - half) / vu
		var hi: Vector3 = (m.position + half) / vu
		if lo.x < shell["min"].x - 1.5 or hi.x > shell["max"].x + 1.5:
			overflow += 1
	_check(overflow == 0, "napiersnik nie wychodzi poza fit-box w osi X (%d segmentow)" % overflow)

	Gear.unequip_all(avatar)
	_check(Gear.equipped_slots(avatar).is_empty(), "unequip_all czysci wszystkie sloty")
	var foot2 := _meshes_named(avatar, "FootR")
	_check(not foot2.is_empty() and _all_meshes_have_visibility(foot2, true),
		"po zdjeciu wszystkiego cale cialo jest znowu widoczne")
	avatar.queue_free()


# ---------------------------------------------- to samo dziala w innej skali
func _test_cross_scale_fit() -> void:
	## Dowod, ze definicje zbroi sa niezalezne od rozmiaru rasy: ten sam
	## guard_helm zalozony na awatara 2x wiekszego ma byc dokladnie 2x wiekszy
	## i nadal siedziec na glowie.
	var small := Avatar.build_avatar({"scale": 1.0})
	var big := Avatar.build_avatar({"scale": 2.0})
	get_root().add_child(small)
	get_root().add_child(big)
	var h1 := Gear.equip(small, "helmet", Library.guard_helm())
	var h2 := Gear.equip(big, "helmet", Library.guard_helm())
	_check(h1 != null and h2 != null, "helm zaklada sie w obu skalach")
	if h1 != null and h2 != null:
		var d1: MeshInstance3D = h1.get_node_or_null("Dome")
		var d2: MeshInstance3D = h2.get_node_or_null("Dome")
		_check(d1 != null and d2 != null, "segment Dome istnieje w obu")
		if d1 != null and d2 != null:
			var ratio := d2.scale.y / maxf(d1.scale.y, 0.0001)
			_check(absf(ratio - 2.0) < 0.01,
				"ta sama definicja skaluje sie 1:1 z rasa (stosunek %.3f)" % ratio)
	small.queue_free()
	big.queue_free()


# ----------------------------------------------------------------- rasy
func _test_all_races() -> void:
	var races := Rig.get_races()
	var expected := ["purrianie", "czlowiek", "elf", "krasnolud", "ork"]
	_check(races.size() == expected.size(), "manifest wymienia dokladnie 5 ras startowych (%d)" % races.size())
	var race_ids: Array[String] = []
	for entry in races:
		race_ids.append(str(entry.get("id", "")))
	_check(race_ids == expected, "rasy maja te same ID i kolejnosc co dane gry (%s)" % str(race_ids))
	for entry in races:
		var rid := str(entry.get("id", ""))
		var spec := Rig.get_spec(rid)
		_check(not spec.is_empty(), "rasa %s ma specyfikacje" % rid)
		if spec.is_empty():
			continue
		var avatar := Avatar.build_avatar({"race": rid})
		get_root().add_child(avatar)
		# Ta sama zbroja MUSI zalozyc sie na kazda rase bez zmian.
		var count := Gear.equip_set(avatar, Library.guard_set())
		_check(count >= 12, "%s: caly komplet startowy sie zaklada (%d)" % [rid, count])
		var meshes := _collect_meshes(avatar).size()
		_check(meshes < 400, "%s: rozsadna liczba bryl (%d)" % [rid, meshes])
		avatar.queue_free()


# ------------------------------------------------------------------ pomoce
func _collect_meshes(node: Node, out: Array = []) -> Array:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_collect_meshes(child, out)
	return out


func _meshes_named(node: Node, prefix: String) -> Array:
	var out: Array = []
	for m in _collect_meshes(node):
		if str((m as Node).name).begins_with(prefix):
			out.append(m)
	return out


func _find_mesh(node: Node, mesh_name: String) -> MeshInstance3D:
	for m in _collect_meshes(node):
		if str((m as Node).name) == mesh_name:
			return m
	return null


func _all_meshes_have_visibility(meshes: Array, expected: bool) -> bool:
	for mesh in meshes:
		if (mesh as MeshInstance3D).visible != expected:
			return false
	return true


func _position_below(node: Node3D, ancestor: Node3D) -> Vector3:
	var chain: Array[Node3D] = []
	var current: Node = node
	while current != null and current != ancestor:
		if current is Node3D:
			chain.push_front(current as Node3D)
		current = current.get_parent()
	var composed := Transform3D.IDENTITY
	for item in chain:
		composed *= item.transform
	return composed.origin


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok  %s" % label)
	else:
		failures.append(label)
