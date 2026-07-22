extends SceneTree

const ProjectileVFX = preload("res://scripts/visuals/projectile_vfx.gd")

var failures := PackedStringArray()
var finished_count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	host.name = "ProjectileVFXTestHost"
	root.add_child(host)

	var projectile := ProjectileVFX.spawn(host, Vector3(0.0, 1.0, 0.0), Vector3(3.0, 1.0, 0.0), "spirit", {"duration": 0.1, "size": 0.18})
	_check(is_instance_valid(projectile), "projectile spawns into a live parent")
	_check(projectile.get_child_count() == 3, "projectile uses a small three-mesh visual budget")
	_check(not _contains_collision_node(projectile), "projectile placeholder is visual-only and has no collision body")
	projectile._process(0.05)
	_check(is_instance_valid(projectile) and projectile.global_position.x > 0.4, "projectile advances along its configured path")
	projectile.finished.connect(func(): finished_count += 1)
	projectile._process(0.1)
	_check(finished_count == 1, "projectile emits a completion signal after arrival")
	await process_frame
	_check(not is_instance_valid(projectile), "projectile frees itself after arrival")

	var beam := ProjectileVFX.spawn_beam(host, Vector3.ZERO, Vector3(0.0, 0.0, 3.0), "lightning", {"segments": 4, "duration": 0.08})
	_check(is_instance_valid(beam) and beam.get_child_count() == 4, "beam placeholder creates the requested segment count")
	var impact := ProjectileVFX.spawn_impact(host, Vector3(1.0, 0.4, 1.0), "fire", {"cubes": 5})
	_check(is_instance_valid(impact) and impact.get_child_count() == 5, "impact placeholder creates cheap voxel sparks")
	var ring := ProjectileVFX.spawn_ring(host, Vector3(0.0, 0.1, 0.0), "water", {"duration": 0.08})
	_check(is_instance_valid(ring) and ring.get_child_count() == 1, "ring placeholder creates one fading mesh")

	beam.queue_free()
	impact.queue_free()
	ring.queue_free()
	await process_frame
	_check(not is_instance_valid(beam), "beam frees itself after its short lifetime")
	_check(not is_instance_valid(impact), "impact frees itself after its short lifetime")
	_check(not is_instance_valid(ring), "ring frees itself after its short lifetime")

	host.queue_free()
	_finish()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _contains_collision_node(node: Node) -> bool:
	if node is CollisionObject3D or node is CollisionShape3D:
		return true
	for child in node.get_children():
		if _contains_collision_node(child):
			return true
	return false


func _finish() -> void:
	if failures.is_empty():
		print("CUBEFORGE_PROJECTILE_VFX_OK")
		quit(0)
	else:
		push_error("CUBEFORGE_PROJECTILE_VFX_FAILED: %s" % failures)
		quit(1)
