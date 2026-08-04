class_name MythboundsPatrolTacticsController
extends Node

## One low-frequency coordinator owns decisions shared by a three-member patrol.
## Members keep their local movement and attacks, while this node chooses one
## focus target, evaluates retreat and exposes readable combat signals.

signal tactic_changed(group_id: String, previous_mode: String, next_mode: String, reason: String)
signal focus_target_changed(group_id: String, target: Node3D)
signal ability_ordered(group_id: String, member_id: String, ability_id: String, target_position: Vector3)
signal retreat_started(group_id: String, exit_position: Vector3)
signal encounter_resolved(group_id: String, outcome: String, survivors: int)

const VALID_MODES := ["forming", "engage", "retreat", "resolved"]
const TICK_SECONDS := 0.25

var group_id := "rest_patrol"
var tactic_profile := "coordinated_patrol"
var retreat_health_ratio := 0.28
var retreat_member_count := 1
var retreat_timeout_seconds := 8.0
var focus_range := 18.0
var anchor := Vector3.ZERO
var mode := "forming"
var focus_target: Node3D

var _members: Array[Node] = []
var _initial_member_count := 0
var _tick_accumulator := 0.0
var _retreat_elapsed := 0.0
var _retreat_exit := Vector3.ZERO
var _retreated_count := 0
var _active := false
var _resolved := false


func _ready() -> void:
	add_to_group("patrol_tactics_controller")
	set_process(_active)


func configure(data: Dictionary) -> void:
	group_id = str(data.get("group_id", group_id)).strip_edges()
	if group_id.is_empty():
		group_id = "rest_patrol"
	tactic_profile = str(data.get("tactic_profile", tactic_profile)).strip_edges().to_lower()
	retreat_health_ratio = clampf(float(data.get("retreat_health_ratio", retreat_health_ratio)), 0.05, 0.9)
	retreat_member_count = clampi(int(data.get("retreat_member_count", retreat_member_count)), 0, 2)
	retreat_timeout_seconds = clampf(float(data.get("retreat_timeout_seconds", retreat_timeout_seconds)), 2.0, 20.0)
	focus_range = clampf(float(data.get("focus_range", focus_range)), 6.0, 40.0)


func register_member(member: Node) -> bool:
	if not is_instance_valid(member) or member in _members:
		return false
	if str(member.get("patrol_group_id")) != group_id:
		return false
	_members.append(member)
	if member.has_signal("ability_used"):
		member.connect("ability_used", Callable(self, "_on_member_ability_used"))
	if member.has_signal("retreated"):
		member.connect("retreated", Callable(self, "_on_member_retreated"))
	return true


func activate(target: Node3D, encounter_anchor: Vector3) -> bool:
	_prune_members()
	if _members.is_empty() or tactic_profile != "coordinated_patrol":
		return false
	anchor = encounter_anchor
	_initial_member_count = _members.size()
	_active = true
	_resolved = false
	_retreated_count = 0
	set_process(true)
	_set_focus_target(target)
	_set_mode("engage", "patrol_ready")
	_push_orders()
	return true


func advance(delta: float) -> void:
	if not _active or _resolved:
		return
	_prune_members()
	if _members.is_empty():
		_resolve("retreated" if mode == "retreat" else "defeated")
		return
	if mode == "retreat":
		_retreat_elapsed += maxf(0.0, delta)
		if _retreat_elapsed >= retreat_timeout_seconds:
			for member in _members:
				if is_instance_valid(member) and member.has_method("complete_retreat"):
					member.call("complete_retreat")
			_prune_members()
			if _members.is_empty():
				_resolve("retreated")
		return
	if not is_instance_valid(focus_target):
		_set_focus_target(_find_focus_target())
	if _should_retreat():
		_begin_retreat("group_pressure")
		return
	_push_orders()


func force_retreat(reason: String = "scripted") -> bool:
	if not _active or _resolved or mode == "retreat":
		return false
	_begin_retreat(reason)
	return true


