extends CanvasLayer

const Text = preload("res://scripts/localization/game_text.gd")

var player: Node
var quest_manager: Node
var chunk_world: Node
var profession_system: Node
var world_clock: Node
var health_bar: ProgressBar
var combo_label: Label
var stamina_bar: ProgressBar
var class_resource_bar: ProgressBar
var class_resource_label: Label
var xp_bar: ProgressBar
var level_label: Label
var inventory_label: Label
var skill_label: Label
var profession_label: Label
var message_label: Label
var fps_label: Label
var world_label: Label
var time_label: Label
var quest_label: Label
var abilities_label: Label
var boss: Node
var boss_panel: PanelContainer
var boss_label: Label
var boss_health_bar: ProgressBar
var inventory_panel: PanelContainer
var dialogue_panel: PanelContainer
var dialogue_label: Label
var _message_timer := 0.0
var _dialogue_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	GameState.state_changed.connect(refresh)
	GameState.message_requested.connect(show_message)
	refresh()


func bind_player(target: Node) -> void:
	var combo := target.get_node_or_null("PressureCombo")
	if combo != null and not combo.combo_changed.is_connected(_on_combo_changed):
		combo.combo_changed.connect(_on_combo_changed)
	player = target
	if player.has_signal("stats_changed"):
		player.stats_changed.connect(_on_player_stats)
	if player.has_signal("abilities_changed"):
		player.abilities_changed.connect(_on_abilities_changed)
	refresh()


func bind_quest_manager(target: Node) -> void:
	quest_manager = target
	for signal_name in ["quest_available", "quest_accepted", "quest_progressed", "quest_ready_to_turn_in"]:
		if quest_manager.has_signal(signal_name):
			quest_manager.connect(signal_name, Callable(self, "_on_quest_changed"))
	if quest_manager.has_signal("quest_turned_in"):
		quest_manager.connect("quest_turned_in", Callable(self, "_on_quest_turned_in"))
	if quest_manager.has_signal("chain_completed"):
		quest_manager.connect("chain_completed", Callable(self, "_on_chain_completed"))
	refresh()


func bind_chunk_world(target: Node) -> void:
	chunk_world = target
	if chunk_world.has_signal("stats_changed"):
		chunk_world.stats_changed.connect(_on_world_stats_changed)
	_refresh_world_stats()


func bind_profession_system(target: Node) -> void:
	profession_system = target
	if profession_system.has_signal("skill_xp_gained"):
		profession_system.skill_xp_gained.connect(_on_profession_changed)
	if profession_system.has_signal("skill_level_up"):
		profession_system.skill_level_up.connect(_on_profession_level_changed)
	_refresh_professions()


func bind_world_clock(target: Node) -> void:
	world_clock = target
	if is_instance_valid(world_clock) and world_clock.has_signal("time_changed"):
		world_clock.time_changed.connect(_on_world_time_changed)
	_refresh_world_time()


func bind_boss(target: Node) -> void:
	boss = target
	if not is_instance_valid(boss):
		boss_panel.visible = false
		return
	if boss.has_signal("combat_started"):
		boss.combat_started.connect(_on_boss_combat_started)
	if boss.has_signal("attack_telegraphed"):
		boss.attack_telegraphed.connect(_on_boss_attack_telegraphed)
	if boss.has_signal("health_changed"):
		boss.health_changed.connect(_on_boss_health_changed)
	if boss.has_signal("phase_changed"):
		boss.phase_changed.connect(_on_boss_phase_changed)
	if boss.has_signal("defeated"):
		boss.defeated.connect(_on_boss_defeated)
	var maximum := maxf(1.0, float(boss.get("max_health")))
	var current := clampf(float(boss.get("health")), 0.0, maximum)
	_on_boss_health_changed(current, maximum)
	_on_boss_phase_changed(int(boss.call("get_phase")) if boss.has_method("get_phase") else 1)
	boss_panel.visible = false


