# Testowanie, wydajność i wydania

## Poziomy testów

### Dane

- unikalne ID;
- prawidłowe znaki;
- wszystkie referencje istnieją;
- brak niezamierzonych cykli;
- wartości liczbowe w zakresie;
- istniejące ścieżki assetów;
- starter bez błędów.

### Narzędzia

- otwarcie przez file://;
- brak błędów JavaScript;
- autozapis;
- import po eksporcie;
- undo/redo modelera;
- pędzel nie tworzy voxela w pustej komórce;
- eksport usuwa zakryte ściany;
- UI mieści się przy 1366×768.

### Runtime

- unit/smoke test loadera;
- scena komponentu;
- scena integracyjna walki;
- test zapisu/odczytu;
- test długiego spaceru po chunkach;
- test brakujących danych z czytelnym błędem.

Aktualny smoke test:

```powershell
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/smoke_test.gd
```

Sprawdza ładowanie bazy, pięć ras, Warriora, redukcję płyty 4×4 do 36 wierzchołków przez greedy meshing, szczegółowego Purrianina, trzy zdolności, Purriańską Łąkę, voxelowe slime’y, wykonanie ataku, pokonanie trzech przeciwników, loot, XP, ukończenie zadania, nagrodę oraz zapis i odczyt. Wynik końcowy musi brzmieć `CUBEFORGE_SMOKE_OK`.

Dodatkowe testy runtime:

```powershell
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/warrior_abilities_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/shaman_abilities_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/player_class_runtime_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/class_state_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/class_selection_menu_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/class_game_integration_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/biome_quest_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/terrain_streaming_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/profession_system_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/gathering_resource_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/crafting_station_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/crafting_menu_test.gd
Godot_v4.7-stable_win64.exe --path godot/game --script res://tests/crafting_visual_test.gd
Godot_v4.7-stable_win64.exe --path godot/game --script res://tests/shaman_visual_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/gathering_offline_respawn_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/zapomniany_gaj_builder_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/ancient_guardian_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/dungeon_state_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/dungeon_runtime_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/dungeon_exclusion_test.gd
Godot_v4.7-stable_win64.exe --path godot/game --script res://tests/dungeon_visual_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/soak_test.gd
Godot_v4.7-stable_win64.exe --path godot/game --script res://tests/benchmark_test.gd
Godot_v4.7-stable_win64.exe --path godot/game --script res://tests/dungeon_benchmark_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/equipment_runtime_test.gd
Godot_v4.7-stable_win64.exe --path godot/game --script res://tests/equipment_visual_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/equipment_menu_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/equipment_content_test.gd
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/combat_balance_test.gd
Godot_v4.7-stable_win64.exe --path godot/game --script res://tests/equipment_menu_visual_test.gd
Godot_v4.7-stable_win64.exe --path godot/game --script res://tests/equipment_menu_benchmark_test.gd
```

Weryfikacja 0.18:

- 13 zestawów testów Godot — zaliczone;
- test centrum w aplikacji desktopowej — 128/128;
- teren — 33 307 kontroli;
- zasoby — 51 kontroli;
- stanowiska, menu i crafting — 49 kontroli;
- respawn offline — 14 kontroli;
- soak — 369 węzłów przez 450 klatek przy limicie 450;
- panel craftingu — 1080×620 px, mieści się w oknie 1280×720;
- benchmark Intel UHD 620, OpenGL Compatibility — średnio 60,1 FPS, minimum 58,0 FPS, 369 węzłów i 360 klatek pomiarowych.

Test respawnu offline musi obejmować zwykły upływ czasu, limit 30 dni, brak timestampu w starszym zapisie i cofnięcie zegara. Test menu musi sprawdzać filtry stanowiska, profesji, poziomu i składników, zmianę ilości oraz sterowanie myszą i klawiaturą.

Weryfikacja 0.19:

- 20 zestawów runtime/visual — zaliczone; macierz obejmuje 19 automatycznych przebiegów headless oraz audyt wizualny w scenach craftingu i Shamana;
- runtime przełączania Warrior/Shaman — 31 kontroli;
- zdolności Shamana — 49 kontroli;
- modal klasy, pauza, konflikt z craftingiem i szybkie wczytanie — 17 kontroli;
- save v4, migracja starszych zapisów i walidacja par klasy/specjalizacji — zaliczone;
- wizualny panel craftingu oraz Shaman z kosturem i VFX — zaliczone;
- soak — 419 węzłów przy limicie 450;
- benchmark Intel UHD 620, OpenGL Compatibility — średnio 59,5 FPS, minimum 57,0 FPS, 419 węzłów i 360 klatek pomiarowych;
- parser JavaScript centrum desktopowego — zaliczony;
- gotowa aplikacja desktopowa — HTTP 200, 128/128 kontroli na 24 zakładkach, 0 błędów strony, konsoli, żądań i odpowiedzi HTTP.

