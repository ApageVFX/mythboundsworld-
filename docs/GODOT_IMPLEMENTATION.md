# Implementacja w Godot — instrukcja etapowa

## Aktualny stan

Godot 4.7 standard jest rozpakowany przenośnie do `C:\Users\Lenovo\Desktop\CubeForge\01_NARZEDZIA\Godot`. Gotowy projekt znajduje się w `godot/game`, używa renderera Compatibility, rozdzielczości 1280×720 i ignoruje katalog `.godot/`.

Gotowe są: Purriańska Łąka, kontroler TPP, kamera, szczegółowy proceduralny model Purrianina, automatyczne użycie opublikowanego pełnego modelu, trzy przyjazne voxelowe slime'y, grywalni Warrior i Shaman, cztery specjalizacje testowe, animacje proceduralne, quest, łup, XP, rozwój biegłości miecza i kostura, plecak, Zapomniany Gaj, Pradawny Strażnik, HUD z panelem bossa oraz zapis ręczny i automatyczny. Sekcje poniżej opisują architekturę dalszego rozwijania tego działającego prototypu.

Wersja 0.16 dodaje działający `CubeForgeChunkWorld` z pięcioma aktywnymi chunkami, Zwiadowczynię Mirę, trzy zadania do przyjęcia i oddania, Kamiennego Żuka oraz zapis odkrytych lokacji. Szczegóły i budżety: `OPEN_WORLD_SLICE_016.md`.

Wersja 0.17 dodaje schodkowy teren FastNoiseLite, sześć profesji, cztery zasoby zbierackie i save v3. Szczegóły: `WORLD_PROFESSIONS_017.md`.

Wersja 0.18 dodaje cztery stanowiska rzemieślnicze, jedno menu receptur, trzy kompletne pętle wytwarzania i bezpieczny respawn offline. Szczegóły: `CRAFTING_LOOP_018.md`.

Wersja 0.19 dodaje grywalnego Shamana, oddzielny Spirit, dynamiczny trzeci slot specjalizacji, kostur i jego biegłość, modalne menu klasy pod `C` oraz lekkie VFX. Szczegóły: `SHAMAN_PATH_019.md`.

Wersja 0.20 dodaje pierwszy dungeon `zapomniany_gaj`, leniwie tworzony pojedynek z `pradawny_straznik`, save v5 i jednorazową transakcję nagrody. Szczegóły: `DUNGEON_LOOP_020.md`.

Wersja 0.21 dodaje czwarte zadanie Miry, recepturę Amuletu Strażnika Gaju, slotowe wyposażenie, statystyki runtime i save v6. Szczegóły: `EQUIPMENT_LOOP_021.md`.

Wersja 0.22.0 dodaje pełny, leniwie budowany ekran dziesięciu slotów, equip/unequip z autosave, porównanie, podgląd 3D oraz sześć nowych przedmiotów. Szczegóły: `EQUIPMENT_SCREEN_022.md`.

Wersja 0.23.0 dodaje wspólne ograniczone skalowanie przeciwników, kontrakt TTK obu klas, runtime mastery, klasowe reguły broni i nogawice w slocie `legs`. Szczegóły: `COMBAT_BALANCE_023.md`.

Uruchomienie gry:

```powershell
Godot_v4.7-stable_win64.exe --path godot/game
```

Test runtime:

```powershell
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/smoke_test.gd
```

Wymagany wynik: `CUBEFORGE_SMOKE_OK`.

Test dłuższego działania:

```powershell
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/soak_test.gd
```

Wymagany wynik: `CUBEFORGE_SOAK_OK`.

Benchmark okienkowy na rzeczywistym GPU:

```powershell
Godot_v4.7-stable_win64.exe --path godot/game --script res://tests/benchmark_test.gd
```

Na Intel UHD 620 wersja 0.20 uzyskała średnio/minimum 60 FPS przy 440 węzłach sceny bazowej oraz średnio/minimum 60 FPS przy 441 węzłach z aktywnym bossem; oba przebiegi objęły 360 klatek. Soak zakończył się przy 440 węzłach wobec limitu 470. Macierz obejmuje 23 zaliczone zestawy headless i 3 zaliczone zestawy wizualne. Aplikacja desktopowa przeszła 128/128 kontroli na 24 zakładkach przy HTTP 200 i bez błędów strony, konsoli, żądań lub odpowiedzi HTTP.

