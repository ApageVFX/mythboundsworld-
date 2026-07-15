# Quest Chain Manager — implemented contract

Status: **wdrożony w Mythbounds 0.35 i CubeForge Desktop 0.29.0**.

## Cel

Quest może rozpocząć się u jednego NPC, zakończyć u innego, reagować na normalne zdarzenia gameplayu i odblokować kolejny etap przez stabilne ID. Runtime nie zależy od pozycji rekordu w tablicy ani od jednej konkretnej sceny.

## Pola

- `chain_id`, `chain_priority`, `sequence_number` — rozdział i kolejność;
- `giver_npc_id`, `turn_in_npc_id` — NPC oferty i oddania;
- `prerequisite_quest_id`, `next_quest_id` — jawne połączenie etapów;
- `kind`, `target`, `target_count`, `objective_label` — zdarzenie gameplayu;
- `dialogue_offer`, `dialogue_progress`, `dialogue_ready`, `dialogue_complete` — angielski dialog;
- `reward_xp`, `reward_gold`, `rewards` — atomowa nagroda.

Referencje używają stabilnych ID. CubeForge propaguje zmianę ID w polach referencyjnych i zgłasza brakujące cele.

## Stany runtime

`locked → available → active → ready_to_turn_in → completed`

- giver oferuje tylko `available`;
- zdarzenia aktualizują tylko `active`;
- turn-in wymaga właściwego NPC;
- nagroda jest wypłacana jeden raz;
- ukończenie odblokowuje następcę, ale go automatycznie nie przyjmuje;
- save importuje postęp po ID, także ze starszego formatu Scout’s Trail.

## Zdarzenia

`kill`, `collect`, `explore`, `talk`, `craft`, `purchase`, `gather_resource`, `place_camp`, `encounter`.

Semantyka `target` jest walidowana względem odpowiedniej kolekcji: przedmiotów, stworzeń, zasobów świata, biwakowania lub spotkań.

## Edytor

Zakładka **Questy** ma listę, inspector i podsumowanie całego przepływu. Walidator wykrywa brakujące referencje, samopołączenia, cykle, wiele korzeni, duplikaty kolejności i niespójne pary `next/prerequisite`.

Pierwszą implementacją referencyjną jest [First Hearth Quest Chain 0.35](FIRST_HEARTH_QUEST_CHAIN_035.md).
