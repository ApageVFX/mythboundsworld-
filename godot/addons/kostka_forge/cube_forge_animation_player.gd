class_name CubeForgeAnimationPlayer
extends Node

## Lightweight rigid-part animation runtime for Animation Studio exports.
## Track names are matched to Node3D names below target_root (case-insensitive).

signal animation_finished(clip_id: String)
signal animation_event(event_name: String, payload: Dictionary)

var target_root: Node3D
var animation_set: Dictionary = {}
var current_clip: Dictionary = {}
var current_time := 0.0
var playing := false

var _part_cache: Dictionary = {}
var _base_transforms: Dictionary = {}
var _previous_time := 0.0


func configure(root: Node3D, set_data: Dictionary) -> void:
	target_root = root
	animation_set = set_data
	current_clip = {}
	current_time = 0.0
	playing = false
	_part_cache.clear()
	_base_transforms.clear()
	if target_root != null:
		_cache_part("root", target_root)


func play(clip_id: String, restart := true) -> bool:
	var clip := get_clip(clip_id)
	if clip.is_empty():
		return false
	if restart or str(current_clip.get("id", "")) != clip_id:
		current_time = 0.0
		_previous_time = 0.0
	current_clip = clip
	playing = true
	_apply_pose()
	return true


func stop(reset_pose := false) -> void:
	playing = false
	if reset_pose:
		current_time = 0.0
		_apply_pose()


func get_clip(clip_id: String) -> Dictionary:
	for candidate in animation_set.get("clips", []):
		if candidate is Dictionary and str(candidate.get("id", "")) == clip_id:
			return candidate
	return {}


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if not playing or current_clip.is_empty() or target_root == null:
		return
	var duration := maxf(0.001, float(current_clip.get("duration", 1.0)))
	_previous_time = current_time
	current_time += maxf(0.0, delta)
	if current_time >= duration:
		if bool(current_clip.get("loop", false)):
			_emit_events_between(_previous_time, duration)
			current_time = fmod(current_time, duration)
			_previous_time = 0.0
		else:
			current_time = duration
			playing = false
	_emit_events_between(_previous_time, current_time)
	_apply_pose()
	if not playing:
		animation_finished.emit(str(current_clip.get("id", "")))


func _apply_pose() -> void:
	for track_value in current_clip.get("tracks", []):
		if not track_value is Dictionary:
			continue
		var track: Dictionary = track_value
		var part_name := str(track.get("part", ""))
		var part := _resolve_part(part_name)
		if part == null:
			continue
		var pose := sample_track(track, current_time)
		var base: Transform3D = _base_transforms.get(part_name, part.transform)
		part.position = base.origin + _array_to_vector3(pose.get("position", [0.0, 0.0, 0.0]))
		part.rotation_degrees = base.basis.get_euler() * 180.0 / PI + _array_to_vector3(pose.get("rotation", [0.0, 0.0, 0.0]))
		part.scale = base.basis.get_scale() * _array_to_vector3(pose.get("scale", [1.0, 1.0, 1.0]))


func _emit_events_between(from_time: float, to_time: float) -> void:
	for value in current_clip.get("events", []):
		if not value is Dictionary:
			continue
		var event: Dictionary = value
		var event_time := float(event.get("time", -1.0))
		if event_time > from_time and event_time <= to_time:
			animation_event.emit(str(event.get("name", "event")), event)


func _resolve_part(part_name: String) -> Node3D:
	if _part_cache.has(part_name):
		return _part_cache[part_name]
	if target_root == null:
		return null
	var wanted := part_name.to_lower()
	var queue: Array[Node] = [target_root]
	while not queue.is_empty():
		var node: Node = queue.pop_front()
		if node is Node3D and node.name.to_lower() == wanted:
			_cache_part(part_name, node)
			return node
		queue.append_array(node.get_children())
	_part_cache[part_name] = null
	return null


func _cache_part(part_name: String, part: Node3D) -> void:
	_part_cache[part_name] = part
	_base_transforms[part_name] = part.transform


static func sample_track(track: Dictionary, time: float) -> Dictionary:
	var keys: Array = track.get("keyframes", [])
	var neutral := {"position": [0.0, 0.0, 0.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}
	if keys.is_empty():
		return neutral
	if time <= float(keys[0].get("time", 0.0)):
		return keys[0]
	if time >= float(keys[-1].get("time", 0.0)):
		return keys[-1]
	for index in range(1, keys.size()):
		var right: Dictionary = keys[index]
		if float(right.get("time", 0.0)) < time:
			continue
		var left: Dictionary = keys[index - 1]
		var span := maxf(0.0001, float(right.get("time", 0.0)) - float(left.get("time", 0.0)))
		var weight := clampf((time - float(left.get("time", 0.0))) / span, 0.0, 1.0)
		match str(left.get("easing", "smooth")):
			"step": weight = 0.0
			"smooth": weight = weight * weight * (3.0 - 2.0 * weight)
		return {
			"position": _mix_arrays(left.get("position", neutral.position), right.get("position", neutral.position), weight),
			"rotation": _mix_arrays(left.get("rotation", neutral.rotation), right.get("rotation", neutral.rotation), weight),
			"scale": _mix_arrays(left.get("scale", neutral.scale), right.get("scale", neutral.scale), weight),
		}
	return neutral


static func _mix_arrays(left: Array, right: Array, weight: float) -> Array:
	var result: Array[float] = []
	for axis in 3:
		result.append(lerpf(float(left[axis]), float(right[axis]), weight))
	return result


static func _array_to_vector3(value: Variant) -> Vector3:
	if not value is Array or value.size() < 3:
		return Vector3.ZERO
	return Vector3(float(value[0]), float(value[1]), float(value[2]))
