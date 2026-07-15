class_name PurrianScoutQuestChain
extends Node

## Niezalezny lancuch zadan MMO: rozmowa -> akceptacja -> cele -> oddanie.
## Integracja przekazuje tylko zdarzenia gameplayu i zapisuje export_state().

signal dialogue_requested(dialogue: Dictionary)
signal quest_available(quest: Dictionary)
signal quest_accepted(quest: Dictionary)
signal quest_progressed(quest: Dictionary)
signal quest_ready_to_turn_in(quest: Dictionary)
signal quest_turned_in(quest: Dictionary, reward: Dictionary)
signal chain_completed

const SAVE_VERSION := 2
const CHAIN_ID := "szlak_zwiadowczyni"
const NPC_ID := "zwiadowczyni_mira"
const LEGACY_QUEST_COUNT := 3

const STATUS_LOCKED := "locked"
const STATUS_AVAILABLE := "available"
const STATUS_ACTIVE := "active"
const STATUS_READY := "ready_to_turn_in"
const STATUS_COMPLETED := "completed"

const QUESTS := [
	{
		"id": "mira_zielona_plaga",
		"name": "Green Menace",
		"summary": "Clear the trail leading from the camp.",
		"objective": {"event": "kill", "target_id": "lesny_slime", "required": 3, "label": "Defeat forest slimes"},
		"dialogue": {
			"offer": "Hey! Slimes have overrun the trail to camp. Can you clear three of them?",
			"progress": "The trail is still unsafe. Be careful — they attack in groups.",
			"ready": "Much quieter already! Let me know when you are ready to scout farther.",
			"complete": "Good work. You have the instincts of a true scout.",
		},
		"reward": {"xp": 60, "gold": 15, "items": [{"item_id": "mikstura_leczenia", "count": 1}]},
	},
	{
		"id": "mira_zapasy_na_szlak",
		"name": "Trail Supplies",
		"summary": "Gather wood to repair the trail signs.",
		"objective": {"event": "collect", "target_id": "galaz", "required": 3, "label": "Collect branches"},
		"dialogue": {
			"offer": "The wind broke our trail signs. Bring me three sturdy branches and we will mark the path again.",
			"progress": "Look for branches near trees and defeated creatures.",
			"ready": "These branches will do nicely. We can rebuild the signs now.",
			"complete": "The trail is readable again. Now we can move farther out.",
		},
		"reward": {"xp": 75, "gold": 20, "items": [{"item_id": "material_lniany", "count": 2}, {"item_id": "kaptur_zwiadowcy_miry", "count": 1}]},
	},
	{
		"id": "mira_stare_sanktuarium",
		"name": "Trace of the Old Sanctuary",
		"summary": "Find the stone marker at the meadow's edge.",
		"objective": {"event": "explore", "target_id": "stare_sanktuarium", "required": 1, "label": "Discover the Old Sanctuary"},
		"dialogue": {
			"offer": "An old sanctuary is marked on the map. Check whether its stone marker still stands.",
			"progress": "The sanctuary should be beyond the stone ridge, at the meadow's edge.",
			"ready": "So the map was right! This discovery opens a path beyond the meadow.",
			"complete": "Our first scouting run is complete. Next time we travel even farther.",
		},
		"reward": {"xp": 110, "gold": 30, "items": [{"item_id": "ruda_zlota", "count": 1}, {"item_id": "buty_purrianskiego_tropiciela", "count": 1}]},
	},
	{
		"id": "mira_straznik_gaju",
		"name": "Heart of the Forgotten Grove",
		"summary": "Defeat the ancient guardian hidden deep in the grove.",
		"objective": {"event": "kill", "target_id": "pradawny_straznik", "required": 1, "label": "Defeat the Ancient Guardian"},
		"dialogue": {
			"offer": "The sanctuary points toward the Forgotten Grove. An ancient guardian has awakened there. End its vigil.",
			"progress": "The guardian waits in the grove's stone arena. Watch the runic warnings before its attacks.",
			"ready": "I can feel the grove breathing calmly again. You brought proof of victory.",
			"complete": "The trail is safe. Take this gold and cloth to an anvil with the guardian core and forge the Grove Defender Amulet.",
		},
		"reward": {"xp": 220, "gold": 55, "items": [{"item_id": "ruda_zlota", "count": 2}, {"item_id": "material_lniany", "count": 4}]},
	},
]

