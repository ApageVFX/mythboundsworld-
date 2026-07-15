extends SceneTree

const QuestJournal = preload("res://scripts/quests/quest_journal.gd")

var failures: PackedStringArray = []


class RewardState extends Node:
	var gold := 0
	var xp := 0
	var inventory: Dictionary = {}

	func apply_quest_reward(reward: Dictionary) -> void:
		gold += int(reward.get("gold", 0))
		xp += int(reward.get("xp", 0))
		for item in reward.get("items", []):
			var item_id := str(item.get("item_id", ""))
			inventory[item_id] = int(inventory.get(item_id, 0)) + int(item.get("count", 1))


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var database := root.get_node_or_null("KostkaDB")
	_check(database != null, "CubeForge database autoload exists")
	if database == null:
		_finish()
		return
	var npc_names := {}
	for record in database.get_all("settlement_npcs"):
		npc_names[str(record.get("id", ""))] = str(record.get("display_name", ""))
	var journal := QuestJournal.new()
	root.add_child(journal)
	var configured: Dictionary = journal.configure(database.get_all("quests"), npc_names)
	_check(bool(configured.get("success", false)) and int(configured.get("loaded", 0)) == 9, "nine NPC quests load from CubeForge data")
	_check(str(journal.get_current_quest().get("id", "")) == "hearth_vessel_for_road", "First Hearth preparation is the initial focus")
	_check(journal.get_marker_state("zwiadowczyni_mira") == "offer", "Mira starts with an offer marker")
	_check(journal.get_marker_state("first_hearth_general_merchant") == "none", "Sela has no marker before the purchase objective")

	var dialogue: Dictionary = journal.get_interaction("zwiadowczyni_mira")
	_check(str(dialogue.get("action", "")) == "offer" and str(dialogue.get("speaker", "")) == "Mira the Scout", "Mira offers the data-driven starter quest")
	_check(str(journal.accept_current_quest().get("status", "")) == "active", "offer can be explicitly accepted")
	_check(journal.notify_event("collect", "pusta_fiolka", 1).is_empty(), "ordinary collection cannot fake a purchase objective")
	_check(str(journal.notify_event("purchase", "pusta_fiolka", 1).get("status", "")) == "ready_to_turn_in", "merchant purchase completes the first objective")
	_check(journal.get_marker_state("first_hearth_general_merchant") == "turn_in", "turn-in marker moves to Sela")

	var saved_mid_step := journal.export_state()
	var restored := QuestJournal.new()
	root.add_child(restored)
	restored.configure(database.get_all("quests"), npc_names)
	restored.import_state(saved_mid_step)
	_check(str(restored.get_quest("hearth_vessel_for_road").get("status", "")) == "ready_to_turn_in", "ready state survives save and load")
	journal.queue_free()
	journal = restored

	var rewards := RewardState.new()
	root.add_child(rewards)
	var completed_chapters: Array[String] = []
	journal.chapter_completed.connect(func(chain_id: String) -> void: completed_chapters.append(chain_id))
	_check(str(journal.get_interaction("first_hearth_general_merchant").get("action", "")) == "turn_in", "Sela exposes the correct turn-in")
	_check(not journal.turn_in_current_quest(rewards).is_empty(), "first quest turns in atomically")
	_check(journal.turn_in_current_quest(rewards).is_empty(), "claimed reward cannot be paid twice")

	_accept_from(journal, "first_hearth_general_merchant", "hearth_water_for_trail")
	_check(str(journal.notify_event("gather_resource", "first_hearth_well").get("status", "")) == "ready_to_turn_in", "well interaction completes the water objective")
	_turn_in_at(journal, rewards, "first_hearth_recipe_merchant", "hearth_water_for_trail")

	_accept_from(journal, "first_hearth_recipe_merchant", "hearth_meadow_remedy")
	_check(journal.notify_item_collected("srebrnik_lakowy").is_empty(), "inventory gain cannot fake a regional gathering objective")
	_check(str(journal.notify_event("gather_resource", "meadow_silverleaf").get("status", "")) == "ready_to_turn_in", "regional herb gathering completes the remedy objective")
	_turn_in_at(journal, rewards, "first_hearth_recipe_merchant", "hearth_meadow_remedy")

	_accept_from(journal, "first_hearth_recipe_merchant", "hearth_camp_before_night")
	_check(journal.notify_event("place_camp", "campfire").is_empty(), "wrong camp type does not complete the bedroll lesson")
	_check(str(journal.notify_event("place_camp", "bedroll").get("status", "")) == "ready_to_turn_in", "placing the Travel Bedroll completes camp preparation")
	_turn_in_at(journal, rewards, "zwiadowczyni_mira", "hearth_camp_before_night")

	_accept_from(journal, "zwiadowczyni_mira", "hearth_hold_the_night")
	_check(str(journal.notify_event("encounter", "wandering_class_patrol").get("status", "")) == "ready_to_turn_in", "resolved class patrol completes the night watch")
	_turn_in_at(journal, rewards, "zwiadowczyni_mira", "hearth_hold_the_night")

	_check(completed_chapters == ["first_hearth_preparations"], "First Hearth chapter emits one completion event")
	_check(rewards.gold == 41 and rewards.xp == 280, "all five data-driven rewards are granted exactly once")
	_check(int(rewards.inventory.get("bandaz_lniany", 0)) == 1 and int(rewards.inventory.get("campfire_kit", 0)) == 1, "chapter rewards add their configured items")
	_check(str(journal.get_current_quest().get("id", "")) == "mira_zielona_plaga", "Mira's longer Scout's Trail remains available after the starter chapter")
	_check(not journal.is_chain_completed(), "journal is not globally complete while another chapter remains")

	var final_save := journal.export_state()
	var final_restore := QuestJournal.new()
	root.add_child(final_restore)
	final_restore.configure(database.get_all("quests"), npc_names)
	final_restore.import_state(final_save)
	_check(bool(final_restore.get_quest("hearth_hold_the_night").get("reward_claimed", false)), "completed chapter remains claimed after reload")
	_check(final_restore.get_marker_state("zwiadowczyni_mira") == "offer", "next chapter marker is restored on Mira")
	_finish()


func _accept_from(journal: Node, npc_id: String, expected_id: String) -> void:
	var dialogue: Dictionary = journal.get_interaction(npc_id)
	_check(str(dialogue.get("action", "")) == "offer" and str((dialogue.get("quest", {}) as Dictionary).get("id", "")) == expected_id, "%s offers %s" % [npc_id, expected_id])
	_check(str(journal.accept_current_quest().get("id", "")) == expected_id, "%s is accepted" % expected_id)


func _turn_in_at(journal: Node, rewards: Node, npc_id: String, expected_id: String) -> void:
	var dialogue: Dictionary = journal.get_interaction(npc_id)
	_check(str(dialogue.get("action", "")) == "turn_in" and str((dialogue.get("quest", {}) as Dictionary).get("id", "")) == expected_id, "%s receives %s" % [npc_id, expected_id])
	_check(not journal.turn_in_current_quest(rewards).is_empty(), "%s turns in" % expected_id)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("QUEST_JOURNAL_OK")
		quit(0)
	else:
		print("QUEST_JOURNAL_FAILED: ", failures)
		quit(1)
