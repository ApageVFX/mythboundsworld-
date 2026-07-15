class_name MythboundsQuestJournal
extends Node

## Data-driven quest journal shared by village NPCs and gameplay systems.
## Quest definitions come from CubeForge. Runtime code only reports stable events.

signal dialogue_requested(dialogue: Dictionary)
signal quest_available(quest: Dictionary)
signal quest_accepted(quest: Dictionary)
signal quest_progressed(quest: Dictionary)
signal quest_ready_to_turn_in(quest: Dictionary)
signal quest_turned_in(quest: Dictionary, reward: Dictionary)
signal chapter_completed(chain_id: String)
signal chain_completed

const SAVE_VERSION := 1
const JOURNAL_ID := "mythbounds_quest_journal"

const STATUS_LOCKED := "locked"
const STATUS_AVAILABLE := "available"
const STATUS_ACTIVE := "active"
const STATUS_READY := "ready_to_turn_in"
const STATUS_COMPLETED := "completed"
const VALID_STATUSES := [STATUS_LOCKED, STATUS_AVAILABLE, STATUS_ACTIVE, STATUS_READY, STATUS_COMPLETED]

const EVENT_ALIASES := {
	"kill": "kill",
	"collect": "collect",
	"explore": "explore",
	"talk": "talk",
	"craft": "craft",
	"purchase": "purchase",
	"gather_resource": "gather_resource",
	"place_camp": "place_camp",
	"encounter": "encounter",
}

var _definitions: Dictionary = {}
var _ordered_ids: Array[String] = []
var _states: Dictionary = {}
var _npc_names: Dictionary = {}
var _last_interaction_quest_id := ""
var _configured := false


func configure(definitions: Array, npc_names: Dictionary = {}) -> Dictionary:
	_definitions.clear()
	_ordered_ids.clear()
	_npc_names = npc_names.duplicate(true)
	var skipped := 0
	for value in definitions:
		if not value is Dictionary:
			skipped += 1
			continue
		var normalized := _normalize_definition(value)
		var quest_id := str(normalized.get("id", ""))
		if quest_id.is_empty() or _definitions.has(quest_id):
			skipped += 1
			continue
		_definitions[quest_id] = normalized
		_ordered_ids.append(quest_id)
	_ordered_ids.sort_custom(_sort_quest_ids)
	_configured = true
	reset()
	return {"success": not _ordered_ids.is_empty(), "loaded": _ordered_ids.size(), "skipped": skipped}


func reset() -> void:
	_states.clear()
	_last_interaction_quest_id = ""
	for quest_id in _ordered_ids:
		var definition: Dictionary = _definitions[quest_id]
		var prerequisite := str(definition.get("prerequisite_quest_id", ""))
		_states[quest_id] = {
			"status": STATUS_AVAILABLE if prerequisite.is_empty() else STATUS_LOCKED,
			"progress": 0,
			"reward_claimed": false,
		}


func get_interaction(npc_id: String) -> Dictionary:
	if not _configured or npc_id.is_empty():
		return {}
	var quest_id := _find_interaction_quest(npc_id)
	if quest_id.is_empty():
		return {}
	_last_interaction_quest_id = quest_id
	var quest := get_quest(quest_id)
	var definition: Dictionary = _definitions[quest_id]
	var status := str(quest.get("status", ""))
	var action := "progress"
	var dialogue_key := "dialogue_progress"
	if status == STATUS_AVAILABLE:
		action = "offer"
		dialogue_key = "dialogue_offer"
	elif status == STATUS_READY:
		action = "turn_in"
		dialogue_key = "dialogue_ready"
	var fallback := str(definition.get("description", quest.get("summary", "")))
	var payload := {
		"npc_id": npc_id,
		"speaker": _npc_display_name(npc_id),
		"text": str(definition.get(dialogue_key, fallback)),
		"action": action,
		"quest": quest.duplicate(true),
	}
	dialogue_requested.emit(payload.duplicate(true))
	return payload


func accept_quest(quest_id: String) -> Dictionary:
	if not _states.has(quest_id):
		return {}
	var state: Dictionary = (_states[quest_id] as Dictionary).duplicate(true)
	if str(state.get("status", "")) != STATUS_AVAILABLE:
		return {}
	state["status"] = STATUS_ACTIVE
	_states[quest_id] = state
	var quest := get_quest(quest_id)
	quest_accepted.emit(quest.duplicate(true))
	return quest


func accept_current_quest() -> Dictionary:
	var quest_id := _last_interaction_quest_id
	if quest_id.is_empty() or str((_states.get(quest_id, {}) as Dictionary).get("status", "")) != STATUS_AVAILABLE:
		var current := get_current_quest()
		quest_id = str(current.get("id", ""))
	return accept_quest(quest_id)