var _states: Dictionary = {}
var _current_index := 0
var _initialized := false


func get_interaction() -> Dictionary:
	_ensure_initialized()
	var quest := get_current_quest()
	if quest.is_empty():
		var closing := _dialogue_payload("chain_complete", "The trail is safe. Return when the next scouting route is ready.", {})
		dialogue_requested.emit(closing.duplicate(true))
		return closing
	var status := str(quest.status)
	var definition: Dictionary = QUESTS[_current_index]
	var dialogue_key := "progress"
	var action := "progress"
	if status == STATUS_AVAILABLE:
		dialogue_key = "offer"
		action = "offer"
	elif status == STATUS_READY:
		dialogue_key = "ready"
		action = "turn_in"
	var text := str((definition.dialogue as Dictionary).get(dialogue_key, ""))
	var payload := _dialogue_payload(action, text, quest)
	dialogue_requested.emit(payload.duplicate(true))
	return payload


func accept_current_quest() -> Dictionary:
	_ensure_initialized()
	var state := _current_state()
	if state.is_empty() or str(state.status) != STATUS_AVAILABLE:
		return {}
	state.status = STATUS_ACTIVE
	_states[str(QUESTS[_current_index].id)] = state
	var quest := get_current_quest()
	quest_accepted.emit(quest.duplicate(true))
	return quest


func notify_event(event_type: String, target_id: String, amount: int = 1) -> Dictionary:
	_ensure_initialized()
	if amount <= 0:
		return {}
	var state := _current_state()
	if state.is_empty() or str(state.status) != STATUS_ACTIVE:
		return {}
	var definition: Dictionary = QUESTS[_current_index]
	var objective: Dictionary = definition.objective
	if str(objective.event) != event_type or str(objective.target_id) != target_id:
		return {}
	state.progress = mini(int(objective.required), int(state.progress) + amount)
	if int(state.progress) >= int(objective.required):
		state.status = STATUS_READY
	_states[str(definition.id)] = state
	var quest := get_current_quest()
	quest_progressed.emit(quest.duplicate(true))
	if str(state.status) == STATUS_READY:
		quest_ready_to_turn_in.emit(quest.duplicate(true))
	return quest


func notify_enemy_defeated(enemy_id: String, count: int = 1) -> Dictionary:
	return notify_event("kill", enemy_id, count)


func notify_item_collected(item_id: String, count: int = 1) -> Dictionary:
	return notify_event("collect", item_id, count)


func notify_location_discovered(location_id: String) -> Dictionary:
	return notify_event("explore", location_id, 1)


func turn_in_current_quest(game_state: Node = null) -> Dictionary:
	_ensure_initialized()
	var state := _current_state()
	if state.is_empty() or str(state.status) != STATUS_READY:
		return {}
	var definition: Dictionary = QUESTS[_current_index]
	state.status = STATUS_COMPLETED
	state.reward_claimed = true
	_states[str(definition.id)] = state
	var completed_quest := _quest_view(_current_index)
	var reward: Dictionary = (definition.reward as Dictionary).duplicate(true)
	_apply_reward(game_state, reward)

	_current_index += 1
	if _current_index < QUESTS.size():
		var next_id := str(QUESTS[_current_index].id)
		var next_state: Dictionary = _states[next_id]
		next_state.status = STATUS_AVAILABLE
		_states[next_id] = next_state
	quest_turned_in.emit(completed_quest.duplicate(true), reward.duplicate(true))
	if _current_index < QUESTS.size():
		quest_available.emit(get_current_quest())
	else:
		chain_completed.emit()
	return {"quest": completed_quest, "reward": reward, "next_quest": get_current_quest()}


func get_current_quest() -> Dictionary:
	_ensure_initialized()
	if _current_index < 0 or _current_index >= QUESTS.size():
		return {}
	return _quest_view(_current_index)


func get_quest(quest_id: String) -> Dictionary:
	_ensure_initialized()
	for index in range(QUESTS.size()):
		if str(QUESTS[index].id) == quest_id:
			return _quest_view(index)
	return {}