Test klasy musi sprawdzać atomową walidację klasy i specjalizacji, dokładnie jeden aktywny kontroler, zachowanie proporcji zdrowia i zasobu, przełączenie miecz/kostur, dynamiczny HUD, save v4 oraz odbudowę runtime po F9. Audyt wizualny Shamana powinien pokazywać czytelny kostur i lekkie efekty bez przekroczenia budżetu węzłów.

Weryfikacja 0.20:

- 23 zestawy headless — zaliczone;
- 3 zestawy wizualne — zaliczone;
- Zapomniany Gaj — deterministyczny układ 17 węzłów, 3 grupy MultiMesh i 8 kształtów kolizji;
- Pradawny Strażnik — co najmniej 300 voxeli, 5 grup rysowania, dwie fazy i deterministyczna kolejność zapowiadanych ataków;
- save v5 — migracja starszego stanu, trwała flaga zwycięstwa i brak powielenia `rdzen_straznika`, XP albo złota;
- wykluczenie dungeonu — 5 kontroli: brak dekoracji w regionie, zachowany teren i kolizja oraz płaska arena;
- F9 — świeży boss z pełnym zdrowiem i fazą 1 dla zapisu sprzed zwycięstwa oraz brak bossa dla zapisu po zwycięstwie;
- leash origin — zgodny z globalną pozycją markera spawnu; HUD pojawia się już przy telegraphie;
- dane — 5 ras, 7 klas, 52 zdolności, 13 przedmiotów, 3 stworzenia, 3 tabele łupu i 5 receptur;
- soak — 440 węzłów przy limicie 470;
- benchmark bazowy Intel UHD 620, OpenGL Compatibility — średnio/minimum 60 FPS, 440 węzłów, 360 klatek;
- benchmark z aktywnym bossem — średnio/minimum 60 FPS, 441 węzłów, 360 klatek;
- aplikacja desktopowa 0.20 — HTTP 200, 128/128 kontroli na 24 zakładkach, 0 błędów strony, konsoli, żądań i odpowiedzi HTTP;
- raport desktopowy — `C:\Users\Lenovo\Documents\Codex\2026-07-12\c\work\verification-2026-07-14T07-22-23-624Z\verification-report.json`.

Test dungeonu musi sprawdzać nie tylko śmierć bossa, ale także brak spawnu przed odkryciem, brak duplikatu po ponownym wejściu, HUD uruchamiany telegraphem, poprawny leash marker, atomową nagrodę `rdzen_straznika` + 360 XP + 40 złota oraz pełne odświeżenie żywego bossa po F9. Benchmark bossa musi potwierdzać obecność dokładnie jednej aktywnej instancji.

Weryfikacja 0.21 — wynik końcowy:

- macierz 26 zestawów headless — 26/26 zaliczone;
- 4 zestawy wizualne — zaliczone;
- dane — 14 przedmiotów i 6 receptur;
- czwarty quest Miry — cel bossa, materiały receptury, quest save v2 i migracja starego łańcucha;
- equipment runtime — 23 kontrole obejmujące statystyki, auto-equip, wizual, crafting, save v6, Shamana legacy, retroaktywny quest, atomowy zapis i oba sloty pierścieni;
- benchmark bazowy Intel UHD 620, OpenGL Compatibility — średnio/minimum 60 FPS, 447 węzłów, 360 klatek;
- benchmark z aktywnym bossem — średnio/minimum 60 FPS, 448 węzłów, 360 klatek;
- aplikacja desktopowa 0.21 — HTTP 200, 24/24 zakładki, stabilny modeler, wybór i scrollowanie warstw bez duplikacji, 0 błędów konsoli i poprawne zamknięcie procesu;
- finalny EXE — 1 926 656 bajtów, SHA-256 `5B0EF4C27B8B469CA1FCF27F5FA1EEC0A8FC89E5F4B47B21A28ED921B4A2C567`.

