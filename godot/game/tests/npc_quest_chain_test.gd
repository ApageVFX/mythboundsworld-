extends SceneTree

const ScoutBuilder = preload("res://scripts/npcs/purrian_scout_builder.gd")
const ScoutQuestChain = preload("res://scripts/quests/purrian_scout_quest_chain.gd")

class RewardState extends Node:
	var gold := 0
	var xp := 0
	var inventory: Dictionary = {}
	func gain_xp(amount: int) -> void:
		xp += amount
	func add_item(item_id: String, count: int = 1) -> void:
		inventory[item_id] = int(inventory.get(item_id, 0)) + count

var failures: PackedStringArray = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var npc: Area3D = ScoutBuilder.build(world, Vector3(2, 0, -3))
	_check(npc.get_parent() == world and npc.position == Vector3(2, 0, -3), "NPC is attached at the requested position")
	_check(str(npc.get_meta("npc_id")) == ScoutBuilder.NPC_ID, "NPC exposes a stable ID")
	_check(npc.is_in_group("quest_giver") and npc.get_node_or_null("InteractionRadius") is CollisionShape3D, "NPC exposes a physical interaction radius")
	_check(npc.get_node_or_null("Avatar") is Node3D and str(npc.get_node("Avatar").get_meta("race_id")) == "purrianie", "NPC uses the friendly Purrian avatar")
	_check(npc.get_node_or_null("ScoutAccessories/MapRoll") is MeshInstance3D, "scout carries a procedural map")
	_check(str(npc.get_meta("quest_marker_state")) == "offer", "new NPC starts with an offer marker")
	ScoutBuilder.set_marker_state(npc, "turn_in")
	_check(npc.get_node("QuestMarkers/TurnIn").visible and not npc.get_node("QuestMarkers/Offer").visible, "quest marker switches without rebuilding the NPC")

	var chain := ScoutQuestChain.new()
	root.add_child(chain)
	var interaction: Dictionary = chain.get_interaction()
	_check(str(interaction.action) == "offer" and str(interaction.speaker) == "Scout Mira", "initial dialogue offers the first quest")
	_check(chain.get_marker_state() == "offer", "available quest exposes the offer marker state")
	_check(chain.notify_enemy_defeated("lesny_slime").is_empty(), "objectives do not progress before acceptance")

	var quest: Dictionary = chain.accept_current_quest()
	_check(str(quest.status) == ScoutQuestChain.STATUS_ACTIVE and int(quest.progress) == 0, "first quest requires explicit acceptance")
	_check(chain.notify_enemy_defeated("kamienny_zuk").is_empty(), "unrelated enemy does not progress a kill objective")
	chain.notify_enemy_defeated("lesny_slime", 2)
	quest = chain.notify_enemy_defeated("lesny_slime")
	_check(int(quest.progress) == 3 and str(quest.status) == ScoutQuestChain.STATUS_READY, "three slime kills make the quest ready to turn in")
	_check(chain.get_marker_state() == "turn_in" and str(chain.get_interaction().action) == "turn_in", "ready quest exposes turn-in dialogue and marker")

	var reward_state := RewardState.new()
	root.add_child(reward_state)
	var result: Dictionary = chain.turn_in_current_quest(reward_state)
	_check(int(result.reward.gold) == 15 and reward_state.gold == 15 and reward_state.xp == 60, "turn-in grants gold and XP once")
	_check(int(reward_state.inventory.get("mikstura_leczenia", 0)) == 1, "first reward grants a healing potion")
	_check(str(chain.get_current_quest().id) == "mira_zapasy_na_szlak" and chain.get_marker_state() == "offer", "turn-in unlocks the next quest")
	_check(chain.turn_in_current_quest(reward_state).is_empty(), "reward cannot be claimed twice")

	chain.accept_current_quest()
	chain.notify_item_collected("galaz", 2)
	var saved: Dictionary = chain.export_state()
	var restored := ScoutQuestChain.new()
	root.add_child(restored)
	restored.import_state(saved)
	quest = restored.get_current_quest()
	_check(str(quest.id) == "mira_zapasy_na_szlak" and int(quest.progress) == 2, "active objective survives dictionary export and import")
	restored.notify_item_collected("galaz")
	result = restored.turn_in_current_quest(reward_state)
	_check(int(result.reward.gold) == 20 and int(reward_state.inventory.get("material_lniany", 0)) == 2, "collect quest grants its configured reward")

	restored.accept_current_quest()
	_check(restored.notify_location_discovered("zwykla_laka").is_empty(), "wrong location does not complete explore objective")
	quest = restored.notify_location_discovered("stare_sanktuarium")
	_check(str(quest.status) == ScoutQuestChain.STATUS_READY, "discovering the sanctuary completes the explore objective")
	restored.turn_in_current_quest(reward_state)
	_check(not restored.is_chain_completed() and str(restored.get_current_quest().id) == "mira_straznik_gaju", "third turn-in unlocks the guardian quest")
	_check(restored.get_marker_state() == "offer", "guardian quest is offered by Mira")
	restored.accept_current_quest()
	_check(restored.notify_enemy_defeated("kamienny_zuk").is_empty(), "unrelated enemy does not progress the guardian objective")
	quest = restored.notify_enemy_defeated("pradawny_straznik")
	_check(str(quest.status) == ScoutQuestChain.STATUS_READY and int(quest.progress) == 1, "defeating the Ancient Guardian completes the fourth objective")
	result = restored.turn_in_current_quest(reward_state)
	_check(int(result.reward.xp) == 220 and int(result.reward.gold) == 55, "guardian turn-in grants its configured XP and gold")
	_check(int(reward_state.inventory.get("ruda_zlota", 0)) == 3 and int(reward_state.inventory.get("material_lniany", 0)) == 6, "guardian turn-in completes the material set for the amulet recipe")
	_check(restored.is_chain_completed() and restored.get_current_quest().is_empty(), "fourth turn-in completes the chain")
	_check(reward_state.gold == 120 and reward_state.xp == 465, "full four-quest chain grants the sum of all XP and gold rewards")
	_check(str(restored.get_interaction().action) == "chain_complete" and restored.get_marker_state() == "none", "completed chain has a calm closing dialogue")

	var legacy := ScoutQuestChain.new()
	root.add_child(legacy)
	legacy.import_state({
		"version": 1,
		"chain_id": ScoutQuestChain.CHAIN_ID,
		"current_index": 3,
		"quests": {
			"mira_zielona_plaga": {"status": ScoutQuestChain.STATUS_COMPLETED, "progress": 3, "reward_claimed": true},
			"mira_zapasy_na_szlak": {"status": ScoutQuestChain.STATUS_COMPLETED, "progress": 3, "reward_claimed": true},
			"mira_stare_sanktuarium": {"status": ScoutQuestChain.STATUS_COMPLETED, "progress": 1, "reward_claimed": true},
		},
	})
	quest = legacy.get_current_quest()
	_check(not legacy.is_chain_completed() and str(quest.id) == "mira_straznik_gaju" and str(quest.status) == ScoutQuestChain.STATUS_AVAILABLE, "legacy completed three-quest save unlocks the fourth quest")
	var migrated: Dictionary = legacy.export_state()
	_check(int(migrated.version) == ScoutQuestChain.SAVE_VERSION and (migrated.quests as Dictionary).has("mira_straznik_gaju"), "legacy save exports as version two with guardian state")

	if failures.is_empty():
		print("CUBEFORGE_NPC_QUEST_CHAIN_OK")
		quit(0)
	else:
		print("CUBEFORGE_NPC_QUEST_CHAIN_FAILED: ", failures)
		quit(1)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
