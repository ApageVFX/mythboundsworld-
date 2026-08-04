extends CanvasLayer

const Text = preload("res://scripts/localization/game_text.gd")
const ACTION_BAR_SLOT_COUNT := 8
const HUD_BAR_WIDTH := 270.0
const ACTION_SLOT_SIZE := Vector2(76, 58)
const ACTION_ICON_SIZE := Vector2(34, 34)

var player: Node
var quest_manager: Node
var chunk_world: Node
var profession_system: Node
var world_clock: Node
var health_bar: ProgressBar
var combo_label: Label
var stamina_bar: ProgressBar
var health_value_label: Label
var stamina_value_label: Label
var class_resource_bar: ProgressBar
var class_resource_label: Label
var class_resource_row: HBoxContainer
var class_resource_icon: TextureRect
var xp_bar: ProgressBar
var xp_value_label: Label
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
var action_bar_slots: Array = []
var action_bar_labels: Array = []
var action_bar_icons: Array = []
var action_bar_key_labels: Array = []
var action_bar_style_ready: StyleBoxFlat
var action_bar_style_cooldown: StyleBoxFlat
var action_bar_style_locked: StyleBoxFlat
var _ability_icon_cache: Dictionary = {}
var status_icon_rows: Array = []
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
	if player.get("max_health") != null and player.get("max_stamina") != null:
		_on_player_stats(float(player.get("health")), float(player.get("max_health")), float(player.get("stamina")), float(player.get("max_stamina")))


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
	var class_names := {
		"warrior": "Warrior",
		"shaman": "Shaman",
		"vulpin": "Vulpin",
	}
	var player_class_name := str(class_names.get(GameState.player_class, str(GameState.player_class).capitalize()))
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
	if is_instance_valid(xp_value_label):
		xp_value_label.text = "%.0f / %.0f XP" % [float(GameState.xp), float(GameState.xp_required())]
	var skill_id := "kostury" if GameState.player_class == "shaman" else "miecze"
	var skill: Dictionary = GameState.weapon_skills.get(skill_id, {"points": 1, "xp": 0.0})
	var skill_name := "Staves" if skill_id == "kostury" else "Swords"
	var skill_bonus: Dictionary = KostkaDB.weapon_skill_bonuses(skill_id, int(skill.points)) if is_instance_valid(KostkaDB) else {}
	var defense: Dictionary = GameState.get_defense_snapshot()
	skill_label.text = "%s %d  ·  XP %.1f  ·  +%.2f%% damage\nDefense %d  ·  XP %.1f/%.1f  ·  -%.2f%% damage taken" % [
		skill_name,
		int(skill.points),
		float(skill.xp),
		float(skill_bonus.get("damage_percent", 0.0)),
		int(defense.points),
		float(defense.xp),
		float(defense.xp_required),
		float(defense.reduction_percent),
	]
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
	profession_label.visible = false
	profession_label.text = ""


func _on_player_stats(health: float, max_health: float, stamina: float, max_stamina: float) -> void:
	health_bar.max_value = max_health
	health_bar.value = health
	if is_instance_valid(health_value_label):
		health_value_label.text = "%.0f / %.0f HP" % [health, max_health]
	stamina_bar.max_value = max_stamina
	stamina_bar.value = stamina
	if is_instance_valid(stamina_value_label):
		stamina_value_label.text = "%.0f / %.0f Stamina" % [stamina, max_stamina]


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
	if is_instance_valid(class_resource_row):
		class_resource_row.visible = show_class_resource
	class_resource_label.visible = true
	class_resource_bar.visible = show_class_resource
	if show_class_resource:
		if is_instance_valid(class_resource_icon):
			class_resource_icon.texture = _hud_icon("rage" if resource_name == "rage" else "spirit")
		class_resource_label.text = "%s %.0f / %.0f" % [resource_display_name, float(snapshot.get("resource_current", 0.0)), float(snapshot.get("resource_max", 100.0))]
		class_resource_bar.max_value = float(snapshot.get("resource_max", 100.0))
		class_resource_bar.value = float(snapshot.get("resource_current", 0.0))
	var entries: Array = snapshot.get("abilities", [])
	var lines := PackedStringArray()
	for index in range(mini(entries.size(), ACTION_BAR_SLOT_COUNT)):
		var ability: Dictionary = entries[index]
		var remaining := float(ability.get("cooldown_remaining", 0.0))
		var state := "ready" if remaining <= 0.05 else "%.1f s" % remaining
		lines.append("[%d] %s · %s" % [index + 1, str(ability.get("name", "")), state])
	var spec_name := str(snapshot.get("specialization_name", GameState.specialization))
	var resource_current := float(snapshot.get("resource_current", 0.0))
	var resource_max := float(snapshot.get("resource_max", 100.0))
	abilities_label.text = "%s  |  %s %.0f/%.0f  |  LMB builds, RMB spends" % [spec_name, resource_display_name, resource_current, resource_max]
	abilities_label.tooltip_text = "\n".join(lines)
	_refresh_action_bar_slots(entries)


