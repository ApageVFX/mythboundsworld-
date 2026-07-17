# Słownik danych CubeForge

## Projekt

Główny obiekt:

```json
{
  "format": "kostka-forge-project",
  "version": 1,
  "meta": {},
  "settings": {},
  "assets": {},
  "data": {}
}
```

## Konwencje

- ID: `^[a-z0-9_]+$`.
- Referencja pojedyncza: tekstowe ID.
- Referencje mnogie: obecnie lista CSV w stringu.
- Puste odwołanie: `""`.
- Liczby są liczbami JSON, nie sformatowanym tekstem.
- Kolory: `#RRGGBB`.
- Ścieżki Godot: docelowo relatywne wobec `res://` lub jawnie dokumentowane.

## meta

| Pole | Typ | Znaczenie |
|---|---|---|
| name | string | Nazwa projektu |
| author | string | Autor |
| created | ISO string | Data utworzenia |
| updated | ISO string | Ostatnia aktualizacja |

## settings

| Pole | Typ | Domyślne | Znaczenie |
|---|---:|---:|---|
| voxel_size | number | 1 | Skala jednostki voxelowej |
| world_seed | number | 12345 | Seed świata |
| chunk_size | integer | 16 | Rozmiar logicznego chunka |
| view_distance | integer | 6 | Zasięg chunków |
| player_race | ID | czlowiek | Rasa domyślna |
| player_class | ID | warrior | Klasa domyślna |
| start_biome | ID | opcjonalne | Biom startowy |
| max_level | integer | 50 | Maksymalny poziom |
| xp_base | number | 100 | Bazowa wartość krzywej XP |
| xp_growth | number | 1.16 | Mnożnik wzrostu |
| specialization_level | integer | 10 | Poziom wyboru specjalizacji |
| talent_point_every | integer | 3 | Odstęp przyznawania punktów |

## races

| Pole | Typ | Referencja / uwagi |
|---|---|---|
| id | string | wymagane |
| name | string | nazwa UI |
| description | string | opis |
| male_model | path | model male |
| female_model | path | model female |
| male_body_type_1_model | model ref | ciało male, typ 1 |
| male_body_type_2_model | model ref | ciało male, typ 2 |
| female_body_type_1_model | model ref | ciało female, typ 1 |
| female_body_type_2_model | model ref | ciało female, typ 2 |
| genders | CSV | zwykle `male, female` |
| animation_set | ID | `animation_sets` |
| passive_ability | ID | `abilities` |
| base_health | number | statystyka bazowa |
| base_speed | number | statystyka bazowa |
| trait_slots | integer | dodatkowe traity |
| allowed_traits | CSV IDs | `traits` |
| skin_palette | CSV colors | paleta |
| tags | CSV | klasyfikacja |

## assets.models

| Pole | Typ | Uwagi |
|---|---|---|
| id | string | stabilne ID modelu |
| format | const | `cubeforge-model` |
| version | integer | obecnie 5 |
| category | enum | weapon/armor/potion/material/tool/item/character/tree/rock/cloud/plant/building/terrain/effect |
| gridSize | integer | rozmiar przestrzeni X×Z |
| maxY | integer | maksymalna liczba poziomów Y |
| voxel_scale | number > 0 | fizyczny rozmiar jednego voxela w Godot; Postać HD: `0.04` |
| layers | array | nazwa, widoczność i blokada poziomów |
| voxels | array | pozycja `[x,y,z]` i kolor `#RRGGBB` |
| bounds | object | opcjonalne granice `min`/`max` używane przez szybki runtime mesh |
| greedy_quads | array | opcjonalna prekompilowana lista połączonych powierzchni `[face, plane, u, v, width, height, color]`; zachowuje voxelowy wygląd bez osobnego sześcianu dla każdego voxela |
| thumbnail | data URL | miniatura WebP generowana przy publikowaniu; opcjonalna dla starszych assetów |
| updated_at | ISO datetime | czas ostatniego publikowania modelu |

## assets.character_parts

Biblioteka rezerwuje 20 slotów twarzy i 20 slotów fryzur na każdą rasę oraz dwa typy ciała dla male/female. Sloty są lekkimi metadanymi; puste nie zawierają voxeli.