func _process(delta: float) -> void:
	fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	_refresh_abilities()
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			message_label.text = ""
	if _dialogue_timer > 0.0:
		_dialogue_timer -= delta
		if _dialogue_timer <= 0.0:
			dialogue_panel.visible = false


func refresh() -> void:
	if not is_instance_valid(level_label):
		return
	var player_class_name := "Shaman" if GameState.player_class == "shaman" else "Warrior"
	level_label.text = "Level %d  ·  Purrian %s" % [GameState.level, player_class_name]
	xp_bar.max_value = GameState.xp_required()
	xp_bar.value = GameState.xp
	var lines := PackedStringArray(["BACKPACK"])
	for item_id in GameState.inventory:
		var item: Dictionary = KostkaDB.get_entry("items", str(item_id)) if is_instance_valid(KostkaDB) else {}
		lines.append("• %s ×%d" % [Text.get_text("item.%s.name" % str(item_id), str(item.get("name", item_id))), int(GameState.inventory[item_id])])
	lines.append("")
	lines.append("Weapon: %s" % _equipped_name("weapon"))
	lines.append("Amulet: %s" % _equipped_name("amulet"))
	if is_instance_valid(player) and player.has_method("get_runtime_stat_snapshot"):
		var runtime: Dictionary = player.call("get_runtime_stat_snapshot")
		lines.append("Damage %.1f  ·  Armor %.1f" % [float(runtime.get("effective_damage", runtime.get("damage", 0.0))), float(runtime.get("armor", 0.0))])
		lines.append("Move %.2f  ·  Class Power %.1f" % [float(runtime.get("move_speed", 0.0)), float(runtime.get("class_power", 0.0))])
	inventory_label.text = "\n".join(lines)
	var skill_id := "kostury" if GameState.player_class == "shaman" else "miecze"
	var skill: Dictionary = GameState.weapon_skills.get(skill_id, {"points": 1, "xp": 0.0})
	var skill_name := "Staves" if skill_id == "kostury" else "Swords"
	var skill_bonus: Dictionary = KostkaDB.weapon_skill_bonuses(skill_id, int(skill.points)) if is_instance_valid(KostkaDB) else {}
	skill_label.text = "%s %d  ·  XP %.1f  ·  +%.2f%% damage" % [skill_name, int(skill.points), float(skill.xp), float(skill_bonus.get("damage_percent", 0.0))]
	_refresh_professions()
	_refresh_quest()
	_refresh_world_stats()
	_refresh_world_time()


func show_message(text: String) -> void:
	message_label.text = text
	_message_timer = 3.2
	refresh()


func show_dialogue(dialogue: Dictionary) -> void:
	var action := str(dialogue.get("action", ""))
	var footer := ""
	if action == "offer":
		footer = "\n\nQuest accepted."
	elif action == "turn_in":
		footer = "\n\nReward received."
	dialogue_label.text = "%s\n%s%s" % [str(dialogue.get("speaker", "NPC")), str(dialogue.get("text", "")), footer]
	dialogue_panel.visible = true
	_dialogue_timer = 6.5


func _on_boss_combat_started() -> void:
	if is_instance_valid(boss_panel):
		boss_panel.visible = true


func _on_boss_attack_telegraphed(_attack_id: String, _position: Vector3, _direction: Vector3, _duration: float, _size: float) -> void:
	_on_boss_combat_started()


func _on_boss_health_changed(current: float, maximum: float) -> void:
	if not is_instance_valid(boss_health_bar):
		return
	boss_health_bar.max_value = maxf(1.0, maximum)
	boss_health_bar.value = clampf(current, 0.0, boss_health_bar.max_value)
	if current < maximum and current > 0.0:
		boss_panel.visible = true


func _on_boss_phase_changed(phase: int) -> void:
	if is_instance_valid(boss_label):
		boss_label.text = "Ancient Guardian  ·  phase %d" % maxi(1, phase)