func get_runtime_snapshot() -> Dictionary:
	_prune_members()
	var member_rows: Array[Dictionary] = []
	for member in _members:
		if member.has_method("get_runtime_snapshot"):
			member_rows.append(member.call("get_runtime_snapshot"))
	return {
		"group_id": group_id,
		"profile": tactic_profile,
		"mode": mode,
		"member_count": _members.size(),
		"initial_member_count": _initial_member_count,
		"average_health_ratio": _average_health_ratio(),
		"focus_target_id": focus_target.get_instance_id() if is_instance_valid(focus_target) else 0,
		"retreat_exit": _retreat_exit,
		"retreat_elapsed": _retreat_elapsed,
		"members": member_rows,
	}


func get_member_count() -> int:
	_prune_members()
	return _members.size()


func _process(delta: float) -> void:
	_tick_accumulator += delta
	if _tick_accumulator < TICK_SECONDS:
		return
	var elapsed := _tick_accumulator
	_tick_accumulator = 0.0
	advance(elapsed)


func _should_retreat() -> bool:
	if _members.size() <= retreat_member_count and _members.size() < _initial_member_count:
		return true
	return _average_health_ratio() <= retreat_health_ratio


func _average_health_ratio() -> float:
	if _members.is_empty():
		return 0.0
	var total := 0.0
	var counted := 0
	for member in _members:
		if not is_instance_valid(member) or member.is_queued_for_deletion():
			continue
		total += clampf(float(member.get("health")) / maxf(1.0, float(member.get("max_health"))), 0.0, 1.0)
		counted += 1
	return total / float(maxi(1, counted))


func _begin_retreat(reason: String) -> void:
	var away := Vector3(0.0, 0.0, 1.0)
	if is_instance_valid(focus_target):
		away = anchor - focus_target.global_position
		away.y = 0.0
		if away.length_squared() < 0.01:
			away = Vector3(0.0, 0.0, 1.0)
		else:
			away = away.normalized()
	_retreat_exit = anchor + away * 14.0
	_retreat_elapsed = 0.0
	_set_mode("retreat", reason)
	_push_orders()
	retreat_started.emit(group_id, _retreat_exit)


func _push_orders() -> void:
	for member in _members:
		if not is_instance_valid(member):
			continue
		if member.has_method("set_shared_target"):
			member.call("set_shared_target", focus_target)
		if member.has_method("set_tactical_order"):
			member.call("set_tactical_order", mode, _retreat_exit, retreat_timeout_seconds)


func _set_focus_target(value: Node3D) -> void:
	if value == focus_target:
		return
	focus_target = value
	focus_target_changed.emit(group_id, focus_target)


func _find_focus_target() -> Node3D:
	if not is_inside_tree():
		return null
	var nearest: Node3D
	var nearest_distance := focus_range
	for value in get_tree().get_nodes_in_group("player"):
		var candidate := value as Node3D
		if not is_instance_valid(candidate):
			continue
		var distance := candidate.global_position.distance_to(anchor)
		if distance <= nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest


func _set_mode(next_mode: String, reason: String) -> void:
	if next_mode not in VALID_MODES or next_mode == mode:
		return
	var previous := mode
	mode = next_mode
	tactic_changed.emit(group_id, previous, mode, reason)


func _prune_members() -> void:
	var active_members: Array[Node] = []
	for member in _members:
		if is_instance_valid(member) and not member.is_queued_for_deletion() and float(member.get("health")) > 0.0:
			active_members.append(member)
	_members = active_members


func _on_member_ability_used(member_id: String, _class_id: String, ability_id: String, target_position: Vector3) -> void:
	ability_ordered.emit(group_id, member_id, ability_id, target_position)


func _on_member_retreated(_member_id: String) -> void:
	_retreated_count += 1
	call_deferred("_check_retreat_resolution")


func _check_retreat_resolution() -> void:
	_prune_members()
	if mode == "retreat" and _members.is_empty():
		_resolve("retreated")


func _resolve(outcome: String) -> void:
	if _resolved:
		return
	_resolved = true
	_active = false
	set_process(false)
	_set_mode("resolved", outcome)
	encounter_resolved.emit(group_id, outcome, _retreated_count if outcome == "retreated" else _members.size())
	call_deferred("queue_free")