| Pole | Typ | Uwagi |
|---|---|---|
| slot_id | string | stabilny klucz slotu |
| race_id | ID | `races` |
| part_type | enum | body/face/hair/complete |
| gender | enum | all/male/female |
| body_type | enum | all/body_type_1/body_type_2 |
| variant | integer | 1–20 |
| model_ref | model ref | puste do czasu publikacji |
| status | enum | empty/ready |

## character_looks

| Pole | Typ | Uwagi |
|---|---|---|
| id | string | wymagane |
| name | string | nazwa zestawu |
| race | ID | `races` |
| gender | enum | male/female |
| body_type | enum | body_type_1/body_type_2 |
| body_model | model ref | ciało |
| face_model | model ref | twarz |
| hair_model | model ref | fryzura |
| complete_model | model ref | opcjonalny model zastępujący części |
| face_slot | integer | 1–20 |
| hair_slot | integer | 1–20 |
| skin_color | HEX | kolor skóry |
| hair_color | HEX | kolor włosów |

## classes

| Pole | Typ | Uwagi |
|---|---|---|
| id | string | wymagane |
| name | string | nazwa UI |
| resource | enum | mana/spirit/rage/focus/rhythm; fizyczna stamina jest osobna |
| basic_attack | ID | akcja LMB z `abilities`; generuje zasób tylko po trafieniu |
| right_mouse_ability | ID | ładowana akcja RMB; koszt 25–100 |
| active_slot_count | integer | zawsze 4 w bazowym rosterze |
| ability_pool | CSV IDs | wszystkie aktywne zdolności obu specjalizacji |
| passive_ability | ID | `abilities` |
| starting_abilities | CSV IDs | `abilities` |
| allowed_races | CSV IDs | `races` |
| base_health_bonus | number | bonus bazowy |
| base_damage_bonus | number | bonus bazowy |
| base_armor_bonus | number | bonus bazowy |
| specializations | CSV IDs | `specializations` |
| tags | CSV | klasyfikacja |

## specializations

| Pole | Typ | Uwagi |
|---|---|---|
| id | string | wymagane |
| class_id | ID | `classes` |
| unlock_level | integer | poziom |
| passive_ability | ID | `abilities` |
| signature_ability | ID | `abilities` |
| abilities | CSV IDs | dokładnie sześć zdolności aktywnych/ultimate specjalizacji |
| talent_tree | ID | `talent_trees` |

## talent_trees

Obecne `nodes` jest tekstem liniowym. Format przejściowy:

```text
node_id | required_level | cost | description
```

Docelowo należy zmienić na tablicę obiektów:

```json
{
  "id": "fundament",
  "required_level": 12,
  "cost": 1,
  "prerequisites": [],
  "effect": {"kind": "ability_modifier", "target": "ciecie"}
}
```

Zmiana wymaga migracji wersji formatu.

## traits

| Pole | Typ | Uwagi |
|---|---|---|
| stat | enum | health/speed/damage/armor/stamina/crit_chance/loot_luck |
| operation | enum | add/multiply/override |
| value | number | np. 8 albo 1.08 |
| rarity | enum | common–legendary |
| incompatible_traits | CSV IDs | `traits` |

Należy dodać w przyszłości `priority` albo jednoznaczną kolejność operacji.

## abilities

| Pole | Typ | Uwagi |
|---|---|---|
| kind | enum | melee/ranged/magic/movement/healing/passive |
| input_role | enum | lmb/rmb/active/ultimate/passive |
| damage | number | moc obrażeń lub leczenia |
| cooldown | seconds | czas odnowienia |
| resource_cost | number | koszt zasobu klasy, 0–100 |
| resource_gain | number | przyrost zasobu po zatwierdzonym trafieniu; zwykle tylko LMB |
| stamina_cost | number | starszy alias zgodności runtime; nie oznacza fizycznej staminy ruchu |
| range | number | zasięg |
| unlock_tier | integer | 0 dla LMB/RMB/pasywki, 1–4 dla drzewka |
| max_charges | integer | początkowy limit ładunków |
| charge_recovery | seconds | odnowienie jednego ładunku |
| granted_trait | ID | `traits`, dla pasywek |
| effect_tags | CSV | tagi efektów |
| animation | string | logiczna nazwa animacji |
| projectile_model | path | opcjonalny model |