func notify_event(event_type: String, target_id: String, amount: int = 1) -> Dictionary:
	if amount <= 0:
		return {}
	var canonical_event := str(EVENT_ALIASES.get(event_type.strip_edges().to_lower(), ""))
	if canonical_event.is_empty() or target_id.is_empty():
		return {}
	var changed: Array[Dictionary] = []
	for quest_id in _ordered_ids:
		var state: Dictionary = (_states.get(quest_id, {}) as Dictionary).duplicate(true)
		if str(state.get("status", "")) != STATUS_ACTIVE:
			continue
		var definition: Dictionary = _definitions[quest_id]
		if str(definition.get("kind", "")) != canonical_event:
			continue
		var expected_target := str(definition.get("target", ""))
		if expected_target != "*" and expected_target != target_id:
			continue
		var required := int(definition.get("target_count", 1))
		state["progress"] = mini(required, int(state.get("progress", 0)) + amount)
		if int(state.progress) >= required:
			state["status"] = STATUS_READY
		_states[quest_id] = state
		var quest := get_quest(quest_id)
		changed.append(quest)
		quest_progressed.emit(quest.duplicate(true))
		if str(state.status) == STATUS_READY:
			quest_ready_to_turn_in.emit(quest.duplicate(true))
	if changed.is_empty():
		return {}
	return changed[0].duplicate(true) if changed.size() == 1 else {"quests": changed.duplicate(true)}


func notify_enemy_defeated(enemy_id: String, count: int = 1) -> Dictionary:
	return notify_event("kill", enemy_id, count)


func notify_item_collected(item_id: String, count: int = 1) -> Dictionary:
	return notify_event("collect", item_id, count)


func notify_location_discovered(location_id: String) -> Dictionary:
	return notify_event("explore", location_id, 1)


func turn_in_quest(quest_id: String, game_state: Node = null) -> Dictionary:
	if not _states.has(quest_id):
		return {}
	var state: Dictionary = (_states[quest_id] as Dictionary).duplicate(true)
	if str(state.get("status", "")) != STATUS_READY:
		return {}
	var definition: Dictionary = _definitions[quest_id]
	state["status"] = STATUS_COMPLETED
	state["reward_claimed"] = true
	_states[quest_id] = state
	var completed_quest := get_quest(quest_id)
	var reward: Dictionary = (definition.get("reward", {}) as Dictionary).duplicate(true)
	_apply_reward(game_state, reward)
	var newly_available := _unlock_eligible_quests()
	quest_turned_in.emit(completed_quest.duplicate(true), reward.duplicate(true))
	for next_quest in newly_available:
		quest_available.emit((next_quest as Dictionary).duplicate(true))
	var chain_id := str(definition.get("chain_id", ""))
	if _is_chapter_completed(chain_id):
		chapter_completed.emit(chain_id)
	if is_chain_completed():
		chain_completed.emit()
	return {
		"quest": completed_quest,
		"reward": reward,
		"next_quest": newly_available[0].duplicate(true) if not newly_available.is_empty() else {},
	}


func turn_in_current_quest(game_state: Node = null) -> Dictionary:
	var quest_id := _last_interaction_quest_id
	if quest_id.is_empty() or str((_states.get(quest_id, {}) as Dictionary).get("status", "")) != STATUS_READY:
		var current := get_current_quest()
		quest_id = str(current.get("id", ""))
	return turn_in_quest(quest_id, game_state)


func get_current_quest() -> Dictionary:
	for preferred_status in [STATUS_READY, STATUS_ACTIVE, STATUS_AVAILABLE]:
		for quest_id in _ordered_ids:
			if str((_states.get(quest_id, {}) as Dictionary).get("status", "")) == preferred_status:
				return get_quest(quest_id)
	return {}


func get_active_quests() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for quest_id in _ordered_ids:
		if str((_states.get(quest_id, {}) as Dictionary).get("status", "")) == STATUS_ACTIVE:
			result.append(get_quest(quest_id))
	return result


func get_quest(quest_id: String) -> Dictionary:
	if not _definitions.has(quest_id):
		return {}
	var definition: Dictionary = _definitions[quest_id]
	var state: Dictionary = _states.get(quest_id, {})
	var required := int(definition.get("target_count", 1))
	var giver_id := str(definition.get("giver_npc_id", ""))
	var turn_in_id := str(definition.get("turn_in_npc_id", giver_id))
	return {
		"id": quest_id,
		"chain_id": str(definition.get("chain_id", "")),
		"sequence_number": int(definition.get("sequence_number", 0)),
		"giver_id": giver_id,
		"giver_name": _npc_display_name(giver_id),
		"turn_in_id": turn_in_id,
		"turn_in_name": _npc_display_name(turn_in_id),
		"name": str(definition.get("name", quest_id)),
		"summary": str(definition.get("description", "")),
		"status": str(state.get("status", STATUS_LOCKED)),
		"objective": {
			"event": str(definition.get("kind", "")),
			"target_id": str(definition.get("target", "")),
			"required": required,
			"label": str(definition.get("objective_label", _default_objective_label(definition))),
		},
		"progress": int(state.get("progress", 0)),
		"required": required,
		"reward_claimed": bool(state.get("reward_claimed", false)),
		"reward": (definition.get("reward", {}) as Dictionary).duplicate(true),
	}


