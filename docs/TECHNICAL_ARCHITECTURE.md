# Architektura techniczna

## Warstwy

```text
Narzędzia webowe
  ├─ edytor danych
  └─ modeler voxelowy
          │ eksport
          ▼
Artefakty projektu
  ├─ JSON danych
  ├─ JSON modeli
  ├─ OBJ + MTL
  └─ XLSX tracker
          │ import
          ▼
Godot runtime
  ├─ KostkaDB
  ├─ gameplay systems
  ├─ world streaming
  ├─ UI
  └─ save game
```

## Odpowiedzialności

### Narzędzia

- tworzenie i walidacja danych;
- tworzenie modeli;
- śledzenie produkcji;
- brak zależności od runtime silnika.

### KostkaDB

- wczytanie paczki;
- indeksy po ID;
- dostęp do rekordów;
- podstawowe składanie traitów;
- loot;
- krzywa XP;
- fabryka konfiguracji postaci.

KostkaDB nie powinien sterować scenami ani AI.

### Gameplay

Docelowe komponenty oraz ich obecne odpowiedniki:

- CharacterController;
- StatsComponent;
- HealthComponent;
- ResourceComponent;
- AbilityController;
- EquipmentComponent;
- InventoryComponent;
- ExperienceComponent;
- InteractionComponent.

W działającym prototypie `GameState` pełni autorytatywną rolę Inventory/Equipment dla dziesięciu slotów i save v7. `Player` subskrybuje `equipment_changed`, przelicza wspólny snapshot przez `KostkaDB.calculate_class_stats()` i przebudowuje wyłącznie warstwy wizualne. `EquipmentMenu` jest klientem tego stanu, nie osobnym komponentem przechowującym ekwipunek.

### Ekran wyposażenia

```text
Input I
  → game.gd otwiera modal i pauzuje świat
  → EquipmentMenu buduje leniwe UI + SubViewport
  → Tab porusza fokus po kontrolkach
  → wybór slotu filtruje GameState.inventory przez KostkaDB
  → equip_requested / unequip_requested
  → GameState waliduje, zmienia slot i wykonuje autosave
  → equipment_changed odświeża Player, HUD i otwarte menu
```

Zamknięcie usuwa ciężkie drzewo menu. Kopia w `SubViewport` zawiera wyłącznie wizual postaci i aktywne nakładki, bez fizyki, walki, AI lub drugiego źródła statystyk.

### First Hearth i usługi osady

```text
CubeForge settlements + settlement_npcs
  → SettlementCatalog rozwiązuje trwałą instancję
  → WorldPoiSystem streamuje POI razem z chunkami
  → PurrianVillageBuilder tworzy 5 MultiMesh + 6 kolizji
  → NpcServiceProvider opisuje czterech mieszkańców
  → VillageServiceMenu wysyła żądanie
  → VillageServiceSystem ponownie waliduje i dopiero wtedy mutuje stan
```

Menu nie pobiera złota i nie uczy receptury samodzielnie. Blacksmith zwraca link do fizycznego kowadła; istniejący crafting pozostaje jedyną ścieżką wykonania przedmiotu. Statyczna osada i providerzy są zwalniani poza aktywnym POI, a zapisywana jest stabilna instancja, nie całe drzewo sceny.

### Walka

- `MythboundsCombatBalance` — czysta funkcja skalowania stworzeń i estymacji podstawowego TTK;
- DamageService lub CombatResolver;
- Hitbox/Hurtbox;
- AbilityExecution;
- Projectile;
- StatusEffects później;
- CombatEvents do UI i VFX.

Kontrolery stworzeń odczytują rekord z KostkaDB, przekazują go wraz z poziomem gracza do `resolve_enemy_stats()` i zapisują wynik na instancji. Skalowanie wykonuje się przy spawnie, nie co klatkę. Player pobiera bonus zapisanej biegłości z KostkaDB i przekazuje ten sam mnożnik do ataku podstawowego oraz kontekstu zdolności.

### AI

