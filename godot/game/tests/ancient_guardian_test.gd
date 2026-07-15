extends SceneTree

const AncientGuardian = preload("res://scripts/ancient_guardian.gd")
const AncientGuardianVisual = preload("res://scripts/visuals/ancient_guardian_visual.gd")

class DamageTarget extends Node3D:
	var damage_taken := 0.0

	func take_damage(amount: float) -> void:
		damage_taken += amount


var failures: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_visual_contract()
	await _test_boss_contract_and_attacks()
	await _test_deterministic_snapshot()
	if failures.is_empty():
		print("CUBEFORGE_ANCIENT_GUARDIAN_OK")
		quit(0)
	else:
		print("CUBEFORGE_ANCIENT_GUARDIAN_FAILED: ", failures)
		quit(1)


func _test_visual_contract() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var visual := AncientGuardianVisual.build(host)
	_check(str(visual.get_meta("visual_id")) == "ancient_guardian_voxel_v1", "boss exposes a stable visual ID")
	_check(int(visual.get_meta("voxel_count", 0)) >= 300, "boss has a readable detailed voxel silhouette")
	_check(int(visual.get_meta("draw_group_count", 99)) <= 5, "voxel body stays within five MultiMesh draw groups")
	_check(visual.get_node_or_null("Rune") is MultiMeshInstance3D, "flat rune markings are a voxel draw group")
	AncientGuardianVisual.show_slam_telegraph(visual, true, Vector3(2.0, 0.0, 3.0), 2.2)
	_check(bool(visual.get_meta("slam_telegraph_active", false)), "slam ground telegraph can be shown")
	_check(visual.get_node("SlamTelegraph").visible, "slam telegraph has a visible lightweight mesh")
	AncientGuardianVisual.show_beam_telegraph(visual, true, Vector3.ZERO, Vector3.FORWARD, 7.5, 1.25)
	_check(bool(visual.get_meta("beam_telegraph_active", false)), "beam lane telegraph can be shown")
	AncientGuardianVisual.clear_telegraphs(visual)
	_check(not visual.get_node("SlamTelegraph").visible and not visual.get_node("BeamTelegraph").visible, "telegraphs clear together")
	AncientGuardianVisual.set_phase(visual, 2)
	_check(visual.get_node("PhaseTwoAura").visible and int(visual.get_meta("phase")) == 2, "phase two has a cheap visible aura")
	host.queue_free()