func get_marker_state() -> String:
	var quest := get_current_quest()
	if quest.is_empty():
		return "none"
	match str(quest.status):
		STATUS_AVAILABLE:
			return "offer"
		STATUS_READY:
			return "turn_in"
	return "none"


func is_chain_completed() -> bool:
	_ensure_initialized()
	return _current_index >= QUESTS.size()


func export_state() -> Dictionary:
	_ensure_initialized()
	return {
		"version": SAVE_VERSION,
		"chain_id": CHAIN_ID,
		"current_index": _current_index,
		"quests": _states.duplicate(true),
	}


func import_state(data: Dictionary) -> void:
	reset()
	if str(data.get("chain_id", CHAIN_ID)) != CHAIN_ID:
		return
	var imported_version := int(data.get("version", 0))
	_current_index = clampi(int(data.get("current_index", 0)), 0, QUESTS.size())
	var imported: Dictionary = data.get("quests", {})
	for index in range(QUESTS.size()):
		var quest_id := str(QUESTS[index].id)
		if not imported.has(quest_id) or not imported[quest_id] is Dictionary:
			continue
		var objective: Dictionary = QUESTS[index].objective
		var source: Dictionary = imported[quest_id]
		var target: Dictionary = _states[quest_id]
		target.progress = clampi(int(source.get("progress", 0)), 0, int(objective.required))
		var allowed_statuses := [STATUS_LOCKED, STATUS_AVAILABLE, STATUS_ACTIVE, STATUS_READY, STATUS_COMPLETED]
		var imported_status := str(source.get("status", target.status))
		if imported_status in allowed_statuses:
			target.status = imported_status
		target.reward_claimed = bool(source.get("reward_claimed", false))
		_states[quest_id] = target
	_migrate_completed_three_quest_chain(imported_version, imported)
	_initialized = true


func _migrate_completed_three_quest_chain(imported_version: int, imported: Dictionary) -> void:
	if imported_version >= SAVE_VERSION or _current_index < LEGACY_QUEST_COUNT:
		return
	var fourth_id := str(QUESTS[LEGACY_QUEST_COUNT].id)
	if imported.has(fourth_id):
		return
	for index in range(LEGACY_QUEST_COUNT):
		var legacy_id := str(QUESTS[index].id)
		var legacy_state: Variant = imported.get(legacy_id, {})
		if not legacy_state is Dictionary or str((legacy_state as Dictionary).get("status", "")) != STATUS_COMPLETED:
			return
	_current_index = LEGACY_QUEST_COUNT
	var fourth_state: Dictionary = _states[fourth_id]
	fourth_state.status = STATUS_AVAILABLE
	fourth_state.progress = 0
	fourth_state.reward_claimed = false
	_states[fourth_id] = fourth_state


func reset() -> void:
	_states.clear()
	_current_index = 0
	for index in range(QUESTS.size()):
		var quest_id := str(QUESTS[index].id)
		_states[quest_id] = {
			"status": STATUS_AVAILABLE if index == 0 else STATUS_LOCKED,
			"progress": 0,
			"reward_claimed": false,
		}
	_initialized = true


func _ensure_initialized() -> void:
	if not _initialized:
		reset()


func _current_state() -> Dictionary:
	if _current_index < 0 or _current_index >= QUESTS.size():
		return {}
	return _states.get(str(QUESTS[_current_index].id), {}).duplicate(true)


func _quest_view(index: int) -> Dictionary:
	var definition: Dictionary = QUESTS[index]
	var state: Dictionary = _states.get(str(definition.id), {})
	var objective: Dictionary = definition.objective
	return {
		"id": str(definition.id),
		"chain_id": CHAIN_ID,
		"giver_id": NPC_ID,
		"name": str(definition.name),
		"summary": str(definition.summary),
		"status": str(state.get("status", STATUS_LOCKED)),
		"objective": objective.duplicate(true),
		"progress": int(state.get("progress", 0)),
		"required": int(objective.required),
		"reward_claimed": bool(state.get("reward_claimed", false)),
		"reward": (definition.reward as Dictionary).duplicate(true),
	}


func _dialogue_payload(action: String, text: String, quest: Dictionary) -> Dictionary:
	return {
		"npc_id": NPC_ID,
		"speaker": "Scout Mira",
		"text": text,
		"action": action,
		"quest": quest.duplicate(true),
	}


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
