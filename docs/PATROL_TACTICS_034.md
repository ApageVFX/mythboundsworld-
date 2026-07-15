# Patrol Tactics 0.34

## Cel

Trzyosobowy patrol podczas nocnego odpoczynku nie jest już zbiorem trzech niezależnych przeciwników. Jedna lekka instancja `MythboundsPatrolTacticsController` wybiera wspólny cel, rozsyła rozkaz walki lub odwrotu i zbiera czytelne sygnały abilities.

## Skład startowy

| Klasa | Rola | Abilities |
|---|---|---|
| Warrior | Vanguard | `shield_wall`, `power_strike` |
| Hunter | Skirmisher | `pinning_shot`, `quick_volley` |
| Mage | Artillery | `arc_burst`, `frost_nova` |

Warrior utrzymuje przód i przy 58% HP może aktywować Shield Wall. Hunter utrzymuje dystans i naprzemiennie używa Pinning Shot oraz Quick Volley. Mage walczy z tyłu, ale przy skróceniu dystansu może użyć Frost Nova.

## Wspólna taktyka

- jeden focus target dla całej grupy;
- decyzja grupowa odświeżana co 0,25 s, zamiast ciężkiego planowania na każdym członku;
- odwrót, gdy zostanie jeden członek albo średnie HP grupy spadnie do 28%;
- wspólny punkt ucieczki 14 m za kotwicą spotkania;
- maksymalnie 8 s na zejście patrolu ze sceny;
- sygnały `tactic_changed`, `ability_ordered`, `retreat_started` i `encounter_resolved`.

## Dane CubeForge

Rekord `rest_encounters/wandering_class_patrol` zawiera:

- `tactic_profile = coordinated_patrol`;
- `patrol_loadouts` — po jednej linii `class_id, role, ability|ability`;
- `focus_range`;
- `retreat_health_ratio`;
- `retreat_member_count`;
- `retreat_timeout_seconds`.

Walidator wymaga dokładnie jednego loadoutu dla każdej klasy z `class_pool`. Role muszą należeć do `vanguard`, `skirmisher`, `artillery` albo `support`.

## Budżet UHD 620

- tylko jeden kontroler na trzy postacie;
- najwyżej sześć MultiMesh draw groups na członka;
- kolorowy voxel nad głową koduje rolę bez dodatkowego draw group;
- brak nawigacyjnego pathfindingu i brak nowych tekstur;
- benchmark 0.34: około 145 FPS, 959 węzłów, jeden kontroler i trzech członków.

## Pliki runtime

- `godot/game/scripts/encounters/patrol_tactics_controller.gd`;
- `godot/game/scripts/encounters/patrol_enemy.gd`;
- `godot/game/scripts/encounters/patrol_enemy_visual.gd`;
- `godot/game/scripts/game.gd`;
- `godot/game/data/cubeforge_game_data.json`.