Test wyposażenia musi sprawdzać zgodność wszystkich slotów, brak mnożenia jednego egzemplarza, auto-equip wyłącznie pustego slotu, cykl amuletu, wpływ statystyk obu klas, widoczność voxeli i migrację starego Shamana. Test questa musi potwierdzać, że historyczne zwycięstwo nad bossem kończy aktywny cel dokładnie raz, a zapis po oddaniu zawiera jednocześnie ukończenie zadania oraz nagrodę.

Weryfikacja 0.22 — pełna regresja Godota i desktop zielone:

- `equipment_menu_test.gd` — 23/23: start bez ciężkiego UI, otwarcie i pauza, panel w 1280×720, dziesięć slotów, filtrowanie, porównanie, equip/unequip, autosave/load, dwa pierścienie, widoczny kaptur, stabilne cykle otwarcia oraz obsługa `I`;
- `equipment_content_test.gd` — 17/17 i 1025 losowań: sześć rekordów, typy slotów i pancerza, trzy receptury poziomu 1 przy workbenchu, transakcje craftingu, dwa pierścienie oraz seedowana kontrola 7% wagi pancerza Żuka;
- `equipment_menu_visual_test.gd` — zielony audyt w 1280×720;
- benchmark bazowy — średnio/minimum 60 FPS, 449 węzłów, 360 klatek;
- benchmark z aktywnym bossem — średnio/minimum 60 FPS, 450 węzłów, 360 klatek;
- benchmark otwartego menu — średnio/minimum 60 FPS, 587 węzłów, w tym 78 węzłów podglądu, 360 klatek;
- pełna regresja Godota — 26/26 zestawów headless i 8/8 graficznych/wydajnościowych, zaliczone;
- aplikacja desktopowa 0.22 — HTTP 200, 24/24 zakładki, osobny generator postaci, poprawne wybieranie warstw, scroll wyłącznie po istniejących warstwach i 0 błędów/ostrzeżeń konsoli;
- finalny EXE 0.22 — 1 930 240 bajtów, SHA-256 `5A90A27576EA3F23AE5D9876F848FD0A420EED7277E43EE65C56854204772416`.

Save pozostaje w wersji 6. Test 0.22 ma potwierdzać zgodność istniejącego układu slotów, a nie oczekiwać migracji do nowego numeru.

Weryfikacja 0.23 — wynik końcowy:

- pełna macierz Godota — 27/27 zestawów headless i 8/8 graficznych/wydajnościowych, zaliczone;
- `combat_balance_test.gd` — 18/18: ograniczenie poziomu, wzrost health/damage/XP, trzy okna podstawowego TTK, maksymalna różnica bossowa 30%, definicja okna akcji, mastery 1/100/300 oraz zgodność miecza, kostura, totemu i nogawic;
- `equipment_content_test.gd` — 21/21 i 3025 losowań: siedem elementów rozszerzenia wyposażenia, slot i model nogawic, 7% pancerza Żuka, 5% nogawic slime’a, gwarantowany rdzeń i transakcyjny crafting;
- `equipment_runtime_test.gd` — 32/32: auto-equip nogawic do pustego `legs`, zapis i dokładne odtworzenie po wczytaniu, pomijanie niezgodnej broni przez `equip_first_weapon()` oraz sanitizacja importu bez utraty przedmiotu z inventory;
- `player_class_runtime_test.gd` — 36/36: sanitizacja broni po zmianie klasy, zachowanie jej w inventory i odrzucenie surowego niezgodnego wpisu przez Playera;
- regresja skalowania — F9 odświeża żywych przeciwników dla wczytanego poziomu z zachowaniem procentu HP, a fallback ataków specjalnych nie kumuluje mnożnika przy kolejnych odświeżeniach;
- parytet loaderów — obie kopie `kostka_database.gd` obsługują `allowed_classes` oraz cache wpisów tabel lootu czyszczony przy przebudowie indeksów;
- audyt wizualny — nogawice widoczne na żywym Purrianinie oraz w podglądzie 3D;
- benchmark bazowy Intel UHD 620, OpenGL Compatibility — średnio/minimum 60 FPS, 449 węzłów, 360 klatek;
- benchmark z aktywnym bossem — średnio/minimum 60 FPS, 450 węzłów, 360 klatek;
- benchmark otwartego menu — średnio/minimum 60 FPS, 583 węzły, 360 klatek;
- aplikacja desktopowa — 24/24 zakładki i 0 błędów, ostrzeżeń lub logów;
- finalny EXE 0.23.0 — 1 932 800 bajtów, SHA-256 `A7F07325AF230C4AB24F86E6E2C75C416ED2FF8CC2F782F12C83AD9EE8D9D1A8`.