func _on_boss_defeated(_position: Vector3, _loot_table: String, _xp_reward: int) -> void:
	if is_instance_valid(boss_panel):
		boss_panel.visible = false


func _refresh_quest() -> void:
	if not is_instance_valid(quest_manager) or not quest_manager.has_method("get_current_quest"):
		quest_label.text = "No active quest"
		return
	var quest: Dictionary = quest_manager.call("get_current_quest")
	if quest.is_empty():
		quest_label.text = "Quest journal complete\nAll available chapters turned in"
		return
	var status := str(quest.get("status", ""))
	var objective: Dictionary = quest.get("objective", {})
	var status_line := ""
	match status:
		"available":
			status_line = "Talk to %s [E]" % str(quest.get("giver_name", "the quest giver"))
		"active":
			status_line = "%s: %d/%d" % [str(objective.get("label", "Objective")), int(quest.get("progress", 0)), int(quest.get("required", 0))]
		"ready_to_turn_in":
			status_line = "Ready — return to %s [E]" % str(quest.get("turn_in_name", "the quest giver"))
		_:
			status_line = status
	quest_label.text = "%s\n%s" % [str(quest.get("name", "Quest")), status_line]


func _refresh_world_stats() -> void:
	if not is_instance_valid(world_label):
		return
	if not is_instance_valid(chunk_world) or not chunk_world.has_method("get_stats"):
		world_label.text = "World: initializing"
		return
	var stats: Dictionary = chunk_world.call("get_stats")
	world_label.text = "World %d/%d chunks  ·  detail %d  ·  horizon %.0f m" % [
		int(stats.get("active_chunks", 0)),
		int(stats.get("target_chunks", 0)),
		int(stats.get("detail_chunks", 0)),
		float(stats.get("horizon_distance", 0.0)),
	]


func _refresh_world_time() -> void:
	if not is_instance_valid(time_label):
		return
	if not is_instance_valid(world_clock) or not world_clock.has_method("get_snapshot"):
		time_label.text = "World time: initializing"
		return
	var snapshot: Dictionary = world_clock.get_snapshot()
	var rest_suffix := "  ·  resting ×%.0f" % float(snapshot.get("speed_multiplier", 1.0)) if bool(snapshot.get("resting", false)) else ""
	time_label.text = "%s  ·  %s%s" % [str(snapshot.get("time_text", "Day 1  08:00")), str(snapshot.get("phase", "day")).capitalize(), rest_suffix]


func _on_world_time_changed(_snapshot: Dictionary) -> void:
	_refresh_world_time()


func _equipped_name(slot_id: String) -> String:
	var item_id := str(GameState.equipped.get(slot_id, ""))
	if item_id.is_empty():
		return "none"
	var item: Dictionary = KostkaDB.get_entry("items", item_id) if is_instance_valid(KostkaDB) else {}
	return Text.get_text("item.%s.name" % item_id, str(item.get("name", item_id)))


func _refresh_professions() -> void:
	if not is_instance_valid(profession_label):
		return
	if not is_instance_valid(profession_system):
		profession_label.text = "Professions: initializing"
		return
	var labels := PackedStringArray()
	for profession_id in profession_system.get_profession_ids():
		var profession: Dictionary = profession_system.get_profession(profession_id)
		labels.append("%s %d" % [Text.get_text(str(profession.get("name_key", "")), profession_id.capitalize()), profession_system.get_level(profession_id)])
	profession_label.text = "Professions [P]: %s" % "  ·  ".join(labels)


func _on_player_stats(health: float, max_health: float, stamina: float, max_stamina: float) -> void:
	health_bar.max_value = max_health
	health_bar.value = health
	stamina_bar.max_value = max_stamina
	stamina_bar.value = stamina


func _on_abilities_changed(_snapshot: Dictionary) -> void:
	_refresh_abilities()