Benchmarki 0.21 osiągają średnio/minimum 60 FPS przez 360 klatek przy 447 węzłach sceny bazowej i 448 węzłach z aktywnym bossem. Pełny przebieg 26 testów headless i 4 testów wizualnych jest zielony. Desktop 0.21 przeszedł HTTP 200, 24/24 zakładki oraz 0 błędów konsoli.

Pełna macierz QA 0.22 jest zielona: 26/26 headless i 8/8 graficznych/wydajnościowych. Menu ma 23/23, zawartość 17/17 przy 1025 losowaniach, a audyt wizualny działa w 1280×720. Benchmarki przez 360 klatek osiągają średnio/minimum 60 FPS: baza przy 449 węzłach, aktywny boss przy 450 oraz otwarty ekran przy 587, w tym 78 węzłach podglądu. Desktop 0.22 przeszedł HTTP 200, 24/24 zakładki, regresję modelera i 0 błędów/ostrzeżeń konsoli.

QA 0.23: 27/27 headless i 8/8 graficznych/wydajnościowych; runtime wyposażenia 32/32 i klasy gracza 36/36. Intel UHD 620 utrzymuje średnio/minimum 60 FPS przez 360 klatek przy 449 węzłach bazowo, 450 z aktywnym bossem i 583 z otwartym wyposażeniem. Desktop przechodzi 24/24 zakładki przy 0 błędów, ostrzeżeń i logów. Finalny EXE 0.23.0 ma 1 932 800 bajtów i SHA-256 `A7F07325AF230C4AB24F86E6E2C75C416ED2FF8CC2F782F12C83AD9EE8D9D1A8`.

## Balans walki 0.23

`MythboundsCombatBalance.resolve_enemy_stats()` otrzymuje rekord `creatures` i poziom gracza. Ustala `enemy_level = clamp(player_level, level_min, level_max)`, liczy kroki od minimum i stosuje potęgowo trzy niezależne współczynniki wzrostu. Wynik zawiera stabilnie zaokrąglone health/damage, całkowite XP i mnożniki używane także przez ataki specjalne Żuka oraz Strażnika.

`slime.gd`, `stone_beetle.gd` i `ancient_guardian.gd` rozwiązują statystyki przy tworzeniu instancji. Poziom nie zmienia się automatycznie w środku spotkania, lecz F9 po wczytaniu wywołuje `refresh_scaled_stats(GameState.level)` na aktywnych wrogach i zachowuje ich procent HP. Fallback specjalnego damage powstaje z bazowego rekordu przed mnożeniem, więc powtórne odświeżenie nie skaluje go podwójnie. XP nie jest już wyłącznie stałą śmierci w skrypcie; pochodzi z przeskalowanego rekordu. Maksymalne poziomy 3, 4 i 8 zapobiegają nieskończonemu dopasowaniu startera do postaci.

`estimate_basic_attack_ttk()` zwraca liczbę trafień, czas od pierwszego trafienia, pełne okno akcji i DPS. Test regresyjny używa pełnego okna. Dla podstawowych ataków oba buildy muszą trafić w 3–4,5 s dla slime’a, 6–10 s dla Żuka i 40–60 s dla Strażnika poziomu 5.

`Player.get_weapon_skill_combat_snapshot()` pobiera punkty zapisanej biegłości i zwraca procent obrażeń oraz mnożnik. Ten sam mnożnik trafia do ataku podstawowego i kontekstu zdolności. HUD oraz `EquipmentMenu` pokazują `effective_damage`, punkty i procent. Pole accuracy pozostaje metadanym biegłości; obecny milestone nie dodaje losowego pudła.