Test TTK jest kontrolą bazowego tempa, nie symulacją optymalnej rotacji. Używa stałego damage i odstępu ataku dla każdej klasy, nie dolicza zdolności, leczenia, krytyków, ruchu ani czasu dojścia. Zmiana tych założeń wymaga jawnej aktualizacji kontraktu i dokumentu `COMBAT_BALANCE_023.md`.

Weryfikacja 0.24 — wynik końcowy Godota:

- 28/28 zestawów headless;
- 10/10 zestawów graficznych i wydajnościowych;
- Adventure Menu 21/21 i konsystencja sześciu profesji zaliczona;
- parser JavaScript centrum i modelera zaliczony;
- First Aid wybieralne, Secondary, maks. 100; Tailoring nie wraca po migracji;
- Intel UHD 620: baza 60/60 FPS przy 450 węzłach, boss 60/60 przy 451 i menu 60/60 przy 584;
- finalny EXE 0.24.0 ma 1 934 848 bajtów i SHA-256 `CAC69F7D86390575271E3192FCC4C34CADDF6AD3E062E53893A55B0C8EAC0480`;
- ukryty start EXE nie wystawił portu w limicie, dlatego ręczne uruchomienie skrótem pozostaje otwartą bramką desktopową.

Weryfikacja 0.25 — First Hearth:

- pełna macierz Godota — 39/39 zestawów headless;
- grafika i wydajność — 11/11 zestawów;
- First Hearth — stały chunk `(-3, 2)`, deterministyczny seed, 5 MultiMesh, 6 zgrubnych kolizji, 4 mieszkańców i fizyczne kowadło;
- usługi — Trainer, Recipe Merchant, Blacksmith i General Merchant z ponowną walidacją przed transakcją;
- trwałość — save v7 migruje v6 i zachowuje instancje POI; ProfessionSystem save v2 migruje v1 oraz zachowuje `known_recipes`;
- runtime UI — angielskie menu usług, poprawna interakcja `E` i Adventure Menu pod `P`;
- benchmark bazowy Intel UHD 620 — średnio/minimum 60/60 FPS, 452 węzły;
- benchmark z aktywnym dungeonem — 60/60 FPS, 453 węzły;
- benchmark Equipment Menu — 60/60 FPS, 586 węzłów, 76 węzłów podglądu;
- benchmark First Hearth — 60/60 FPS, 501 węzłów i dokładnie 4 mieszkańców.

Testy usług potwierdzają brak częściowej opłaty, duplikacji przedmiotu albo receptury oraz brak zdalnego craftingu u blacksmitha. Test streamingu potwierdza jedną instancję wioski po wielokrotnym wejściu i wyjściu z zasięgu. Finalny EXE 0.25.0 ma 1 952 256 bajtów i SHA-256 `038860540AAD9AE21AA40D066362860AA75E676C8EA0788B95064271FF664744`; port `59321`, centrum danych i modeler przechodzą HTTP 200, a źródłowy JavaScript oraz osadzone pliki JSON przechodzą parser.

### Gameplay

- czas zabicia;
- czytelność ataków;
- możliwość uniknięcia obrażeń;
- ekonomia zasobu;
- tempo XP;
- wartość lootu;
- różnica klas/specjalizacji.

## Macierz sprzętowa

Minimum obowiązkowe:

- Windows 11;
- i5-8365U;
- Intel UHD 620;
- 16 GB RAM;
- 1366×768;
- renderer Compatibility.

Opcjonalne testy porównawcze na mocniejszym PC nie mogą zastąpić testu minimum.

## Sceny benchmarkowe

### Arena

- gracz;
- 1, 10 i 20 slime’ów;
- ataki i dropy;
- pomiar CPU/GPU.

### Chunk stress

- szybki ruch przez świat;
- generowanie i zwalnianie;
- pamięć po 10 minutach;
- frametime spike.

### Model stress

- kilka wariantów postaci;
- materiały i animacje;
- porównanie liczby surface/materialów.

## Budżety

Wartości początkowe:

- FPS: minimum 30, cel 60;
- frametime 60 FPS: 16.7 ms;
- frametime 30 FPS: 33.3 ms;
- aktywne stworzenia: do 20;
- zasięg chunków: 4–6;
- brak pojedynczych blokad >100 ms podczas typowej gry;
- RAM projektu w grze: mierzyć i utrzymywać z dużym zapasem poniżej 16 GB.