func _refresh_action_bar_slots(entries: Array) -> void:
	for index in range(ACTION_BAR_SLOT_COUNT):
		if index >= action_bar_slots.size() or index >= action_bar_labels.size():
			continue
		var slot_panel := action_bar_slots[index] as PanelContainer
		var slot_label := action_bar_labels[index] as Label
		if index < entries.size():
			var ability: Dictionary = entries[index]
			var remaining := float(ability.get("cooldown_remaining", 0.0))
			var is_ready := remaining <= 0.05
			var state_text := "READY" if is_ready else "%.1fs" % remaining
			var ability_name := str(ability.get("name", "Ability"))
			var icon := action_bar_icons[index] as TextureRect
			var key_label := action_bar_key_labels[index] as Label
			icon.texture = _ability_icon(ability)
			icon.modulate = Color.WHITE if is_ready else Color("#cbbd90")
			key_label.text = "%d" % (index + 1)
			slot_label.text = state_text
			slot_label.add_theme_color_override("font_color", Color("#eaffef") if is_ready else Color("#ffe5a3"))
			slot_panel.tooltip_text = "[%d] %s\n%s" % [index + 1, ability_name, "Ready" if is_ready else "Cooldown %.1f s" % remaining]
			slot_panel.add_theme_stylebox_override("panel", action_bar_style_ready if is_ready else action_bar_style_cooldown)
		else:
			var locked_kind := "Travel" if index >= 4 else "Class"
			var icon := action_bar_icons[index] as TextureRect
			var key_label := action_bar_key_labels[index] as Label
			icon.texture = _locked_icon(locked_kind)
			icon.modulate = Color("#6e8178")
			key_label.text = "%d" % (index + 1)
			slot_label.text = "LOCKED"
			slot_label.add_theme_color_override("font_color", Color("#91a99d"))
			slot_panel.tooltip_text = "Future %s slot. Planned for talent/adventure unlocks." % locked_kind.to_lower()
			slot_panel.add_theme_stylebox_override("panel", action_bar_style_locked)


func get_action_bar_slot_count() -> int:
	return action_bar_slots.size()


func get_action_bar_texts() -> PackedStringArray:
	var result := PackedStringArray()
	for index in range(action_bar_labels.size()):
		var key := str((action_bar_key_labels[index] as Label).text) if index < action_bar_key_labels.size() else ""
		var state := str((action_bar_labels[index] as Label).text)
		result.append("[%s]\n%s" % [key, state])
	return result


func get_action_bar_icon_snapshot() -> Array:
	var result := []
	for index in range(action_bar_slots.size()):
		var icon: TextureRect = null
		var key_label: Label = null
		var state_label: Label = null
		if index < action_bar_icons.size():
			icon = action_bar_icons[index] as TextureRect
		if index < action_bar_key_labels.size():
			key_label = action_bar_key_labels[index] as Label
		if index < action_bar_labels.size():
			state_label = action_bar_labels[index] as Label
		var slot := action_bar_slots[index] as PanelContainer
		result.append({
			"key": key_label.text if is_instance_valid(key_label) else "",
			"state": state_label.text if is_instance_valid(state_label) else "",
			"tooltip": slot.tooltip_text if is_instance_valid(slot) else "",
			"has_icon": is_instance_valid(icon) and icon.texture != null,
			"icon_size": icon.custom_minimum_size if is_instance_valid(icon) else Vector2.ZERO,
		})
	return result


