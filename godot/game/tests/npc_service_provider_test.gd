extends SceneTree

const ServiceProvider := preload("res://scripts/npcs/npc_service_provider.gd")

var _checks := 0
var _failures: Array[String] = []
var _requests := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var roles := ["trainer", "recipe_merchant", "blacksmith", "general_merchant"]
	var providers: Array[Area3D] = []
	for index in range(roles.size()):
		var role_id: String = roles[index]
		var definition := {
			"stable_id": "hearthglow_%s" % role_id,
			"role_id": role_id,
			"display_name": role_id.replace("_", " ").capitalize(),
			"name_key": "service.%s.name" % role_id,
			"linked_station_id": "hearthglow_anvil" if role_id == "blacksmith" else "",
			"interaction_radius": 2.4,
			"look_seed": 100 + index,
		}
		if role_id == "blacksmith":
			definition.erase("role_id")
			definition["service_type"] = role_id
		var provider: Area3D = ServiceProvider.create(definition)
		host.add_child(provider)
		provider.position = Vector3(index * 3.0, 0.0, 0.0)
		provider.service_requested.connect(func(_stable_id: String, _role: String, _station: String) -> void: _requests += 1)
		providers.append(provider)
	await process_frame

	_check(_count_nodes(host) <= 29, "four service NPCs stay within 28 runtime nodes plus their host, including readable nameplates")
	for index in range(providers.size()):
		var provider := providers[index]
		var visual := provider.get_node_or_null("ServiceNpcVisual")
		_check(visual != null and int(visual.get_meta("draw_group_count", 99)) <= 3, "%s uses at most three MultiMesh groups" % roles[index])
		_check(visual != null and int(visual.get_meta("box_count", 0)) >= 18, "%s keeps a readable voxel silhouette" % roles[index])
		_check(not provider.is_processing(), "%s has no per-frame process callback" % roles[index])
		_check(provider.is_in_group("service_npc") and provider.is_in_group("interactable"), "%s registers as a service interactable" % roles[index])

	var blacksmith: Area3D = providers[2]
	var too_far: Dictionary = blacksmith.get_interaction_result(blacksmith.global_position + Vector3(8, 0, 0))
	_check(not bool(too_far.get("ok", true)) and str(too_far.get("reason", "")) == "too_far", "provider rejects distant interaction")
	var ready: Dictionary = blacksmith.request_interaction(blacksmith.global_position)
	_check(bool(ready.get("ok", false)) and str(ready.get("role_id", "")) == "blacksmith", "provider returns a data-driven ready interaction")
	_check(str(ready.get("linked_station_id", "")) == "hearthglow_anvil", "blacksmith exposes the linked anvil id")
	_check(_requests == 1, "successful interaction emits exactly one service request")
	var summary: Dictionary = blacksmith.get_summary()
	_check(str(summary.get("name_key", "")) == "service.blacksmith.name", "summary keeps the localization key")
	_check((summary.get("service_ids", []) as Array).has("blacksmith_link"), "service_type alias resolves the default blacksmith action")

	var first_fur := providers[0].get_node("ServiceNpcVisual/Fur") as MultiMeshInstance3D
	var second_fur := providers[1].get_node("ServiceNpcVisual/Fur") as MultiMeshInstance3D
	_check(first_fur.multimesh.mesh == second_fur.multimesh.mesh, "matching palettes share their BoxMesh resource")

	host.queue_free()
	await process_frame
	_finish()


func _count_nodes(node: Node) -> int:
	var count := 1
	for child in node.get_children():
		count += _count_nodes(child)
	return count


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append("NPC_SERVICE: %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("MYTHBOUNDS_NPC_SERVICE_OK checks=%d" % _checks)
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		print("MYTHBOUNDS_NPC_SERVICE_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		quit(1)