## Rejestr regresji

Każdy raport powinien mieć:

- commit;
- scena;
- ustawienia;
- seed;
- FPS średnie/minimalne;
- opis kroku reprodukcji;
- oczekiwane i rzeczywiste zachowanie;
- screenshot lub log, jeśli pomaga.

## Zweryfikowana bramka 0.27

Wspólny runner znajduje się w `scripts/test_game.ps1`, a wygodny wrapper w `scripts/test_game.cmd`:

```powershell
.\scripts\test_game.cmd Quick
.\scripts\test_game.cmd Full
.\scripts\test_game.cmd Visual
.\scripts\test_game.cmd Benchmark
.\scripts\test_game.cmd All
```

Stan wydania 0.27: `Full` 52/52, `Visual` 9/9 i `Benchmark` 5/5, czyli 66 zestawów w trybie `All`. QA desktopu przeszło 28/28 zakładek, wszystkie 24 typy danych i regresję 52 warstw modelera. Kliknięcie warstwy oraz kółko myszy zmieniają aktywną istniejącą warstwę bez tworzenia nowej.

Pełny wynik, pomiary i screenshot znajdują się w [raporcie 0.27](RELEASE_027_REPORT.md).

## Zweryfikowana bramka 0.28

Po dodaniu systemu atmosfery `Full` obejmuje 53 zestawy, `Visual` 9, a `Benchmark` 5 — łącznie 67 w trybie `All`. `atmosphere_system_test.gd` sprawdza proceduralny skybox, budżet radiance 128, aktywną mgłę, różne palety dnia i nocy oraz lokalny profil dungeonu.

Na Intel UHD 620 średnie wyniki to 124,9 FPS dla świata, 124,9 dla aktywnego dungeonu, 126,8 z Equipment Menu oraz 125,4 w First Hearth. Soak kończy się przy 526 węzłach. Pełny opis i screeny znajdują się w [raporcie 0.28](RELEASE_028_REPORT.md).

## Zweryfikowana bramka 0.30

Po dodaniu kompletnej mobilności `Full` obejmuje 55 zestawów, `Visual` 10, a `Benchmark` 5. `player_movement_test.gd` wykonuje 15 kontroli mapowania, sprintu i staminy, skoku oraz lądowania, okna niewrażliwości, fikołka i automatycznego wejścia na stopień 0,5.

Na Intel UHD 620 średnie wyniki to 133,9 FPS dla świata, 131,7 dla aktywnego dungeonu, 134,2 z Equipment Menu oraz 134,6 w First Hearth. Pełny opis znajduje się w [raporcie 0.30](RELEASE_030_REPORT.md).

## Zweryfikowana bramka 0.31

Po dodaniu Horizon Streaming `Full` obejmuje 56 zestawów, `Visual` 11, a `Benchmark` 5. `world_horizon_test.gd` wykonuje 11 kontroli promienia 5, 61 chunków terenu, 13 chunków detalu, horyzontu 80 m, streamingu po ruchu i stałego budżetu luźnych zasobów. Osobny test wizualny zapisuje szeroki kadr horyzontu i mgły.

Na Intel UHD 620 średnie wyniki to 133,8 FPS dla świata przy 873 węzłach, 134,1 dla aktywnego dungeonu przy 876, 128,6 z Equipment Menu przy 815 oraz 134,6 w First Hearth przy 931. Pełny opis znajduje się w [raporcie 0.31](RELEASE_031_REPORT.md).

## Definicja gotowości funkcji

Funkcja jest Gotowa, gdy:

- działa w normalnym przepływie;
- ma obsłużony krytyczny edge case;
- nie dodaje błędów konsoli;
- przeszła test na sprzęcie docelowym, jeśli wpływa na runtime;
- dokumentacja i tracker są aktualne;
- zmiana ma commit.

## Wydania

### dev

Może zawierać niedokończone systemy. Jest do codziennej pracy.

### vertical-slice

Jedna kompletna pętla z areną/biomem, walką, lootem i XP.

### demo

Stabilne 30 minut gry, ustawienia grafiki, zapis i podstawowy onboarding.

## Lista przed buildem

- czysty working tree;
- zaktualizowany changelog;
- brak błędów walidacji danych;
- brak błędów parsera;
- główna scena ustawiona;
- zapis testowany;
- build uruchomiony na docelowym laptopie;
- licencje assetów sprawdzone;
- brak tokenów, kluczy i prywatnych danych w repo.