func get_status_panel_snapshot() -> Dictionary:
	return {
		"health_text": health_value_label.text if is_instance_valid(health_value_label) else "",
		"stamina_text": stamina_value_label.text if is_instance_valid(stamina_value_label) else "",
		"resource_text": class_resource_label.text if is_instance_valid(class_resource_label) else "",
		"xp_text": xp_value_label.text if is_instance_valid(xp_value_label) else "",
		"professions_visible": is_instance_valid(profession_label) and profession_label.visible,
		"status_icon_rows": status_icon_rows.size(),
		"class_resource_row_visible": is_instance_valid(class_resource_row) and class_resource_row.visible,
		"health_bar_width": health_bar.custom_minimum_size.x if is_instance_valid(health_bar) else 0.0,
		"stamina_bar_width": stamina_bar.custom_minimum_size.x if is_instance_valid(stamina_bar) else 0.0,
		"resource_bar_width": class_resource_bar.custom_minimum_size.x if is_instance_valid(class_resource_bar) else 0.0,
		"xp_bar_width": xp_bar.custom_minimum_size.x if is_instance_valid(xp_bar) else 0.0,
	}


func _compact_action_name(value: String) -> String:
	if value.length() <= 13:
		return value
	var words := value.split(" ", false)
	if words.size() >= 2:
		var compact := ""
		for word in words:
			if not str(word).is_empty():
				compact += str(word).substr(0, 1).to_upper()
		if compact.length() >= 2 and compact.length() <= 6:
			return compact
	return value.substr(0, 12) + "..."


func _ability_icon(ability: Dictionary) -> Texture2D:
	var icon_path := str(ability.get("icon", ""))
	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		var loaded := load(icon_path)
		if loaded is Texture2D:
			return loaded
	var ability_id := str(ability.get("id", ability.get("name", "ability"))).to_lower()
	var cache_key := "ability:%s" % ability_id
	if _ability_icon_cache.has(cache_key):
		return _ability_icon_cache[cache_key]
	var texture := _make_generated_ability_icon(ability_id, str(ability.get("name", ability_id)))
	_ability_icon_cache[cache_key] = texture
	return texture


func _locked_icon(kind: String) -> Texture2D:
	var cache_key := "locked:%s" % kind
	if _ability_icon_cache.has(cache_key):
		return _ability_icon_cache[cache_key]
	var image := _new_icon_canvas(Color("#101816"))
	var border := Color("#435a52")
	var fill := Color("#27332f")
	_paint_rect(image, 14, 28, 36, 24, fill)
	_paint_rect(image, 18, 18, 28, 6, border)
	_paint_rect(image, 14, 22, 6, 12, border)
	_paint_rect(image, 44, 22, 6, 12, border)
	_paint_rect(image, 29, 35, 6, 10, Color("#7f928a"))
	if kind.to_lower() == "travel":
		_paint_rect(image, 24, 8, 16, 5, Color("#738b82"))
	var texture := ImageTexture.create_from_image(image)
	_ability_icon_cache[cache_key] = texture
	return texture


func _make_generated_ability_icon(ability_id: String, ability_name: String) -> Texture2D:
	var palette := _ability_icon_palette(ability_id, ability_name)
	var image := _new_icon_canvas(palette.bg)
	_paint_rect(image, 5, 5, 54, 54, palette.frame)
	_paint_rect(image, 8, 8, 48, 48, palette.dark)
	var key := "%s %s" % [ability_id, ability_name.to_lower()]
	if key.find("whirl") >= 0 or key.find("spin") >= 0 or key.find("tempest") >= 0:
		_draw_whirl_icon(image, palette)
	elif key.find("guard") >= 0 or key.find("shield") >= 0 or key.find("block") >= 0:
		_draw_shield_icon(image, palette)
	elif key.find("totem") >= 0:
		_draw_totem_icon(image, palette)
	elif key.find("heal") >= 0 or key.find("renewal") >= 0 or key.find("mending") >= 0 or key.find("echo") >= 0:
		_draw_heal_icon(image, palette)
	elif key.find("storm") >= 0 or key.find("lightning") >= 0 or key.find("chain") >= 0:
		_draw_lightning_icon(image, palette)
	elif key.find("charge") >= 0 or key.find("step") >= 0 or key.find("leap") >= 0:
		_draw_dash_icon(image, palette)
	elif key.find("break") >= 0 or key.find("strike") >= 0 or key.find("slash") >= 0:
		_draw_blade_icon(image, palette)
	else:
		_draw_bolt_icon(image, palette)
	return ImageTexture.create_from_image(image)