`KostkaDB.can_equip_item()` najpierw sprawdza opcjonalne `allowed_classes`, a potem typ pancerza. Drewniany miecz jest przeznaczony dla Warriora, Berserkera, Ninja i Huntera; kostur dla Shamana, Priesta i Mage’a; totem wyłącznie dla Shamana. Wspólne skórzane nogawice pozostają dostępne dla Warriora i Shamana. Zmiana klasy i import save sanitizują niezgodne aktywne sloty, pozostawiając przedmiot w inventory. `equip_first_weapon()` wybiera wyłącznie zgodnego kandydata, a Player ponownie waliduje surowy wpis przed nadaniem biegłości i obrażeń.

Loader istnieje w dwóch lokalizacjach dla pipeline narzędziowego i gry. Obie kopie `kostka_database.gd` obsługują `allowed_classes` oraz `_loot_entries_cache`; cache jest czyszczony w `_build_indexes()`, dzięki czemu przeładowanie danych nie używa starych wpisów tabel.

Nogawice mają proceduralny model, nakładkę w `EquipmentWearables`, statystyki w wspólnym kalkulatorze i wagę 5 w tabeli slime’a. Slot `legs` istniał już w save v6, dlatego nie podniesiono numeru formatu.

## Pełny ekran wyposażenia 0.22

`EquipmentMenu` jest lekkim kontrolerem `CanvasLayer`, który zamknięty nie utrzymuje ciężkich dzieci. Po `I` buduje panel 1200×670, pauzuje świat i zwalnia kursor. `Tab` porusza fokus po kontrolkach. `Esc`, ponowne `I` albo jawne zamknięcie usuwa całe drzewo ekranu i przywraca grę. Menu klasy, craftingu i wyposażenia są wzajemnie wykluczające się.

Lewa kolumna prezentuje dziesięć kanonicznych slotów. Lista pokazuje wyłącznie posiadane rekordy zgodne ze slotem i regułami klasy. Enter wysyła `equip_requested`, Delete/Backspace wysyła `unequip_requested`; `game.gd` przekazuje oba żądania do `GameState`, który waliduje liczbę egzemplarzy, zmienia slot i wykonuje autosave. UI nie jest źródłem prawdy.

Środek używa `SubViewport` do podglądu Purrianina wraz z aktywną bronią, amuletem i proceduralnymi nakładkami. Przyciski obrotu zmieniają kąt kopii wizualnej bez wpływu na żywego gracza. Prawa kolumna pokazuje bezpośrednie różnice pól przedmiotu oraz aktywne zdrowie, obrażenia, pancerz, ruch i moc klasy. Różnice nie są pełną symulacją pochodnych statystyk kandydata.

Nowe modele proceduralne obsługują kaptur, tors Kamiennego Żuka, karwasze, buty, totem i pierścień. Ta sama funkcja `_update_equipment_visual()` przebudowuje nakładki żywego gracza i jest odtwarzana w podglądzie.

## Pętla wyposażenia Strażnika

Czwarty quest Miry `mira_straznik_gaju` jest celem typu `kill` dla `pradawny_straznik`. Pokonanie bossa dostarcza `rdzen_straznika`. Oddanie questa daje 220 XP, 55 monet, 2 `ruda_zlota` i 4 `material_lniany`; z wcześniejszymi nagrodami łańcucha daje to dokładnie 3 rudy i 6 lnu wymagane przez recepturę.

Receptura `amulet_straznika_gaju_kowalstwo` wymaga Kowalstwa 1 i stanowiska `anvil`. `ProfessionSystem` atomowo zużywa jeden rdzeń, 3 rudy złota oraz 6 materiałów lnianych, po czym tworzy jeden `amulet_straznika_gaju`. UI stanowiska nie powinno ręcznie odejmować składników.

Quest save v2 rozróżnia ukończony historyczny łańcuch trzech zadań od ukończenia całego aktualnego łańcucha. Migracja ustawia czwarte zadanie jako dostępne. `_reconcile_current_quest_from_state()` sprawdza historię `defeated_bosses`; jeśli aktywny cel bossa został wcześniej wykonany, ustawia quest jako gotowy dokładnie raz. Oddanie najpierw stosuje nagrodę przez `GameState.apply_quest_reward()`, potem emituje spójny stan questa, a integracja zapisuje oba elementy w jednym autosave.