W przyszłości `damage` należy zastąpić bardziej ogólną listą efektów.

## items

Typy: `weapon`, `armor`, `consumable`, `material`, `tool`, `placeable`, `quest`, `misc`. `placeable` oznacza przedmiot ekwipunku, który może utworzyć obiekt świata, np. element biwaku.

Referencje:

- `abilities` → `abilities`;
- `traits` → `traits`;
- `weapon_skill` → `weapon_skills`;
- `allowed_classes` → opcjonalna lista CSV rekordów `classes`; pusta lista nie dodaje ograniczenia ponad typ pancerza;
- `affix_pool` → `affix_pools`;
- `model` → ścieżka pliku albo odwołanie `cubeforge://models/<id>` do modelu osadzonego w `assets.models`.
- przedmioty użytkowe: `consumable_type`, `use_time`, `can_move_while_using`, `interrupt_on_damage`, `effect_duration`, `cooldown`, `effect_stat`, `effect_operation`, `effect_value`.

`random_mode` ma wartość `fixed` albo `affixes`. Przedmiot z trybem `affixes` nadal jest bazą o stałym modelu, slocie i statystykach, na którą nakłada się cechy z dozwolonej puli.

Pola statystyk przedmiotu: `strength`, `agility`, `intellect`, `stamina`, `spirit`, `crit_rating`, `haste_rating`, `mastery_rating`, `versatility_rating`. `armor_type` przyjmuje `none`, `cloth`, `leather`, `mail` albo `plate`.

## stat_definitions i stat_profiles

`stat_definitions` opisuje uniwersalne znaczenie statystyki. `stat_profiles` wskazuje klasę, główną statystykę oraz wagi `strength_weight`, `agility_weight` i `intellect_weight`. Klasa odwołuje się do profilu przez `stat_profile` oraz definiuje `preferred_armor` i listę `allowed_armor`.

## weapon_skills

Definicje biegłości rodzajów broni. Najważniejsze pola: `weapon_tags`, `max_skill`, `xp_per_use`, `xp_per_level`, `damage_per_point`, `accuracy_per_point`. W runtime 0.23 `damage_per_point` jest procentem obrażeń za punkt i wpływa na ataki podstawowe oraz zdolności. `accuracy_per_point` jest wyliczane, ale nie steruje jeszcze szansą trafienia.

## professions

Profesje są dostępne dla wszystkich postaci. `category` przyjmuje `gathering`, `crafting` albo `secondary`. `stations` i `resource_tags` są listami tagów rozdzielonych przecinkami.

Runtime 0.24 wymaga dokładnie sześciu aktywnych rekordów: `mining`, `herbalism`, `fishing`, `first_aid`, `alchemy`, `blacksmithing`. `max_skill` wynosi 100. `activity_type` rozdziela zachowanie `gathering` od `crafting`, `sort_order` steruje stabilną kolejnością menu, a `name_key` i `description_key` wskazują angielski katalog gameplay UI. `category=secondary` dotyczy Fishing i First Aid, niezależnie od ich typu aktywności.

## affixes i affix_pools

Afiks definiuje pozycję w nazwie, minimalną rzadkość i poziom, tagi przedmiotów, statystykę, operację, zakres wartości oraz wagę. Pula przechowuje referencje do afiksów i liczbę losowań.

## creatures

Łączy:

- opcjonalną rasę;
- model;
- zakres poziomów;
- bazowe `health`, `damage` i `xp_reward` dla `level_min`;
- opcjonalne `health_growth`, `damage_growth` i `xp_growth` stosowane potęgowo za każdy poziom w zakresie;
- behavior;
- biomy;
- abilities;
- traits;
- loot table.

Behavior enum: `passive`, `neutral`, `aggressive`, `flee`, `friendly`.

Runtime 0.23 ustala poziom jako `clamp(player_level, level_min, level_max)`. Współczynniki są wartościami dziesiętnymi, np. `0.18` oznacza 18% wzrostu na krok. Brak pola używa domyślnie 18% health, 10% damage i 12% XP. Stworzenie nie skaluje się ponad `level_max`.

## biomes

Teren: plains/forest/mountains/desert/snow/swamp/ocean/caves.