func _ability_icon_palette(ability_id: String, ability_name: String) -> Dictionary:
	var key := "%s %s" % [ability_id, ability_name.to_lower()]
	if key.find("shaman") >= 0 or key.find("spirit") >= 0 or key.find("totem") >= 0 or key.find("ducha") >= 0:
		return {"bg": Color("#131617"), "frame": Color("#aebbbb"), "dark": Color("#222829"), "main": Color("#a9b8b9"), "light": Color("#eef1ef")}
	if key.find("lightning") >= 0 or key.find("storm") >= 0 or key.find("chain") >= 0:
		return {"bg": Color("#14161c"), "frame": Color("#aab3c0"), "dark": Color("#232733"), "main": Color("#b2bac5"), "light": Color("#f1f3f4")}
	if key.find("heal") >= 0 or key.find("renewal") >= 0 or key.find("mending") >= 0:
		return {"bg": Color("#141814"), "frame": Color("#aeb8ab"), "dark": Color("#242b24"), "main": Color("#b5beb2"), "light": Color("#f0f1ea")}
	if key.find("guard") >= 0 or key.find("shield") >= 0:
		return {"bg": Color("#171615"), "frame": Color("#b9b0a0"), "dark": Color("#2a2824"), "main": Color("#c1b9a9"), "light": Color("#f0ebe2")}
	return {"bg": Color("#171615"), "frame": Color("#b8b4ad"), "dark": Color("#292725"), "main": Color("#c8c1b7"), "light": Color("#f3eee6")}


func _new_icon_canvas(bg: Color) -> Image:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	_paint_rect(image, 0, 0, 64, 64, bg)
	_paint_rect(image, 3, 3, 58, 2, bg.lightened(0.45))
	_paint_rect(image, 3, 59, 58, 2, bg.darkened(0.45))
	_paint_rect(image, 3, 3, 2, 58, bg.lightened(0.35))
	_paint_rect(image, 59, 3, 2, 58, bg.darkened(0.35))
	return image


func _draw_dash_icon(image: Image, palette: Dictionary) -> void:
	_paint_rect(image, 14, 29, 28, 8, palette.main)
	_paint_rect(image, 38, 22, 8, 22, palette.main)
	_paint_rect(image, 46, 27, 6, 12, palette.light)
	_paint_rect(image, 12, 20, 12, 4, palette.frame)
	_paint_rect(image, 8, 42, 14, 4, palette.frame)


func _draw_whirl_icon(image: Image, palette: Dictionary) -> void:
	_paint_rect(image, 18, 18, 28, 6, palette.light)
	_paint_rect(image, 40, 20, 6, 18, palette.main)
	_paint_rect(image, 22, 40, 26, 6, palette.main)
	_paint_rect(image, 18, 28, 6, 16, palette.frame)
	_paint_rect(image, 29, 29, 8, 8, palette.light)


func _draw_shield_icon(image: Image, palette: Dictionary) -> void:
	_paint_rect(image, 23, 13, 18, 6, palette.light)
	_paint_rect(image, 18, 19, 28, 24, palette.main)
	_paint_rect(image, 23, 43, 18, 7, palette.main.darkened(0.15))
	_paint_rect(image, 30, 20, 4, 25, palette.light)
	_paint_rect(image, 21, 24, 22, 3, palette.frame)


func _draw_totem_icon(image: Image, palette: Dictionary) -> void:
	_paint_rect(image, 25, 12, 14, 40, palette.main)
	_paint_rect(image, 20, 18, 24, 8, palette.light)
	_paint_rect(image, 22, 34, 20, 6, palette.frame)
	_paint_rect(image, 28, 18, 3, 7, palette.dark)
	_paint_rect(image, 34, 18, 3, 7, palette.dark)
	_paint_rect(image, 27, 52, 10, 4, palette.main.darkened(0.25))


