class_name MythboundsThreatMarker
extends Label3D

## Kolor zagrożenia nad przeciwnikiem zamiast liczby poziomu
## (MYTHBOUNDS_VISION: "Kolor zagrożenia zamiast poziomu przeciwnika").

const CombatBalance = preload("res://scripts/combat_balance.gd")
const REFRESH_INTERVAL := 0.5

var _enemy: Node3D
var _timer := 0.0


static func attach(enemy: Node3D, height: float = 2.1) -> void:
	if enemy.get_node_or_null("ThreatMarker") != null:
		return
	var marker := MythboundsThreatMarker.new()
	marker.name = "ThreatMarker"
	marker._enemy = enemy
	marker.position = Vector3(0.0, height, 0.0)
	enemy.add_child(marker)


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	font_size = 26
	outline_size = 8
	text = "◆"
	_refresh()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = REFRESH_INTERVAL
		_refresh()


func _refresh() -> void:
	if not is_instance_valid(_enemy):
		queue_free()
		return
	var raw: Variant = _enemy.get("enemy_level")
	var level := int(raw) if raw != null else 1
	var state := get_node_or_null("/root/GameState")
	var player_level := int(state.get("level")) if state != null else 1
	var color_id := CombatBalance.threat_color(player_level, level)
	modulate = Color(CombatBalance.threat_color_hex(color_id))
	modulate.a = 0.55 if color_id == CombatBalance.THREAT_GRAY else 1.0