Temperatura i wilgotność są liczbami wejściowymi do selekcji biomu. Wysokości określają dozwolony zakres. Palety i modele roślin sterują wyglądem.

## settlements

Pełnoprawne definicje deterministycznych osad. `settlement_type` przyjmuje `racial` albo `mixed`, a `placement_mode` wartość `fixed` albo `seeded_chunk`. Pierwsza osada `first_hearth` jest stałym service hubem Purriańskiej Łąki.

| Pole | Typ | Znaczenie |
|---|---|---|
| id | ID | stabilne ID definicji osady |
| name | string | angielska nazwa robocza |
| name_key | string | klucz nazwy gameplay UI |
| description_key | string | klucz opisu gameplay UI |
| settlement_type | enum | `racial` lub `mixed` |
| placement_mode | enum | `fixed` lub `seeded_chunk` |
| biomes | CSV IDs | dozwolone rekordy `biomes` |
| host_race | ID | gospodarz osady rasowej; `races` |
| resident_race_weights | weighted lines | po jednej linii `race_id, weight` |
| population_min / population_max | integer | dozwolony zakres populacji |
| fixed_chunk_x / fixed_chunk_z | integer | pozycja dla `placement_mode=fixed` |
| bounds_radius | number | maksymalny lokalny promień POI |
| seed_salt | integer | stabilna sól generatora |
| generation_version | integer | wersja kontraktu losowania |
| visual_set | string | logiczny zestaw architektury i dekoracji |
| poi_layout | pipe-separated lines | lokalne POI osady |
| enabled | yes/no | czy definicja może być użyta |

Wagi nie muszą sumować się do 100, ale każda musi być dodatnia. Osada rasowa wymaga istniejącego gospodarza z ponad połową łącznej wagi. Osada mieszana wymaga co najmniej dwóch ras i pustego `host_race`.

Format jednej linii `poi_layout`:

```text
poi_id | poi_type | x | y | z | yaw_degrees | visual_ref | station_type
```

Dozwolone typy MVP: `center`, `residence`, `service`, `station`, `well`, `decoration`, `player_spawn`. Dozwolone stanowiska danych osady: `none`, `anvil`, `workbench`, `alchemy_table`, `first_aid`. Każda osada ma dokładnie jeden POI `center`.

Deterministyczna instancja powinna mieszać `settings.world_seed`, ID osady, współrzędne chunku, `seed_salt` i `generation_version`. Układ, populacja, rasa oraz wygląd NPC korzystają z osobnych nazwanych strumieni, aby dodanie dekoracji nie zmieniało mieszkańców.

## settlement_npcs

Rekord jest stabilnym slotem NPC albo archetypem populacji. Runtime może utworzyć ID instancji jako `settlement_instance/npc_record/index`.

| Pole | Typ | Znaczenie |
|---|---|---|
| id | ID | stabilne ID slotu |
| settlement | ID | rekord `settlements` |
| display_name | string | angielska nazwa robocza |
| name_key / dialogue_key | string | klucze angielskiego UI i dialogu |
| npc_kind | enum | `service` albo `resident` |
| service_type | enum | `none`, `trainer`, `recipe_merchant`, `blacksmith`, `general_merchant` |
| spawn_mode | enum | `unique` albo `population` |
| count_min / count_max | integer | zakres liczby instancji |
| race_mode | enum | `fixed` albo `settlement_weighted` |
| race | ID | `races`; wymagane tylko dla `fixed` |
| gender | enum | `male`, `female`, `seeded` |
| body_type | enum | `body_type_1`, `body_type_2`, `seeded` |
| character_look | ID | opcjonalny rekord `character_looks` |
| class_id | ID | opcjonalny rekord `classes` |
| specialization_id | ID | opcjonalny rekord `specializations` |
| poi_id | string | lokalny anchor z `poi_layout` osady |
| station_type | enum | wymagane stanowisko usługi |
| offer_items | CSV IDs | oferta z `items` |
| offer_recipes | CSV IDs | oferta z `recipes` |
| respec_cost | number | jawna cena resetu talentów |
| price_multiplier | number > 0 | mnożnik bazowego `items.value` |
| seed_salt | integer | niezależna sól NPC |
| enabled | yes/no | czy slot jest aktywny |