## Sloty i migracja save v6

Autorytatywne sloty to:

- `weapon` i `off_hand`;
- `head`, `chest`, `hands`, `legs`, `feet`;
- `amulet`, `ring_1`, `ring_2`.

`get_equipped_items()` filtruje rekordy według posiadanej liczby, zgodności slotu i reguł klasy. Dzięki licznikowi użytych egzemplarzy błędna referencja jednego amuletu w dwóch slotach nie podwaja bonusu.

`equip_if_slot_empty()` automatycznie zakłada pierwszy zgodny przedmiot tylko wtedy, gdy slot jest pusty. `cycle_equipment_slot("amulet")`, wywoływane przez `V`, pozostaje szybkim skrótem, natomiast pełny wybór wszystkich slotów obsługuje ekran 0.22.

Migracja z wersji starszej niż 6 mapuje historyczne `armor` na `chest`, normalizuje wszystkie sloty i dobiera broń do zapisanej klasy. Jeśli starszy Shaman posiada `kostur_poczatkujacego`, kostur staje się aktywną bronią zamiast odziedziczonego miecza.

## Statystyki wyposażenia

`KostkaDB.calculate_class_stats()` jest jedynym kalkulatorem wyposażenia. Player pobiera aktywne rekordy i aktualizuje:

- Staminę — zdrowie, domyślnie 5 HP za punkt;
- Agility — prędkość ruchu i część mocy zależną od wagi klasy;
- Strength/Intellect/Agility — `class_power` według profilu klasy;
- pancerz — redukcję obrażeń przez `100 / (100 + armor)`;
- Versatility — obrażenia wychodzące i połowę wartości jako dodatkową redukcję obrażeń przychodzących;
- Spirit — regenerację zasobu klasy oraz lekką regenerację zdrowia w obecnym prototypie.

Amulet Strażnika daje 2 Strength, 2 Agility, 2 Intellect, 6 Stamina, 5 Spirit, 12 Versatility rating i 2 pancerza. Proceduralny `GuardianAmulet` jest widoczny wyłącznie wtedy, gdy ten przedmiot znajduje się w slocie `amulet`. HUD plecaka prezentuje aktywną broń, amulet oraz runtime obrażeń, pancerza, ruchu i mocy klasy.

## Zapomniany Gaj i Pradawny Strażnik

`ZapomnianyGajBuilder` tworzy deterministyczny układ zależny od seedu świata. Posadzka, kamienie ruin i mech używają trzech `MultiMeshInstance3D`; przejście i arena mają osiem zgrubnych kształtów kolizji. Pusty dungeon ma 17 węzłów. Region przekazany do `decoration_exclusions` usuwa dekoracje chunków z wnętrza lokacji, a `terrain_flatten_regions` ustawia równą arenę, zachowując mesh i kolizję terenu. Nie zamieniaj dekoracyjnych voxeli na osobne `MeshInstance3D`, bo naruszy to budżet laptopa docelowego.

Boss jest tworzony dopiero po sygnale wejścia gracza w `DiscoveryArea`. `_spawn_dungeon_boss_if_needed()` musi zachować trzy warunki: lokacja istnieje, boss nie został pokonany i nie ma już aktywnej instancji. Ponowne wejście nie może tworzyć duplikatu.

`AncientGuardian` jest osobnym kontrolerem walki z deterministyczną maszyną stanów. Jego `spawn_position`, używane jako leash origin, musi dokładnie odpowiadać globalnej pozycji `BossSpawn`. Faza pierwsza zapowiada `runiczne_uderzenie` okręgiem o promieniu obrażeń. Po zejściu do drugiej fazy boss otrzymuje wyraźną aurę i dodaje `promien_straznika`, czyli prostokątny pas kierunkowy. Telegraph znika przed rozstrzygnięciem obrażeń; testy headless sterują tą samą maszyną przez `advance_combat_for_test()`.