func _draw_heal_icon(image: Image, palette: Dictionary) -> void:
	_paint_rect(image, 27, 14, 10, 36, palette.main)
	_paint_rect(image, 14, 27, 36, 10, palette.main)
	_paint_rect(image, 29, 18, 6, 28, palette.light)
	_paint_rect(image, 18, 29, 28, 6, palette.light)


func _draw_lightning_icon(image: Image, palette: Dictionary) -> void:
	_paint_rect(image, 32, 10, 10, 19, palette.light)
	_paint_rect(image, 24, 25, 16, 9, palette.main)
	_paint_rect(image, 20, 32, 12, 20, palette.main)
	_paint_rect(image, 30, 29, 9, 8, palette.light)
	_paint_rect(image, 15, 44, 12, 8, palette.frame)


func _draw_blade_icon(image: Image, palette: Dictionary) -> void:
	_paint_rect(image, 31, 10, 8, 34, palette.light)
	_paint_rect(image, 25, 16, 6, 28, palette.main)
	_paint_rect(image, 21, 43, 25, 6, palette.frame)
	_paint_rect(image, 29, 49, 10, 8, palette.main.darkened(0.3))


func _draw_bolt_icon(image: Image, palette: Dictionary) -> void:
	_paint_rect(image, 28, 12, 8, 8, palette.light)
	_paint_rect(image, 24, 20, 16, 16, palette.main)
	_paint_rect(image, 28, 36, 8, 14, palette.frame)
	_paint_rect(image, 18, 26, 8, 8, palette.main.darkened(0.15))
	_paint_rect(image, 38, 26, 8, 8, palette.main.lightened(0.15))


func _paint_rect(image: Image, x: int, y: int, width: int, height: int, color: Color) -> void:
	var x0 := clampi(x, 0, image.get_width())
	var y0 := clampi(y, 0, image.get_height())
	var x1 := clampi(x + width, 0, image.get_width())
	var y1 := clampi(y + height, 0, image.get_height())
	for yy in range(y0, y1):
		for xx in range(x0, x1):
			image.set_pixel(xx, yy, color)