`unique` zawsze ma zakres 1–1. Blacksmith wymaga `station_type=anvil` i wskazuje POI również oznaczony jako `anvil`. Recipe merchant musi mieć `offer_recipes`, general merchant `offer_items`, a trainer nieujemny `respec_cost`. Osada oznaczona tagiem `service_hub` wymaga dokładnie jednego NPC każdego z czterech typów usługowych.

## camping_items

Pierwszoklasowa kolekcja wiąże przedmiot ekwipunku i recepturę z regułami stawiania oraz odpoczynku. Początkowy zestaw obejmuje `campfire`, `travel_bedroll` i `trail_tent`; powiązane zasoby to `loose_stone` i `firewood`.

| Pole | Typ | Znaczenie |
|---|---|---|
| id | ID | stabilne ID definicji biwaku |
| item_id | ID | przedmiot typu `placeable` z `items` |
| recipe_id | ID | receptura z `recipes`; jej `result_item` musi odpowiadać `item_id` |
| name_key / description_key | string | angielskie klucze runtime zaczynające się od `camping.` |
| camp_role | enum | `fire`, `bedroll` albo `tent`; aktywne role są unikalne |
| placement_type | enum | `ground`, `sleep_surface` albo `shelter` |
| placement_tags | CSV | wymagania miejsca, np. `outdoors, flat, non_combat` |
| placement_costs | weighted lines | po jednej linii `item_id, count`; count jest dodatnią liczbą całkowitą |
| setup_seconds / pack_seconds | number >= 0 | czas ustawienia i złożenia |
| placement_radius | number > 0 | zajmowany promień świata |
| sleep_enabled | yes/no | ognisko ma `no`, posłanie i namiot `yes` |
| rest_regen_multiplier | number > 0 | mnożnik odzyskiwania podczas odpoczynku |
| encounter_risk_multiplier | number > 0 | mnożnik szansy przerwania odpoczynku |
| rest_quality | integer 0–3 | jakościowy poziom odpoczynku |
| visual_ref | string | model albo proceduralny asset voxelowy |
| enabled | yes/no | czy definicja jest aktywna |

Migracja `migrateCamping()` uzupełnia brakującą kolekcję tylko w projektach z bazowym katalogiem Mythbounds. Dodaje brakujące rekordy po ID, w istniejących rekordach `camping_items` uzupełnia wyłącznie brakujące pola i dopisuje przedmioty biwakowe do oferty general merchant bez usuwania własnych wpisów użytkownika.

## rest_encounters

Definicje przyszłych wyników losowanych podczas snu poza bezpieczną osadą. Rekord nie uruchamia jeszcze runtime’u — dostarcza stabilny, edytowalny kontrakt dla selektora spotkań.

| Pole | Typ | Znaczenie |
|---|---|---|
| id | ID | stabilne ID wyniku |
| name_key / description_key | string | angielskie klucze runtime z prefiksem `rest_encounter.` |
| outcome_type | enum | `biome_animal` albo `class_patrol` |
| biomes | CSV IDs | dozwolone rekordy `biomes` |
| chance_weight | number > 0 | względna waga w puli spotkań |
| minimum_rest_seconds | number >= 0 | najwcześniejszy moment możliwego przerwania snu |
| wake_player | yes/no | czy wynik kończy przyspieszony odpoczynek |
| party_size | integer > 0 | liczba tworzonych członków; patrol klasowy wymaga dokładnie 3 |
| creature_pool | weighted lines | `creature_id, weight`; używane wyłącznie przez `biome_animal` |
| class_pool | weighted lines | `class_id, weight`; używane wyłącznie przez `class_patrol` |
| level_offset_min / level_offset_max | integer | zakres poziomu względem gracza |
| spawn_radius | number > 0 | docelowa odległość pojawienia się |
| disposition | enum | `hostile` albo `neutral` |
| enabled | yes/no | czy definicja bierze udział w losowaniu |
| tags | CSV | dodatkowy kontekst przyszłego selektora |

Seed 0.27 zawiera `meadow_animal_wakeup`, które wybiera zwierzę występujące w `zielone_laki`, oraz `wandering_class_patrol`: wrogi patrol dokładnie trzech przeciwników losowanych z klas Warrior, Hunter i Mage. Walidator sprawdza referencje, dodatnie i niepowtórzone wagi, zgodność puli z typem wyniku, nakładanie biomów zwierzęcia, dokładny rozmiar patrolu oraz zakres poziomów. Migracja dodaje brakujące ID i uzupełnia tylko brakujące pola istniejących rekordów, więc nie nadpisuje ustawień użytkownika.

