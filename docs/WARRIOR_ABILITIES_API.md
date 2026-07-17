# Warrior — umiejętności i API integracji

Aktualny kontroler `godot/game/scripts/warrior_abilities.gd` implementuje kanoniczną pętlę Weapon Mastera. Fizyczna stamina pozostaje własnością `Player`; kontroler przechowuje wyłącznie Rage.

## Pętla bazowa

| Akcja | API | Zasada |
|---|---|---|
| LMB | `record_basic_hit(hit_count)` | Każde zatwierdzone trafienie daje 14 Rage; pudło wywołuje metodę z zerem albo nie wywołuje jej wcale |
| RMB | `try_use_finisher(context, requested_spend)` | Wydaje 25–100 Rage; ładowanie skaluje koszt, obrażenia, zasięg i kąt |
| Odczyt | `get_ui_snapshot()` | Zwraca Rage, LMB/RMB, cztery sloty, cooldowny i aktywny Weapon Guard |

## Cztery aktywne sloty

| Slot | ID | Koszt Rage | Cooldown | Działanie |
|---:|---|---:|---:|---|
| 1 | `warrior_charge` | 20 | 4 s | atak w kierunku patrzenia i krótki stagger |
| 2 | `warrior_whirlwind` | 30 | 5 s | jeden impuls 360° Weapon Mastera |
| 3 | `warrior_guard_break` | 25 | 5 s | wąski cios i opcjonalne `apply_armor_break(duration)` |
| 4 | `warrior_weapon_guard` | 20 | 8 s | 2,5 s aktywnej redukcji obrażeń do mnożnika 0,45 |

`get_ability_for_slot()` używa numeracji 1–4. `get_incoming_damage_multiplier()` jest odczytywane przez `Player.take_damage()`.

## Minimalne podłączenie

```gdscript
var WarriorAbilities = preload("res://scripts/warrior_abilities.gd")
var warrior_abilities := WarriorAbilities.new()

func _ready() -> void:
	add_child(warrior_abilities)
	warrior_abilities.set_specialization("warrior_blademaster") # stabilny ID save; nazwa Weapon Master

func confirmed_lmb_hit() -> void:
	warrior_abilities.record_basic_hit(1)

func release_rmb(spend: float) -> Dictionary:
	return warrior_abilities.try_use_finisher({
		"source": self,
		"damage": damage,
		"facing": Vector3(sin(rotation.y), 0.0, cos(rotation.y)),
	}, spend)
```

Pole `targets` jest opcjonalne; bez niego kontroler pobiera grupę `enemies`. Cel musi udostępniać `take_damage(amount, attacker_position)`. Opcjonalne metody to `apply_stun(duration)` i `apply_armor_break(duration)`.

Stare ID `warrior_power_strike` i `warrior_battle_cry` są mapowane odpowiednio na `warrior_charge` i `warrior_weapon_guard`. Nie należy ich używać w nowych danych.

Test: `Godot --headless --path godot/game --script res://tests/warrior_abilities_test.gd`.