func get_marker_state(npc_id: String = "zwiadowczyni_mira") -> String:
	for quest_id in _ordered_ids:
		var definition: Dictionary = _definitions[quest_id]
		var status := str((_states.get(quest_id, {}) as Dictionary).get("status", ""))
		if status == STATUS_READY and str(definition.get("turn_in_npc_id", "")) == npc_id:
			return "turn_in"
	for quest_id in _ordered_ids:
		var definition: Dictionary = _definitions[quest_id]
		var status := str((_states.get(quest_id, {}) as Dictionary).get("status", ""))
		if status == STATUS_AVAILABLE and str(definition.get("giver_npc_id", "")) == npc_id:
			return "offer"
	return "none"


func is_quest_active(quest_id: String) -> bool:
	return str((_states.get(quest_id, {}) as Dictionary).get("status", "")) == STATUS_ACTIVE


func is_chain_completed() -> bool:
	if _ordered_ids.is_empty():
		return false
	for quest_id in _ordered_ids:
		if str((_states.get(quest_id, {}) as Dictionary).get("status", "")) != STATUS_COMPLETED:
			return false
	return true


func export_state() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"journal_id": JOURNAL_ID,
		"last_focus_id": _last_interaction_quest_id,
		"quests": _states.duplicate(true),
	}


func import_state(data: Dictionary) -> void:
	reset()
	if data.is_empty():
		return
	var imported: Variant = data.get("quests", {})
	if not imported is Dictionary:
		return
	for quest_id in _ordered_ids:
		if not (imported as Dictionary).has(quest_id) or not (imported as Dictionary)[quest_id] is Dictionary:
			continue
		var source: Dictionary = (imported as Dictionary)[quest_id]
		var definition: Dictionary = _definitions[quest_id]
		var target: Dictionary = (_states[quest_id] as Dictionary).duplicate(true)
		var imported_status := str(source.get("status", target.status))
		if imported_status in VALID_STATUSES:
			target["status"] = imported_status
		target["progress"] = clampi(int(source.get("progress", 0)), 0, int(definition.get("target_count", 1)))
		target["reward_claimed"] = bool(source.get("reward_claimed", false))
		_states[quest_id] = target
	_last_interaction_quest_id = str(data.get("last_focus_id", ""))
	_unlock_eligible_quests(false)


func _find_interaction_quest(npc_id: String) -> String:
	for desired_status in [STATUS_READY, STATUS_AVAILABLE, STATUS_ACTIVE]:
		for quest_id in _ordered_ids:
			var definition: Dictionary = _definitions[quest_id]
			var status := str((_states.get(quest_id, {}) as Dictionary).get("status", ""))
			if status != desired_status:
				continue
			if desired_status == STATUS_READY and str(definition.get("turn_in_npc_id", "")) == npc_id:
				return quest_id
			if desired_status == STATUS_AVAILABLE and str(definition.get("giver_npc_id", "")) == npc_id:
				return quest_id
			if desired_status == STATUS_ACTIVE and npc_id in [str(definition.get("giver_npc_id", "")), str(definition.get("turn_in_npc_id", ""))]:
				return quest_id
	return ""


func _unlock_eligible_quests(emit_signals: bool = true) -> Array[Dictionary]:
	var unlocked: Array[Dictionary] = []
	for quest_id in _ordered_ids:
		var state: Dictionary = (_states.get(quest_id, {}) as Dictionary).duplicate(true)
		if str(state.get("status", "")) != STATUS_LOCKED:
			continue
		var definition: Dictionary = _definitions[quest_id]
		var prerequisite := str(definition.get("prerequisite_quest_id", ""))
		if prerequisite.is_empty() or str((_states.get(prerequisite, {}) as Dictionary).get("status", "")) == STATUS_COMPLETED:
			state["status"] = STATUS_AVAILABLE
			_states[quest_id] = state
			unlocked.append(get_quest(quest_id))
	if emit_signals:
		return unlocked
	return unlocked