## loot_tables

Obecny wpis:

```text
item_id, weight, min, max
```

Każda linia jest osobną możliwością. `rolls` określa liczbę losowań.

## recipes

Składnik:

```text
item_id, count
```

Pola: profession, required_skill, `learn_source`, `vendor_price`, station, craft_time, result_item, result_count, ingredients, required_trait.

`learn_source` przyjmuje `default`, `vendor`, `quest` albo `drop`. `default` jest znane bez odblokowania. Receptura `vendor` wymaga dodatniego `vendor_price` i powinna występować w `offer_recipes` NPC typu `recipe_merchant`. Migracja starszych projektów ustawia brakujące `learn_source=default` i `vendor_price=0`.

## quests

Rodzaje zdarzeń: `kill`, `collect`, `explore`, `talk`, `craft`, `purchase`, `gather_resource`, `place_camp` oraz `encounter`.

Quest runtime ma `chain_id`, nieujemny `chain_priority` i unikalny w obrębie łańcucha `sequence_number`. Niższy priorytet wybiera wcześniejszy rozdział dziennika. `giver_npc_id` oraz `turn_in_npc_id` wskazują `settlement_npcs`; NPC rozpoczynający i odbierający nie muszą być tą samą postacią. `prerequisite_quest_id` wskazuje wymagany wcześniejszy quest, a `next_quest` kolejny etap. Następny etap musi zwrotnie wskazywać bieżący jako prerequisite.

Pola `objective_label`, `dialogue_offer`, `dialogue_progress`, `dialogue_ready` i `dialogue_complete` są angielskim tekstem runtime. `reward_xp` i `reward_gold` są nieujemne, a `reward_items` wskazuje przedmioty. Dziennik zapisuje osobno stan każdego zadania: locked, available, active, ready_to_turn_in lub completed. Nagroda jest wypłacana atomowo tylko raz u skonfigurowanego odbiorcy.

`target` jest semantyczne zależnie od rodzaju. `collect` i `purchase` wskazują `items`; `gather_resource` wskazuje `world_resources`; `place_camp` wskazuje ID albo `camp_role` z `camping_items`; `encounter` wskazuje `rest_encounters`; `kill` wskazuje `creatures`. Walidator sprawdza te zależności, pojedynczy korzeń łańcucha, powtórzone numery etapów, brakujące referencje, samozapętlenia oraz cykle.

Rozdział `first_hearth_preparations` ma pięć etapów: zakup Empty Flask, napełnienie przy `first_hearth_well`, zebranie `meadow_silverleaf`, ustawienie bedrolla i odparcie `wandering_class_patrol`. Po nim pozostaje dostępny czteroetapowy `scouts_trail` Miry.

## animation_sets

Przechowuje kompletny zestaw lekkich animacji części sztywnych. Pola `model_ref`, `rig_profile`, `fps`, `blend_time` i `parts` opisują model oraz strukturę. `clips` zawiera klipy tworzone w Animation Studio.

Klip ma stabilne `id`, `name`, dodatnie `duration`, `fps` 1–60, `loop`, `tracks` oraz opcjonalne `events`. Ścieżka wskazuje nazwaną część z `parts` i przechowuje posortowane `keyframes`. Każda klatka ma czas w sekundach, trzy tablice `[x,y,z]` dla `position`, `rotation` w stopniach oraz `scale`, a także `easing`: `smooth`, `linear` albo `step`.

`root` jest obowiązkową częścią. Profile bazowe to `humanoid`, `creature`, `environment` i `custom`. Starsze pola nazw klipów (`idle`, `walk`, `run`, `roll`, `attack`, `hurt`, `death`) pozostają obsługiwane dla zgodności i wskazują ID klipów w `clips`.

## Migracje

Każda niekompatybilna zmiana:

1. podnosi `version`;
2. ma funkcję migracji przy imporcie;
3. zachowuje kopię źródłowego pliku;
4. aktualizuje schema, loader, UI i dokumentację;
5. ma fixture starej wersji i test migracji.
