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
| resource | enum | stamina/mana/spirit/rage/focus |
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
| damage | number | moc obrażeń lub leczenia |
| cooldown | seconds | czas odnowienia |
| stamina_cost | number | koszt wspólnej puli |
| range | number | zasięg |
| granted_trait | ID | `traits`, dla pasywek |
| effect_tags | CSV | tagi efektów |
| animation | string | logiczna nazwa animacji |
| projectile_model | path | opcjonalny model |

W przyszłości `damage` należy zastąpić bardziej ogólną listą efektów.

## items

Typy: `weapon`, `armor`, `consumable`, `material`, `tool`, `quest`.

Referencje:

- `abilities` → `abilities`;
- `traits` → `traits`;
- `weapon_skill` → `weapon_skills`;
- `affix_pool` → `affix_pools`;
- `model` → ścieżka pliku albo odwołanie `cubeforge://models/<id>` do modelu osadzonego w `assets.models`.
- przedmioty użytkowe: `consumable_type`, `use_time`, `can_move_while_using`, `interrupt_on_damage`, `effect_duration`, `cooldown`, `effect_stat`, `effect_operation`, `effect_value`.

`random_mode` ma wartość `fixed` albo `affixes`. Przedmiot z trybem `affixes` nadal jest bazą o stałym modelu, slocie i statystykach, na którą nakłada się cechy z dozwolonej puli.

Pola statystyk przedmiotu: `strength`, `agility`, `intellect`, `stamina`, `spirit`, `crit_rating`, `haste_rating`, `mastery_rating`, `versatility_rating`. `armor_type` przyjmuje `none`, `cloth`, `leather`, `mail` albo `plate`.

## stat_definitions i stat_profiles

`stat_definitions` opisuje uniwersalne znaczenie statystyki. `stat_profiles` wskazuje klasę, główną statystykę oraz wagi `strength_weight`, `agility_weight` i `intellect_weight`. Klasa odwołuje się do profilu przez `stat_profile` oraz definiuje `preferred_armor` i listę `allowed_armor`.

## weapon_skills

Definicje biegłości rodzajów broni. Najważniejsze pola: `weapon_tags`, `max_skill`, `xp_per_use`, `xp_per_level`, `damage_per_point`, `accuracy_per_point`.

## professions

Profesje są dostępne dla wszystkich postaci. `category` przyjmuje `gathering`, `crafting` albo `secondary`. `stations` i `resource_tags` są listami tagów rozdzielonych przecinkami.

## affixes i affix_pools

Afiks definiuje pozycję w nazwie, minimalną rzadkość i poziom, tagi przedmiotów, statystykę, operację, zakres wartości oraz wagę. Pula przechowuje referencje do afiksów i liczbę losowań.

## creatures

Łączy:

- opcjonalną rasę;
- model;
- zakres poziomów;
- health i damage;
- behavior;
- biomy;
- abilities;
- traits;
- loot table.

Behavior enum: `passive`, `neutral`, `aggressive`, `flee`, `friendly`.

## biomes

Teren: plains/forest/mountains/desert/snow/swamp/ocean/caves.

Temperatura i wilgotność są liczbami wejściowymi do selekcji biomu. Wysokości określają dozwolony zakres. Palety i modele roślin sterują wyglądem.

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

Pola: profession, required_skill, station, craft_time, result_item, result_count, ingredients, required_trait.

## quests

Rodzaje: kill/collect/explore/talk/craft.

Pola target są semantyczne zależnie od rodzaju. W przyszłości walidator powinien mapować rodzaj na oczekiwany typ referencji.

## animation_sets

Przechowuje logiczne nazwy klipów: idle, walk, run, attack, hurt, death oraz blend_time. Nie przechowuje keyframe’ów.

## Migracje

Każda niekompatybilna zmiana:

1. podnosi `version`;
2. ma funkcję migracji przy imporcie;
3. zachowuje kopię źródłowego pliku;
4. aktualizuje schema, loader, UI i dokumentację;
5. ma fixture starej wersji i test migracji.
