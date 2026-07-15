# First Hearth Quest Chain 0.35

## Wynik

Mythbounds ma pierwszy pełny, data-driven rozdział questowy przechodzący przez kilku NPC i istniejące systemy świata. Rozdział nie używa specjalnych skrótów sceny: postęp wywołują te same zakupy, zasoby, placement obozu i spotkania, których używa normalna gra.

## Przebieg

| Etap | NPC start | Cel runtime | NPC oddania | Nagroda |
|---|---|---|---|---|
| A Vessel for the Road | Mira | kup `pusta_fiolka` | Sela | 25 XP, 3 gold |
| Water from First Hearth | Sela | pobierz wodę ze `first_hearth_well` | Nim | 35 XP, 4 gold, bandaż |
| Meadow Remedy | Nim | zbierz `meadow_silverleaf` | Nim | 45 XP, 6 gold, mikstura |
| Camp Before Nightfall | Nim | rozstaw `bedroll` | Mira | 55 XP, 8 gold, Campfire Kit |
| Hold the Night | Mira | odeprzyj `wandering_class_patrol` | Mira | 120 XP, 20 gold, Kaptur Miry i len |

Po ukończeniu rozdziału odblokowuje się istniejący **Scout’s Trail**.

## Ekonomia startu

Nowa postać zaczyna z 6 gold i bez gotowej fiolki wody. Empty Flask kosztuje 1 gold. Nagrody pierwszych trzech etapów doprowadzają gracza dokładnie do 18 gold potrzebnych na Travel Bedroll, więc rozdział da się ukończyć bez losowego dropu i bez ręcznego dodawania przedmiotów.

## Kontrakt runtime

`MythboundsQuestJournal` obsługuje stany:

`locked → available → active → ready_to_turn_in → completed`

Każdy quest ma stabilne `chain_id`, `sequence_number`, `giver_npc_id`, `turn_in_npc_id`, `prerequisite_quest_id`, `next_quest_id`, typ zdarzenia, cel, dialogi oraz atomową nagrodę. Save przechowuje stan według ID, dzięki czemu zmiana kolejności rekordów nie niszczy postępu.

Obsługiwane zdarzenia: `kill`, `collect`, `explore`, `talk`, `craft`, `purchase`, `gather_resource`, `place_camp` i `encounter`.

## CubeForge

Zakładka **Questy** pokazuje pełny formularz i podsumowanie przepływu całego łańcucha. Walidator sprawdza referencje celu, zgodność `next/prerequisite`, unikalność kolejności, cykle i dokładnie jeden korzeń łańcucha.

![Quest Chain w CubeForge](screenshots/0.35/cubeforge_first_hearth_quest_chain_035.png)

## Dowód gry

![First Hearth Quest Chain](screenshots/0.35/mythbounds_first_hearth_quest_chain_035.png)

