extends SceneTree

const VulpinAbilities = preload("res://scripts/vulpin_abilities.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var controller: Node = VulpinAbilities.new()
	root.add_child(controller)

	_check(controller.get_ability_for_slot(1) == "vulpin_fox_step", "slot one is Fox Step")
	_check(controller.get_ability_for_slot(4) == "vulpin_steady_aim", "slot four is Steady Aim")
	_check(controller.get_ability_for_slot(9) == "", "invalid slot returns empty id")

	controller.record_basic_hit(3.0)
	_check(is_zero_approx(float(controller.cunning)), "melee-range hit builds no Cunning")
	controller.record_basic_hit(8.0)
	_check(is_equal_approx(float(controller.cunning), 12.0), "ranged hit builds 12 Cunning")
	for _index in range(20):
		controller.record_basic_hit(10.0)
	_check(is_equal_approx(float(controller.cunning), 100.0), "Cunning caps at 100")

	var source := CharacterBody3D.new()
	root.add_child(source)
	var no_resource: Node = VulpinAbilities.new()
	root.add_child(no_resource)
	var refused: Dictionary = no_resource.try_use("vulpin_steady_aim", {"source": source})
	_check(not bool(refused.get("success", false)) and str(refused.get("reason", "")) == "resource", "abilities refuse without Cunning")

	var used: Dictionary = controller.try_use("vulpin_steady_aim", {"source": source})
	_check(bool(used.get("success", false)), "Steady Aim activates with Cunning")
	_check(is_equal_approx(float(controller.cunning), 80.0), "Steady Aim spends 20 Cunning")
	_check(is_equal_approx(controller.get_outgoing_damage_multiplier(), 2.0), "armed Steady Aim doubles the next shot")
	_check(is_equal_approx(controller.get_outgoing_damage_multiplier(), 1.0), "Steady Aim is consumed after one shot")
	var blocked: Dictionary = controller.try_use("vulpin_steady_aim", {"source": source})
	_check(str(blocked.get("reason", "")) == "cooldown", "Steady Aim respects its cooldown")

	var dash_start := source.global_position
	var dashed: Dictionary = controller.try_use("vulpin_fox_step", {"source": source, "facing": Vector3(0, 0, 1)})
	_check(bool(dashed.get("success", false)) and source.global_position.distance_to(dash_start) > 4.0, "Fox Step moves the source forward")

	_check(str(controller.get_ui_snapshot().get("resource_label", "")) == "Cunning", "UI snapshot exposes the Cunning label")
	_check(bool(controller.set_specialization("vulpin_longshot")) and str(controller.specialization_id) == "vulpin_longshot", "specialization switches to Longshot")

	if failures.is_empty():
		print("MYTHBOUNDS_VULPIN_ABILITIES_OK checks=14")
	else:
		for failure in failures:
			push_error("FAIL: %s" % failure)
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