func _is_chapter_completed(chain_id: String) -> bool:
	if chain_id.is_empty():
		return false
	var found := false
	for quest_id in _ordered_ids:
		var definition: Dictionary = _definitions[quest_id]
		if str(definition.get("chain_id", "")) != chain_id:
			continue
		found = true
		if str((_states.get(quest_id, {}) as Dictionary).get("status", "")) != STATUS_COMPLETED:
			return false
	return found


func _normalize_definition(source: Dictionary) -> Dictionary:
	var quest_id := str(source.get("id", "")).strip_edges().to_lower()
	var kind := str(EVENT_ALIASES.get(str(source.get("kind", "")).strip_edges().to_lower(), ""))
	var giver_id := str(source.get("giver_npc_id", "")).strip_edges().to_lower()
	var turn_in_id := str(source.get("turn_in_npc_id", giver_id)).strip_edges().to_lower()
	if quest_id.is_empty() or kind.is_empty() or giver_id.is_empty() or turn_in_id.is_empty():
		return {}
	return {
		"id": quest_id,
		"chain_id": str(source.get("chain_id", "legacy_scout_trail")).strip_edges().to_lower(),
		"chain_priority": maxi(0, int(source.get("chain_priority", 100))),
		"sequence_number": maxi(0, int(source.get("sequence_number", 0))),
		"name": str(source.get("name", quest_id)),
		"description": str(source.get("description", "")),
		"objective_label": str(source.get("objective_label", "")),
		"giver_npc_id": giver_id,
		"turn_in_npc_id": turn_in_id,
		"prerequisite_quest_id": str(source.get("prerequisite_quest_id", "")).strip_edges().to_lower(),
		"next_quest": str(source.get("next_quest", "")).strip_edges().to_lower(),
		"kind": kind,
		"target": str(source.get("target", "")).strip_edges().to_lower(),
		"target_count": maxi(1, int(source.get("target_count", 1))),
		"dialogue_offer": str(source.get("dialogue_offer", source.get("description", ""))),
		"dialogue_progress": str(source.get("dialogue_progress", source.get("description", ""))),
		"dialogue_ready": str(source.get("dialogue_ready", "The task is complete. Let us settle the reward.")),
		"dialogue_complete": str(source.get("dialogue_complete", "Well done.")),
		"reward": {
			"xp": maxi(0, int(source.get("reward_xp", 0))),
			"gold": maxi(0, int(source.get("reward_gold", 0))),
			"items": _parse_reward_items(source.get("reward_items", "")),
		},
	}


func _parse_reward_items(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if value is Array:
		for entry in value:
			if entry is Dictionary and not str((entry as Dictionary).get("item_id", "")).is_empty():
				result.append({"item_id": str((entry as Dictionary).item_id), "count": maxi(1, int((entry as Dictionary).get("count", 1)))})
		return result
	for token in str(value).replace("\n", ",").split(",", false):
		var item_id := token.strip_edges().to_lower()
		if not item_id.is_empty():
			result.append({"item_id": item_id, "count": 1})
	return result


func _sort_quest_ids(left: String, right: String) -> bool:
	var a: Dictionary = _definitions[left]
	var b: Dictionary = _definitions[right]
	var a_priority := int(a.get("chain_priority", 100))
	var b_priority := int(b.get("chain_priority", 100))
	if a_priority != b_priority:
		return a_priority < b_priority
	var a_sequence := int(a.get("sequence_number", 0))
	var b_sequence := int(b.get("sequence_number", 0))
	if a_sequence != b_sequence:
		return a_sequence < b_sequence
	return left < right


func _npc_display_name(npc_id: String) -> String:
	return str(_npc_names.get(npc_id, npc_id.replace("_", " ").capitalize()))


func _default_objective_label(definition: Dictionary) -> String:
	var target := str(definition.get("target", "objective")).replace("_", " ").capitalize()
	match str(definition.get("kind", "")):
		"kill": return "Defeat %s" % target
		"collect": return "Collect %s" % target
		"explore": return "Discover %s" % target
		"purchase": return "Purchase %s" % target
		"gather_resource": return "Gather from %s" % target
		"place_camp": return "Place %s" % target
		"encounter": return "Resolve %s" % target
	return target


func _apply_reward(game_state: Node, reward: Dictionary) -> void:
	if game_state == null:
		return
	if game_state.has_method("apply_quest_reward"):
		game_state.apply_quest_reward(reward)
		return
	if "gold" in game_state:
		game_state.gold = int(game_state.gold) + int(reward.get("gold", 0))
	if game_state.has_method("gain_xp"):
		game_state.gain_xp(int(reward.get("xp", 0)))
	if game_state.has_method("add_item"):
		for item in reward.get("items", []):
			game_state.add_item(str(item.get("item_id", "")), int(item.get("count", 1)))
	if game_state.has_signal("state_changed"):
		game_state.state_changed.emit()