func _icon_value_row(kind: String, label: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var icon := TextureRect.new()
	icon.name = "%sIcon" % kind.capitalize()
	icon.custom_minimum_size = Vector2(22, 22)
	icon.size = Vector2(22, 22)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = _hud_icon(kind)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	label.custom_minimum_size = Vector2(HUD_BAR_WIDTH - 30.0, 18)
	row.add_child(label)
	status_icon_rows.append(row)
	return row


func _hud_icon(kind: String) -> Texture2D:
	var cache_key := "hud:%s" % kind
	if _ability_icon_cache.has(cache_key):
		return _ability_icon_cache[cache_key]
	var palettes: Dictionary = {
		"health": {"bg": Color("#17191b"), "main": Color("#c8ced2"), "light": Color("#f0f3f5")},
		"stamina": {"bg": Color("#181818"), "main": Color("#b8b2a3"), "light": Color("#efe7d4")},
		"rage": {"bg": Color("#1b1715"), "main": Color("#c0a18b"), "light": Color("#efd8c6")},
		"spirit": {"bg": Color("#151a1a"), "main": Color("#abbfc0"), "light": Color("#e4f0f0")},
		"xp": {"bg": Color("#15181d"), "main": Color("#aeb8c6"), "light": Color("#e6edf5")},
	}
	var palette: Dictionary = palettes.get(kind, {"bg": Color("#17191b"), "main": Color("#bfc5c5"), "light": Color("#f0f2f0")})
	var image := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	_paint_rect(image, 0, 0, 24, 24, palette.bg)
	_paint_rect(image, 2, 2, 20, 2, palette.main.darkened(0.1))
	_paint_rect(image, 2, 20, 20, 2, palette.bg.darkened(0.35))
	_paint_rect(image, 2, 2, 2, 20, palette.main.lightened(0.2))
	_paint_rect(image, 20, 2, 2, 20, palette.bg.darkened(0.35))
	match kind:
		"health":
			_paint_rect(image, 7, 7, 4, 4, palette.main)
			_paint_rect(image, 13, 7, 4, 4, palette.main)
			_paint_rect(image, 6, 10, 12, 5, palette.main)
			_paint_rect(image, 8, 15, 8, 3, palette.main)
			_paint_rect(image, 10, 18, 4, 2, palette.main.darkened(0.1))
			_paint_rect(image, 8, 8, 3, 2, palette.light)
		"stamina":
			_paint_rect(image, 12, 4, 4, 8, palette.light)
			_paint_rect(image, 8, 11, 8, 4, palette.main)
			_paint_rect(image, 7, 15, 5, 5, palette.main.darkened(0.05))
			_paint_rect(image, 11, 10, 5, 3, palette.light)
		"rage":
			_paint_rect(image, 11, 5, 3, 12, palette.light)
			_paint_rect(image, 8, 8, 3, 9, palette.main)
			_paint_rect(image, 7, 17, 10, 2, palette.main)
			_paint_rect(image, 10, 19, 5, 2, palette.main.darkened(0.25))
		"spirit":
			_paint_rect(image, 10, 5, 4, 14, palette.main)
			_paint_rect(image, 7, 8, 10, 3, palette.light)
			_paint_rect(image, 8, 15, 8, 3, palette.main.darkened(0.08))
			_paint_rect(image, 11, 7, 2, 9, palette.bg.darkened(0.2))
		"xp":
			_paint_rect(image, 11, 5, 3, 14, palette.light)
			_paint_rect(image, 5, 11, 14, 3, palette.main)
			_paint_rect(image, 8, 8, 8, 8, palette.main)
			_paint_rect(image, 10, 10, 4, 4, palette.light)
		_:
			_paint_rect(image, 7, 7, 10, 10, palette.main)
	var texture := ImageTexture.create_from_image(image)
	_ability_icon_cache[cache_key] = texture
	return texture


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var stats_panel := PanelContainer.new()
	stats_panel.name = "IconStatusPanel"
	stats_panel.position = Vector2(18, 18)
	stats_panel.size = Vector2(340, 250)
	stats_panel.add_theme_stylebox_override("panel", _panel_style(Color("#111315", 0.86), Color("#9aa0a0", 0.88), 2))
	root.add_child(stats_panel)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 6)
	stats_panel.add_child(stats)
	level_label = Label.new()
	level_label.add_theme_font_size_override("font_size", 18)
	level_label.add_theme_color_override("font_color", Color("#ecebea"))
	level_label.add_theme_color_override("font_shadow_color", Color("#070808"))
	level_label.add_theme_constant_override("shadow_offset_x", 2)
	level_label.add_theme_constant_override("shadow_offset_y", 2)
	stats.add_child(level_label)
	health_value_label = _value_label("0 / 0 HP")
	stats.add_child(_icon_value_row("health", health_value_label))
	health_bar = _bar(Color("#b6bcc1"), "Health")
	stats.add_child(health_bar)
	stamina_value_label = _value_label("0 / 0 Stamina")
	stats.add_child(_icon_value_row("stamina", stamina_value_label))
	stamina_bar = _bar(Color("#aaa69a"), "Stamina")
	stats.add_child(stamina_bar)
	class_resource_label = Label.new()
	class_resource_label.text = "Spirit"
	class_resource_label.add_theme_font_size_override("font_size", 13)
	class_resource_label.custom_minimum_size = Vector2(HUD_BAR_WIDTH, 18)
	class_resource_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	class_resource_row = _icon_value_row("spirit", class_resource_label)
	class_resource_icon = class_resource_row.get_child(0) as TextureRect
	class_resource_row.visible = false
	stats.add_child(class_resource_row)
	class_resource_bar = _bar(Color("#9baeb0"), "Shaman Spirit")
	class_resource_bar.visible = false
	stats.add_child(class_resource_bar)
	xp_value_label = _value_label("0 / 0 XP")
	stats.add_child(_icon_value_row("xp", xp_value_label))
	xp_bar = _bar(Color("#9aa4b1"), "Experience")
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
	profession_label.visible = false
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
	action_bar_style_ready = _panel_style(Color("#161819", 0.94), Color("#d6d8d6"), 2)
	action_bar_style_cooldown = _panel_style(Color("#201d19", 0.94), Color("#b8a98e"), 2)
	action_bar_style_locked = _panel_style(Color("#101112", 0.90), Color("#555b5d"), 1)
	var abilities_panel := PanelContainer.new()
	abilities_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	abilities_panel.position = Vector2(-330, -104)
	abilities_panel.size = Vector2(660, 96)
	abilities_panel.add_theme_stylebox_override("panel", _panel_style(Color("#101112", 0.90), Color("#9fa5a3"), 2))
	root.add_child(abilities_panel)
	var action_box := VBoxContainer.new()
	action_box.add_theme_constant_override("separation", 6)
	abilities_panel.add_child(action_box)
	abilities_label = Label.new()
	abilities_label.add_theme_font_size_override("font_size", 13)
	abilities_label.add_theme_color_override("font_color", Color("#e1e0dd"))
	abilities_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	abilities_label.add_theme_constant_override("shadow_offset_x", 1)
	abilities_label.add_theme_constant_override("shadow_offset_y", 1)
	abilities_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	abilities_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action_box.add_child(abilities_label)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 4)
	action_box.add_child(action_row)
	action_bar_slots.clear()
	action_bar_labels.clear()
	action_bar_icons.clear()
	action_bar_key_labels.clear()
	for index in range(ACTION_BAR_SLOT_COUNT):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = ACTION_SLOT_SIZE
		slot.add_theme_stylebox_override("panel", action_bar_style_locked)
		action_row.add_child(slot)
		action_bar_slots.append(slot)
		var slot_root := Control.new()
		slot_root.custom_minimum_size = ACTION_SLOT_SIZE
		slot.add_child(slot_root)
		var icon := TextureRect.new()
		icon.name = "AbilityIcon"
		icon.custom_minimum_size = ACTION_ICON_SIZE
		icon.position = Vector2(21, 8)
		icon.size = ACTION_ICON_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_root.add_child(icon)
		action_bar_icons.append(icon)
		var key_label := Label.new()
		key_label.name = "KeyLabel"
		key_label.position = Vector2(6, 3)
		key_label.size = Vector2(22, 18)
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_label.add_theme_font_size_override("font_size", 11)
		key_label.add_theme_color_override("font_color", Color("#eaffef"))
		key_label.add_theme_color_override("font_shadow_color", Color.BLACK)
		key_label.add_theme_constant_override("shadow_offset_x", 1)
		key_label.add_theme_constant_override("shadow_offset_y", 1)
		slot_root.add_child(key_label)
		action_bar_key_labels.append(key_label)
		var slot_label := Label.new()
		slot_label.name = "StateLabel"
		slot_label.position = Vector2(4, 44)
		slot_label.size = Vector2(68, 14)
		slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot_label.add_theme_font_size_override("font_size", 10)
		slot_label.add_theme_color_override("font_color", Color("#e4ffed"))
		slot_label.add_theme_color_override("font_shadow_color", Color.BLACK)
		slot_label.add_theme_constant_override("shadow_offset_x", 1)
		slot_label.add_theme_constant_override("shadow_offset_y", 1)
		slot_root.add_child(slot_label)
		action_bar_labels.append(slot_label)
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
	controls_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	controls_panel.position = Vector2(-430, -170)
	controls_panel.size = Vector2(860, 34)
	root.add_child(controls_panel)
	var controls := Label.new()
	controls.text = "WASD · Shift run · Space jump · Ctrl climb · MMB roll · LMB attack · 1/2/3 · E · I/P/B · F5/F9"
	controls.text = "WASD - Shift run - Space jump - Ctrl climb - MMB roll - LMB/RMB attack - 1-4 skills, 5-8 locked - E - I/P/B - F5/F9"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	bar.custom_minimum_size = Vector2(HUD_BAR_WIDTH, 18)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bar.show_percentage = false
	bar.tooltip_text = tooltip
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#07100f", 0.88)
	background.border_color = color.darkened(0.38)
	background.set_border_width_all(1)
	background.corner_radius_top_left = 5
	background.corner_radius_top_right = 5
	background.corner_radius_bottom_left = 5
	background.corner_radius_bottom_right = 5
	bar.add_theme_stylebox_override("background", background)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.border_color = color.lightened(0.28)
	fill.set_border_width_all(1)
	fill.corner_radius_top_left = 5
	fill.corner_radius_top_right = 5
	fill.corner_radius_bottom_left = 5
	fill.corner_radius_bottom_right = 5
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _value_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(HUD_BAR_WIDTH, 18)
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("#f2fff5"))
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


func _panel_style(bg: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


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