Wizual bossa ma co najmniej 300 voxeli, ale najwyżej pięć grup rysowania. HUD wiąże się z sygnałami telegraphu, zdrowia, fazy i pokonania; panel pokazuje się przy pierwszym zapowiadanym ataku, pozostaje ukryty poza walką i znika po zwycięstwie.

`GameState.complete_unique_encounter()` jest jedyną dozwoloną ścieżką ukończenia unikalnego bossa. Dla `pradawny_straznik` atomowo zapisuje flagę zwycięstwa i przyznaje `rdzen_straznika`, 360 XP oraz 40 złota, po czym wykonuje autosave. Save v5 przechowuje `defeated_bosses`; migracja starszego zapisu dodaje pusty zbiór. F9 zawsze wywołuje `_reconcile_dungeon_from_state(true)`, aby zastąpić żywego bossa świeżą instancją z pełnym zdrowiem i fazą 1 albo usunąć go po zwycięstwie.

## Grywalny Shaman

Od 0.25 normalna pętla gry nie otwiera menu klasy klawiszem `C`. Specjalizację zmienia trainer w First Hearth przez usługę `E`, po czym `GameState` rekonfiguruje działającego `Player`: statystyki, kontroler zdolności, HUD i widoczna broń zmieniają się bez przeładowania sceny. Stare API modala pozostaje tylko dla testów i narzędzi deweloperskich.

Shaman zachowuje fizyczną staminę gracza dla uniku, ale zaklęcia opłaca z oddzielnego Spirit przechowywanego w `ShamanAbilities`. HUD musi czytać pola `resource_name`, `resource_current` i `resource_max` ze snapshotu kontrolera; nie powinien zakładać, że każdy zasób klasowy jest staminą.

Aktywny pasek ma zawsze trzy sloty:

1. Pocisk ducha;
2. Totem odnowy;
3. Echo przodków dla `shaman_spirit_caller` albo Łańcuch błyskawic dla `shaman_storm_weaver`.

`get_ability_order()` oraz `get_ability_for_slot(1..3)` są autorytatywną mapą paska. Snapshot zawiera wyłącznie trzy aktywne zdolności; nie należy budować UI bezpośrednio z pełnego słownika definicji. Specjalizacje są obecnie dostępne od razu w celu testowania, choć dane projektowe zakładają docelowe odblokowanie na poziomie 10.

Wynik zdolności zwraca uporządkowane `target_positions`. `Player` używa ich do lekkich efektów Pocisku, Echa i Łańcucha, a Totem tworzy lokalny impuls. Logika walki pozostaje w kontrolerze; VFX są krótkotrwałymi meshami Compatibility i nie wykonują ponownego rozstrzygania celów.

Kostur proceduralny jest widoczny tylko dla Shamana. Udany podstawowy atak i ofensywne zaklęcia zwiększają `kostury`; leczenie nie rozwija biegłości broni. Postęp mieczy i kosturów jest przechowywany równolegle, więc zmiana klasy niczego nie zeruje.

Test kontrolera:

```powershell
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/shaman_abilities_test.gd
```

Wymagany wynik: `CUBEFORGE_SHAMAN_ABILITIES_OK checks=49`. Pełna ścieżka jest dodatkowo chroniona przez testy stanu klasy, menu, integracji gry, runtime gracza, smoke, visual, soak i benchmark.

## Crafting w świecie

Scena tworzy cztery lekkie stanowiska 3D:

- `alchemy_table` — mikstury;
- `anvil_forge` — kowalstwo;
- `first_aid_kit` — bandaże;
- `campfire_workbench` — proste receptury polowe.

Interakcja `E` otwiera wspólne menu z danymi najbliższego stanowiska. Stanowisko filtruje profesje i receptury, menu prezentuje dostępność dla bieżącego poziomu, składników i ilości, a `ProfessionSystem` wykonuje transakcję. Nie odejmuj składników bezpośrednio w UI ani w skrypcie wizualnym stanowiska.

Menu musi działać myszą i klawiaturą. W bazowym oknie 1280×720 panel ma 1080×620 px, więc nie może być rozszerzany pionowo bez ponownego testu na ekranie docelowym.

## Respawn offline