- Sensor/aggro;
- state machine;
- movement/navigation;
- attack decision;
- sleep/activation manager.

### Świat

- WorldManager;
- ChunkManager;
- ChunkGenerator;
- ChunkMeshBuilder;
- BiomeResolver;
- SpawnManager;
- WorldSaveDiff.

## Proponowana struktura projektu Godot

```text
game/
├─ project.godot
├─ addons/kostka_forge/
├─ data/
│  └─ cubeforge_game_data.json
├─ assets/
│  ├─ models/
│  ├─ materials/
│  ├─ audio/
│  └─ ui/
├─ scenes/
│  ├─ bootstrap/
│  ├─ player/
│  ├─ creatures/
│  ├─ world/
│  ├─ items/
│  ├─ ui/
│  └─ tests/
├─ scripts/
│  ├─ core/
│  ├─ combat/
│  ├─ characters/
│  ├─ world/
│  ├─ inventory/
│  └─ save/
└─ tests/
```

## Scena gracza

```text
Player (CharacterBody3D)
├─ CollisionShape3D
├─ VisualRoot
│  └─ Model/Rig
├─ CameraPivot
│  └─ SpringArm3D
│     └─ Camera3D
├─ Hitboxes
├─ InteractionArea
├─ Audio
└─ Components
```

Komponenty mogą początkowo być child nodes z własnym skryptem. Nie buduj skomplikowanego ECS.

## Scena stworzenia

```text
Creature (CharacterBody3D)
├─ CollisionShape3D
├─ VisualRoot
├─ NavigationAgent3D
├─ Hurtbox
├─ AttackOrigin
└─ Components/AI
```

## Eventy

Preferowane sygnały:

- health_changed;
- died;
- damage_received;
- resource_changed;
- ability_started/finished;
- item_added;
- xp_changed;
- level_up;
- chunk_loaded/unloaded.

Unikaj globalnego event busa dla wszystkiego. Autoload może agregować tylko zdarzenia faktycznie globalne.

## Zapis gry

Oddziel:

- definicje statyczne z CubeForge;
- stan postaci;
- różnice świata;
- ustawienia użytkownika.

Uproszczony przykład save; działający prototyp 0.25 używa wersji 7:

```json
{
  "save_version": 7,
  "data_version": 1,
  "character": {},
  "inventory": [],
  "world_seed": 12345,
  "chunk_diffs": {},
  "quests": {},
  "poi_instances": {},
  "equipped": {
    "weapon": "",
    "off_hand": "",
    "head": "",
    "chest": "",
    "hands": "",
    "legs": "",
    "feet": "",
    "amulet": "",
    "ring_1": "",
    "ring_2": ""
  }
}
```

Nie zapisuj kopii całej bazy danych w save.

## Generowanie meshów

Nie twórz MeshInstance3D dla każdego voxela. Minimalna wersja:

1. tablica bloków w chunku;
2. pominięcie ścian z zakrytym sąsiadem;
3. SurfaceTool lub ArrayMesh;
4. jeden materiał/paleta;
5. collider uproszczony lub generowany osobno.

Kolejny etap: greedy meshing, jeśli profilowanie pokaże potrzebę.

## Wątki i asynchroniczność

Noise i przygotowanie tablic można wykonywać poza głównym wątkiem. Operacje na części obiektów Godota i SceneTree muszą wrócić na główny wątek. Implementację zacznij etapowo; nie wprowadzaj złożonego systemu jobów przed pomiarem.

## Materiały

Preferowane:

- paleta kolorów;
- jeden lub kilka materiałów na kategorię;
- brak kosztownych przezroczystości;
- proste oświetlenie;
- nearest filtering dla stylu pixel/voxel tam, gdzie używane są tekstury.

## Profile jakości

Low:

- view distance 3–4;
- niskie cienie lub wyłączone;
- mniej dekoracji;
- 30 FPS jako akceptowalny cel.

Medium:

- view distance 5–6;
- ograniczone cienie;
- standardowa liczba dekoracji.

High nie jest priorytetem przed MVP.
