# Warrior — umiejętności i API integracji

Plik `godot/game/scripts/warrior_abilities.gd` jest niezależnym kontrolerem trzech aktywnych umiejętności. Nie wymaga zmian w scenie, dopóki nie zostanie dołączony do gracza.

## Umiejętności

| ID | Nazwa | Koszt | Cooldown | Działanie |
|---|---|---:|---:|---|
| `warrior_power_strike` | Potężne cięcie | 18 | 3,5 s | 175% obrażeń w stożku, krótkie ogłuszenie, jeśli cel je obsługuje |
| `warrior_whirlwind` | Wir stali | 32 | 7 s | 90% obrażeń wszystkim celom w promieniu 3,25 m |
| `warrior_battle_cry` | Okrzyk bojowy | 20 | 14 s | +30% wszystkich obrażeń przez 6 s |

Specjalizacja `warrior_blademaster` (Mistrz Ostrza) zmienia Wir stali w Taniec ostrzy: koszt 24, cooldown 5 s, 125% obrażeń i promień 3,8 m.

## Minimalne podłączenie

```gdscript
var WarriorAbilities = preload("res://scripts/warrior_abilities.gd")
var warrior_abilities := WarriorAbilities.new()

func _ready() -> void:
	add_child(warrior_abilities)
	warrior_abilities.set_specialization("warrior_blademaster")
	warrior_abilities.ui_state_changed.connect(_on_ability_ui_changed)

func use_warrior_ability(ability_id: String) -> void:
	var result := warrior_abilities.try_use(ability_id, {
		"source": self,
		"stamina": stamina,
		"damage": damage,
		"facing": Vector3(sin(rotation.y), 0.0, cos(rotation.y)),
	})
	if result.success:
		stamina = result.stamina_after
```

Pole `targets` jest opcjonalne. Bez niego kontroler pobiera węzły z grupy `enemies`. Cel musi mieć metodę `take_damage(amount, attacker_position)`. Opcjonalna metoda `apply_stun(duration)` pozwala Potężnemu cięciu ogłuszyć cel.

Przy obliczaniu zwykłego ataku należy przemnożyć obrażenia przez `get_outgoing_damage_multiplier()`, aby Okrzyk bojowy wpływał także na podstawowy atak.

## Dane dla HUD-u

`get_ui_snapshot(stamina)` zwraca trzy wpisy zawierające ID, nazwę, opis, planowaną ścieżkę ikony, koszt, pełny i pozostały cooldown, stosunek cooldownu oraz `available`. Zwraca też aktywną specjalizację i czas Okrzyku bojowego.

Sygnały: `ability_used`, `ability_failed`, `cooldowns_changed`, `buff_changed`, `specialization_changed` i `ui_state_changed`.

Test: `Godot --headless --path godot/game --script res://tests/warrior_abilities_test.gd`.
