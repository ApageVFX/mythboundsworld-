extends SceneTree

const MeadowBuilder = preload("res://scripts/biomes/purrian_meadow_builder.gd")
const SlimeVisual = preload("res://scripts/visuals/forest_slime_visual.gd")
const QuestManager = preload("res://scripts/quests/quest_manager.gd")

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
	var host := Node3D.new()
	root.add_child(host)
	var biome: Node3D = MeadowBuilder.build(host, 12345, Vector2i(20, 20))
	_check(biome.get_meta("biome_id") == "purrian_meadow", "biome exposes stable ID")
	_check(biome.get_child_count() <= 6, "biome uses at most six top-level render nodes")
	_check(int(biome.get_meta("decoration_instances", 0)) >= 120, "biome creates a rich decoration set")
	_check(biome.get_node_or_null("MeadowGround") is StaticBody3D, "biome has a collision floor")
	_check(biome.get_node_or_null("GrassTufts") is MultiMeshInstance3D, "grass is instanced with MultiMesh")

	var slime_host := Node3D.new()
	host.add_child(slime_host)
	var visual: Node3D = SlimeVisual.build(slime_host)
	_check(visual.get_meta("visual_id") == "forest_slime_cute_v1", "slime exposes stable visual ID")
	_check(int(visual.get_meta("voxel_count", 0)) >= 100, "slime has a detailed voxel silhouette")
	_check(visual.get_child_count() <= 6, "slime voxels are grouped into a few draw calls")
	_check(visual.get_node_or_null("Face") is MultiMeshInstance3D, "slime has flat face markings")

	var quests := QuestManager.new()
	root.add_child(quests)
	var quest: Dictionary = quests.start_first_quest()
	_check(int(quest.required) == 3 and int(quest.progress) == 0, "first quest starts at zero of three")
	quests.notify_enemy_defeated("kamienny_golem")
	_check(int(quests.get_quest(QuestManager.FIRST_QUEST_ID).progress) == 0, "unrelated enemies do not advance quest")
	for index in range(3):
		quests.notify_enemy_defeated("lesny_slime")
	quest = quests.get_quest(QuestManager.FIRST_QUEST_ID)
	_check(int(quest.progress) == 3 and bool(quest.completed), "three forest slimes complete the quest")
	var saved: Dictionary = quests.export_state()
	var restored := QuestManager.new()
	root.add_child(restored)
	restored.import_state(saved)
	_check(bool(restored.get_quest(QuestManager.FIRST_QUEST_ID).completed), "quest state survives export and import")
	var state := RewardState.new()
	root.add_child(state)
	var reward: Dictionary = restored.claim_reward(QuestManager.FIRST_QUEST_ID, state)
	_check(int(reward.get("gold", 0)) == 25 and state.gold == 25, "quest grants gold")
	_check(state.xp == 90, "quest grants XP")
	_check(int(state.inventory.get("mikstura_leczenia", 0)) == 1, "quest grants a healing potion")
	_check(restored.claim_reward(QuestManager.FIRST_QUEST_ID, state).is_empty(), "quest reward cannot be claimed twice")

	if failures.is_empty():
		print("CUBEFORGE_BIOME_QUEST_OK")
		quit(0)
	else:
		print("CUBEFORGE_BIOME_QUEST_FAILED: ", failures)
		quit(1)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)
