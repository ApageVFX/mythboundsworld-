extends Node

signal quest_started(quest: Dictionary)
signal quest_progressed(quest: Dictionary)
signal quest_completed(quest: Dictionary)
signal reward_granted(reward: Dictionary)

const FIRST_QUEST_ID := "pierwsze_kroki_slime"
const FIRST_QUEST := {
	"id": FIRST_QUEST_ID,
	"name": "First Steps: Green Plague",
	"description": "Defeat 3 Forest Slimes on the Purrian Meadow.",
	"enemy_id": "lesny_slime",
	"required": 3,
	"reward": {
		"xp": 90,
		"gold": 25,
		"items": [{"item_id": "mikstura_leczenia", "count": 1}]
	}
}

var _active: Dictionary = {}
var _completed: Dictionary = {}

func start_first_quest() -> Dictionary:
	if _completed.has(FIRST_QUEST_ID):
		return get_quest(FIRST_QUEST_ID)
	if not _active.has(FIRST_QUEST_ID):
		_active[FIRST_QUEST_ID] = {
			"definition": FIRST_QUEST.duplicate(true),
			"progress": 0,
			"completed": false,
			"reward_claimed": false
		}
		quest_started.emit(get_quest(FIRST_QUEST_ID))
	return get_quest(FIRST_QUEST_ID)

func notify_enemy_defeated(enemy_id: String) -> void:
	for quest_id in _active.keys():
		var state: Dictionary = _active[quest_id]
		if bool(state.completed):
			continue
		var definition: Dictionary = state.definition
		if str(definition.enemy_id) != enemy_id:
			continue
		state.progress = mini(int(definition.required), int(state.progress) + 1)
		_active[quest_id] = state
		quest_progressed.emit(get_quest(str(quest_id)))
		if int(state.progress) >= int(definition.required):
			state.completed = true
			_active[quest_id] = state
			quest_completed.emit(get_quest(str(quest_id)))

func claim_reward(quest_id: String, game_state: Node = null) -> Dictionary:
	if not _active.has(quest_id):
		return {}
	var state: Dictionary = _active[quest_id]
	if not bool(state.completed) or bool(state.reward_claimed):
		return {}
	state.reward_claimed = true
	_active.erase(quest_id)
	_completed[quest_id] = state
	var reward: Dictionary = state.definition.reward.duplicate(true)
	_apply_reward(game_state, reward)
	reward_granted.emit(reward.duplicate(true))
	return reward

func get_quest(quest_id: String) -> Dictionary:
	var state: Dictionary = _active.get(quest_id, _completed.get(quest_id, {}))
	if state.is_empty():
		return {}
	var definition: Dictionary = state.definition
	return {
		"id": definition.id,
		"name": definition.name,
		"description": definition.description,
		"enemy_id": definition.enemy_id,
		"progress": int(state.progress),
		"required": int(definition.required),
		"completed": bool(state.completed),
		"reward_claimed": bool(state.reward_claimed),
		"reward": definition.reward.duplicate(true)
	}

func export_state() -> Dictionary:
	return {"active": _active.duplicate(true), "completed": _completed.duplicate(true)}

func import_state(data: Dictionary) -> void:
	_active = data.get("active", {}).duplicate(true)
	_completed = data.get("completed", {}).duplicate(true)

func reset() -> void:
	_active.clear()
	_completed.clear()

func _apply_reward(game_state: Node, reward: Dictionary) -> void:
	if game_state == null:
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