func _on_quest_changed(_quest: Dictionary) -> void:
	refresh()


func _on_quest_turned_in(_quest: Dictionary, _reward: Dictionary) -> void:
	refresh()


func _on_chain_completed() -> void:
	refresh()


func _on_world_stats_changed(_stats: Dictionary) -> void:
	_refresh_world_stats()


func _on_profession_changed(_profession_id: String, _amount: int, _state: Dictionary) -> void:
	_refresh_professions()


func _on_profession_level_changed(_profession_id: String, _old_level: int, _new_level: int) -> void:
	_refresh_professions()


func _refresh_abilities() -> void:
	if not is_instance_valid(player) or not player.has_method("get_ability_snapshot"):
		return
	var snapshot: Dictionary = player.get_ability_snapshot()
	var resource_name := str(snapshot.get("resource_name", "stamina"))
	var resource_display_name := str(snapshot.get("resource_display_name", resource_name.capitalize()))
	var show_class_resource := resource_name != "stamina" and not resource_name.is_empty()
	class_resource_label.visible = show_class_resource
	class_resource_bar.visible = show_class_resource
	if show_class_resource:
		class_resource_label.text = "%s %.0f / %.0f" % [resource_display_name, float(snapshot.get("resource_current", 0.0)), float(snapshot.get("resource_max", 100.0))]
		class_resource_bar.max_value = float(snapshot.get("resource_max", 100.0))
		class_resource_bar.value = float(snapshot.get("resource_current", 0.0))
	var entries: Array = snapshot.get("abilities", [])
	var lines := PackedStringArray()
	for index in range(entries.size()):
		var ability: Dictionary = entries[index]
		var remaining := float(ability.get("cooldown_remaining", 0.0))
		var state := "ready" if remaining <= 0.05 else "%.1f s" % remaining
		lines.append("[%d] %s · %s" % [index + 1, str(ability.get("name", "")), state])
	var spec_name := str(snapshot.get("specialization_name", GameState.specialization))
	abilities_label.text = "%s\n%s" % [spec_name, "\n".join(lines)]


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var stats_panel := PanelContainer.new()
	stats_panel.position = Vector2(18, 18)
	stats_panel.size = Vector2(760, 270)
	root.add_child(stats_panel)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 7)
	stats_panel.add_child(stats)
	level_label = Label.new()
	level_label.add_theme_font_size_override("font_size", 18)
	stats.add_child(level_label)
	health_bar = _bar(Color("#d94f4f"), "Health")
	stats.add_child(health_bar)
	stamina_bar = _bar(Color("#e6bd4c"), "Stamina")
	stats.add_child(stamina_bar)
	class_resource_label = Label.new()
	class_resource_label.text = "Spirit"
	class_resource_label.visible = false
	stats.add_child(class_resource_label)
	class_resource_bar = _bar(Color("#55d8c0"), "Shaman Spirit")
	class_resource_bar.visible = false
	stats.add_child(class_resource_bar)
	xp_bar = _bar(Color("#65bdf0"), "Experience")
	stats.add_child(xp_bar)
	combo_label = Label.new()
	combo_label.add_theme_font_size_override("font_size", 22)
	combo_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	combo_label.add_theme_constant_override("shadow_offset_x", 2)
	combo_label.add_theme_constant_override("shadow_offset_y", 2)
	combo_label.visible = false
	stats.add_child(combo_label)
	skill_label = Label.new()
	stats.add_child(skill_label)
	profession_label = Label.new()
	profession_label.add_theme_font_size_override("font_size", 13)
	profession_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.add_child(profession_label)
	world_label = Label.new()
	world_label.add_theme_font_size_override("font_size", 13)
	stats.add_child(world_label)
	time_label = Label.new()
	time_label.add_theme_font_size_override("font_size", 13)
	time_label.add_theme_color_override("font_color", Color("#f4d67b"))
	stats.add_child(time_label)
	inventory_panel = PanelContainer.new()
	inventory_panel.position = Vector2(18, 250)
	inventory_panel.size = Vector2(340, 245)
	inventory_panel.visible = false
	root.add_child(inventory_panel)
	inventory_label = Label.new()
	inventory_label.add_theme_font_size_override("font_size", 16)
	inventory_panel.add_child(inventory_label)
	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 20)
	message_label.add_theme_color_override("font_outline_color", Color("#122026"))
	message_label.add_theme_constant_override("outline_size", 6)
	message_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	message_label.position.y = 22
	root.add_child(message_label)
	fps_label = Label.new()
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fps_label.position = Vector2(-110, 18)
	fps_label.size = Vector2(90, 28)
	root.add_child(fps_label)
	var quest_panel := PanelContainer.new()
	quest_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quest_panel.position = Vector2(-385, 52)
	quest_panel.size = Vector2(365, 92)
	root.add_child(quest_panel)
	quest_label = Label.new()
	quest_label.add_theme_font_size_override("font_size", 16)
	quest_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quest_panel.add_child(quest_label)
	boss_panel = PanelContainer.new()
	boss_panel.name = "BossPanel"
	boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_panel.position = Vector2(-250, 280)
	boss_panel.size = Vector2(500, 64)
	boss_panel.visible = false
	root.add_child(boss_panel)
	var boss_box := VBoxContainer.new()
	boss_box.add_theme_constant_override("separation", 4)
	boss_panel.add_child(boss_box)
	boss_label = Label.new()
	boss_label.text = "Ancient Guardian  ·  phase 1"
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_font_size_override("font_size", 17)
	boss_box.add_child(boss_label)
	boss_health_bar = _bar(Color("#b85b45"), "Boss Health")
	boss_health_bar.custom_minimum_size = Vector2(470, 20)
	boss_box.add_child(boss_health_bar)
	var abilities_panel := PanelContainer.new()
	abilities_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	abilities_panel.position = Vector2(18, -126)
	abilities_panel.size = Vector2(390, 108)
	root.add_child(abilities_panel)
	abilities_label = Label.new()
	abilities_label.add_theme_font_size_override("font_size", 15)
	abilities_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	abilities_panel.add_child(abilities_label)
	dialogue_panel = PanelContainer.new()
	dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_panel.position = Vector2(-300, -170)
	dialogue_panel.size = Vector2(600, 105)
	dialogue_panel.visible = false
	root.add_child(dialogue_panel)
	dialogue_label = Label.new()
	dialogue_label.add_theme_font_size_override("font_size", 17)
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dialogue_panel.add_child(dialogue_label)
	var controls_panel := PanelContainer.new()
	controls_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	controls_panel.position = Vector2(-750, -58)
	controls_panel.size = Vector2(730, 40)
	root.add_child(controls_panel)
	var controls := Label.new()
	controls.text = "WASD · Shift run · Space jump · Ctrl climb · MMB roll · LMB attack · 1/2/3 · E · I/P/B · F5/F9"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controls.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls_panel.add_child(controls)
	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 22)
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-12, -12)
	crosshair.size = Vector2(24, 24)
	root.add_child(crosshair)


func _bar(color: Color, tooltip: String) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(300, 18)
	bar.show_percentage = false
	bar.tooltip_text = tooltip
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.corner_radius_top_left = 4
	fill.corner_radius_top_right = 4
	fill.corner_radius_bottom_left = 4
	fill.corner_radius_bottom_right = 4
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _on_combo_changed(points: int) -> void:
	if not is_instance_valid(combo_label):
		return
	combo_label.visible = points >= 2
	combo_label.text = "Combo x%d" % points
	var color := Color("#f2f2f2")
	if points >= 50:
		color = Color("#ff5a52")
	elif points >= 20:
		color = Color("#ff9d3b")
	combo_label.add_theme_color_override("font_color", color)