Stan zasobów v2 zapisuje timestamp. Import oblicza dodatnią różnicę czasu i skraca pozostały respawn, przy czym:

- maksymalny zaliczony czas offline to 30 dni;
- cofnięcie zegara daje 0 sekund postępu;
- stare dane bez timestampu zachowują zgodne zachowanie bez sztucznego postępu;
- stan po migracji nadal przechodzi przez sanitizację ID i czasu.

## Bootstrap projektu

Aktualny `project.godot` ma:

- rozdzielczość bazową pasującą do 1366×768;
- stretch mode odpowiedni dla UI;
- input actions: move_left/right/forward/back, dodge, attack, interact, inventory (`I`/`Tab`), `equip_accessory` (`V`), quick_save i quick_load; historyczne `class_menu` (`C`) nie jest obsługiwane przez normalną pętlę 0.25;
- główną scenę bootstrap;
- autoload KostkaDB po aktywacji pluginu.

## Instalacja bridge

Bridge jest już skopiowany i aktywny. Nowy eksport centrum skopiuj do `godot/game/data/cubeforge_game_data.json` albo uruchom skrót `Wczytaj dane do gry CubeForge.cmd`.

Scena testowa powinna wypisać:

```gdscript
extends Node

func _ready() -> void:
    assert(KostkaDB.has_entry("races", "purrianie"))
    assert(KostkaDB.has_entry("classes", "warrior"))
    var character := KostkaDB.build_character(
        "purrianie", "male", "warrior", "", 1
    )
    assert(not character.is_empty())
    print(character)
```

## Kolejność scen

### 1. Testowa arena

- StaticBody3D podłoża;
- DirectionalLight3D;
- WorldEnvironment z bardzo prostymi ustawieniami;
- gracz placeholder;
- cel treningowy.

### 2. Gracz

- CharacterBody3D;
- grawitacja;
- ruch względem kamery;
- obrót sylwetki;
- kamera ze SpringArm3D;
- kapsuła kolizji.

### 3. Statystyki

StatsComponent otrzymuje wynik `build_character()`. Nie powinien sam czytać wszystkich tabel.

### 4. Walka

- AbilityController wywołuje atak;
- animacja lub timer aktywacji;
- hitbox;
- DamageResolver;
- HealthComponent celu;
- sygnał śmierci.

### 5. Slime

- stan idle;
- wykrycie gracza;
- chase;
- atak z cooldownem;
- hurt/death;
- spawn lootu przez KostkaDB.

### 6. XP

- ExperienceComponent;
- XP za śmierć slime’a;
- porównanie z `xp_to_level()`;
- level_up;
- odświeżenie statystyk.

### 7. Chunk

Dopiero po sprawnej walce. Zacznij od tablicy bloków i jednego wygenerowanego mesha.

## Import OBJ

- Zachowaj OBJ i MTL razem.
- Sprawdź skalę.
- Sprawdź materiały po imporcie.
- Ustal pivot przy stopach postaci.
- Nie stosuj kolizji generowanej z pełnego modelu postaci.
- Dla animacji rozważ osobne części: head, torso, left/right arm, left/right leg, weapon socket.

## Animacja

Pierwszy zestaw:

- idle;
- walk;
- run;
- attack;
- hurt;
- death.

Kieruj przejściami przez AnimationTree dopiero gdy klipy działają osobno. W pierwszym prototypie można użyć AnimationPlayer.

## UI

HUD nie powinien czytać danych co klatkę. Subskrybuje sygnały komponentów. Użyj Control z kotwicami, testuj przy 1366×768 i innych proporcjach.

## Debug

Dodaj overlay deweloperski:

- FPS;
- liczba aktywnych chunków;
- liczba stworzeń;
- seed;
- pozycja gracza;
- czas generowania ostatniego chunka;
- draw calls/triangles dostępne z monitora wydajności.

## Kryterium zakończenia bootstrapu

- brak błędów w konsoli;
- dane wczytują się;
- scena startuje w Compatibility;
- postać się porusza;
- zamknięcie i ponowne uruchomienie nie wymaga ręcznej naprawy importów.
