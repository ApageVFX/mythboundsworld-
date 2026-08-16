extends SceneTree

const Factory := preload("res://scripts/avatar/character_avatar_factory.gd")
const RemoteProxy := preload("res://scripts/network/remote_player_proxy.gd")
const ScoutBuilder := preload("res://scripts/npcs/purrian_scout_builder.gd")

var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node("KostkaDB")
	var avatar := Factory.build_avatar({
		"name": "UnifiedAvatar",
		"race": "purrianie",
		"body_type": 1,
		"face_index": 3,
		"hair_index": 6,
	}, database)
	root.add_child(avatar)
	_check(str(avatar.get_meta("runtime_character_source", "")) == Factory.SOURCE_V3,
		"real game data falls back from absent authored rig to procedural V3")
	_check(str(avatar.get_meta("visual_id", "")) == "purrian_rigged_voxel_avatar_v3",
		"unified factory exposes the V3 character visual")

	var equipped := {
		"weapon": "drewniany_miecz",
		"off_hand": "",
		"head": "kaptur_zwiadowcy_miry",
		"chest": "pancerz_kamiennego_zuka",
		"hands": "karwasze_runicznego_szlaku",
		"legs": "nogawice_zielonego_szlaku",
		"feet": "buty_purrianskiego_tropiciela",
		"amulet": "amulet_straznika_gaju",
		"ring_1": "pierscien_kamiennego_szlaku",
		"ring_2": "",
	}
	var attached := Factory.sync_equipment(avatar, database, equipped)
	_check(attached >= 15, "game equipment expands into fitted V3 armor pieces")
	var v3_slots: Dictionary = avatar.get_meta("equipped", {})
	for slot_id in ["helmet", "chest", "shoulder_l", "bracer_r", "glove_l",
			"legs_l", "belt", "boot_r", "ring_l"]:
		_check(v3_slots.has(slot_id), "mapped V3 slot %s is equipped" % slot_id)
	_check(avatar.find_child("Equipped_weapon_main", true, false) is MeshInstance3D,
		"authored CubeForge weapon attaches to the V3 hand socket")
	_check(avatar.find_child("GuardianAmulet", true, false) is Node3D,
		"amulet uses the shared V3 chest socket")

	var remote := RemoteProxy.new()
	root.add_child(remote)
	remote.configure(2, "Coop", Vector3.ZERO, 0.0)
	var remote_avatar := remote.get_node_or_null("RemotePurrianAvatar") as Node3D
	_check(remote_avatar != null and str(remote_avatar.get_meta("runtime_character_source", "")) == Factory.SOURCE_V3,
		"co-op proxy uses the same character factory")

	var scout := ScoutBuilder.build(null, Vector3.ZERO)
	root.add_child(scout)
	var scout_avatar := scout.get_node_or_null("Avatar") as Node3D
	_check(scout_avatar != null and str(scout_avatar.get_meta("runtime_character_source", "")) == Factory.SOURCE_V3,
		"quest NPC uses the same character factory")

	avatar.queue_free()
	remote.queue_free()
	scout.queue_free()
	await process_frame
	if failures.is_empty():
		print("MYTHBOUNDS_CHARACTER_AVATAR_FACTORY_OK checks=%d" % checks)
		quit(0)
	else:
		for failure in failures:
			push_error("FAIL: %s" % failure)
		print("MYTHBOUNDS_CHARACTER_AVATAR_FACTORY_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