func _test_boss_contract_and_attacks() -> void:
	var boss := CharacterBody3D.new()
	boss.name = "AncientGuardianContractTest"
	boss.set_script(AncientGuardian)
	root.add_child(boss)
	var target := DamageTarget.new()
	root.add_child(target)
	target.global_position = Vector3(0.0, 0.0, 3.0)
	await process_frame
	_check(boss.get_enemy_id() == "pradawny_straznik", "boss exposes the public enemy ID")
	_check(boss.is_in_group("enemies") and boss.is_in_group("dungeon_bosses"), "boss joins enemy and dungeon boss groups")
	_check(boss.get_node_or_null("AncientGuardianVoxelVisual") != null, "boss builds its standalone voxel visual")
	var creature_data: Dictionary = boss.get_node("/root/KostkaDB").get_entry("creatures", boss.get_enemy_id())
	_check(not creature_data.is_empty() and is_equal_approx(boss.max_health, float(creature_data.health)), "boss health is loaded from the creature database")
	_check(not creature_data.is_empty() and is_equal_approx(boss.contact_damage, float(creature_data.damage)), "boss contact damage is loaded from the creature database")
	var drops: Array[Dictionary] = boss.get_default_drops()
	_check(drops.size() == 1 and str(drops[0].item_id) == "rdzen_straznika", "boss exposes the required fallback drop")

	var health_events: Array = []
	var phases: Array[int] = []
	var telegraphs: Array[String] = []
	boss.health_changed.connect(func(current: float, maximum: float): health_events.append([current, maximum]))
	boss.phase_changed.connect(func(phase: int): phases.append(phase))
	boss.attack_telegraphed.connect(func(attack_id: String, _position: Vector3, _direction: Vector3, _duration: float, _size: float): telegraphs.append(attack_id))

	boss.target = target
	boss.advance_combat_for_test(0.01)
	_check(boss.get_combat_state_name() == "windup_slam", "phase one starts with a readable slam windup")
	_check(boss.get_combat_snapshot().active_telegraph == boss.SLAM_ID, "snapshot identifies the active slam telegraph")
	_check(boss.get_node("AncientGuardianVoxelVisual/SlamTelegraph").visible, "combat state displays the slam marker")
	boss.advance_combat_for_test(0.8)
	_check(target.damage_taken >= boss.slam_damage, "telegraphed slam damages a target that remains in its circle")
	_check(not boss.get_node("AncientGuardianVoxelVisual/SlamTelegraph").visible, "slam marker clears before damage recovery")

	boss.take_damage(boss.max_health * 0.5, boss.global_position)
	_check(boss.get_phase() == 2 and phases == [2], "health threshold enters phase two exactly once")
	_check(health_events.size() == 1 and is_equal_approx(float(health_events[0][0]), boss.max_health * 0.5), "damage emits HUD-compatible health values")
	_check(boss.get_node("AncientGuardianVoxelVisual/PhaseTwoAura").visible, "phase transition enables its visual cue")
	boss.advance_combat_for_test(0.9)
	boss.advance_combat_for_test(0.3)
	_check(boss.get_combat_state_name() == "windup_beam", "phase two introduces the beam lane attack")
	_check(boss.get_node("AncientGuardianVoxelVisual/BeamTelegraph").visible, "beam windup displays a lane marker")
	var damage_before_beam := target.damage_taken
	boss.advance_combat_for_test(0.7)
	_check(target.damage_taken >= damage_before_beam + boss.beam_damage, "beam damages a target inside its announced lane")
	_check(telegraphs.size() == 2 and telegraphs[0] == boss.SLAM_ID and telegraphs[1] == boss.BEAM_ID, "attack signal reports the deterministic slam then beam sequence")

	var defeat_payload: Array = []
	boss.defeated.connect(func(position: Vector3, loot_table: String, xp: int): defeat_payload.append([position, loot_table, xp]))
	boss.take_damage(9999.0, boss.global_position)
	_check(defeat_payload.size() == 1, "lethal damage emits one slime-compatible defeated signal")
	_check(defeat_payload.size() == 1 and str(defeat_payload[0][1]) == "ancient_guardian_loot" and int(defeat_payload[0][2]) == 360, "defeat payload identifies boss loot and XP")
	_check(health_events.size() == 2 and is_zero_approx(float(health_events[-1][0])), "lethal damage emits zero health for the boss HUD")
	target.queue_free()
	await process_frame


func _test_deterministic_snapshot() -> void:
	var boss_a := CharacterBody3D.new()
	var boss_b := CharacterBody3D.new()
	boss_a.set_script(AncientGuardian)
	boss_b.set_script(AncientGuardian)
	root.add_child(boss_a)
	root.add_child(boss_b)
	boss_b.global_position = Vector3(10.0, 0.0, 0.0)
	var target_a := DamageTarget.new()
	var target_b := DamageTarget.new()
	root.add_child(target_a)
	root.add_child(target_b)
	target_a.global_position = Vector3(0.0, 0.0, 4.0)
	target_b.global_position = Vector3(10.0, 0.0, 4.0)
	await process_frame
	boss_a.take_damage(boss_a.max_health * 0.5, boss_a.global_position)
	boss_b.take_damage(boss_b.max_health * 0.5, boss_b.global_position)
	boss_a.target = target_a
	boss_b.target = target_b
	for delta in [0.01, 0.2, 0.17]:
		boss_a.advance_combat_for_test(delta)
		boss_b.advance_combat_for_test(delta)
	var snapshot_a: Dictionary = boss_a.get_combat_snapshot()
	var snapshot_b: Dictionary = boss_b.get_combat_snapshot()
	_check(snapshot_a == snapshot_b, "identical inputs produce an identical combat snapshot")
	_check(snapshot_a.state == "windup_beam" and snapshot_a.active_telegraph == boss_a.BEAM_ID, "snapshot exposes deterministic phase-two state")
	boss_a.queue_free()
	boss_b.queue_free()
	target_a.queue_free()
	target_b.queue_free()
	await process_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
