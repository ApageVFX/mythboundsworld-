# Jak testować Mythbounds 0.35

## Najprostszy test gry

1. Uruchom `Uruchom Mythbounds PLAYGROUND.cmd` z paczki `Mythbounds_Testing_0.35`.
2. Jeśli chcesz czysty przebieg, usuń tylko testowy save Playgroundu albo użyj nowego profilu testowego; zwykły zapis gry jest oddzielony.
3. Podejdź do **Mira the Scout** przy początku szlaku i naciśnij `E`.
4. Idź do First Hearth. U **Sela Reedbasket** kup **Empty Flask** za 1 gold, zamknij sklep i porozmawiaj z nią ponownie.
5. Przyjmij zadanie wody, napełnij fiolkę w studni i oddaj ją **Nim of the Amber Vials**.
6. Zbierz **Meadow Silverleaf**, wróć do Nima i przyjmij zadanie obozowe.
7. Kup u Seli **Travel Bedroll** za 18 gold. Otwórz Camp Menu klawiszem `B`, wybierz bedroll i ustaw go na płaskim gruncie.
8. Wróć do Miry, przyjmij **Hold the Night**, odpocznij przy bedrollu i odeprzyj patrol Warrior/Hunter/Mage.
9. Oddaj zadanie Mirze. HUD powinien następnie wskazać **Green Menace**, pierwszy quest Scout’s Trail.

## Test kliknięcia kolorem w 3D

1. Uruchom `CubeForge_0.29.0.exe` i otwórz **Edytor modeli**.
2. Wczytaj preset, np. **Skała**, i wybierz kolor z palety.
3. Włącz **🎨 Zastąp w 3D**.
4. Zostaw zakres **Jedna kostka (box)**, najedź na voxel i kliknij LPM.
5. Zmieniona kostka ma być widoczna w 3D i na aktywnej warstwie 2D; `Ctrl+Z` ma cofnąć jedną operację.
6. Przeciągnięcie LPM ma obracać kamerę bez przypadkowej zmiany koloru.

![Zastępowanie pojedynczego voxela](screenshots/0.35/cubeforge_3d_voxel_replace_035.png)

## Automatyczne testy

```powershell
powershell -ExecutionPolicy Bypass -File ./scripts/test_game.ps1 -Mode Full
powershell -ExecutionPolicy Bypass -File ./scripts/test_game.ps1 -Mode Visual
powershell -ExecutionPolicy Bypass -File ./scripts/test_game.ps1 -Mode Benchmark
```

Najważniejsze pliki:

- `quest_journal_test.gd` — stany, wiele NPC, save/load, kolejność i jednorazowe nagrody;
- `first_hearth_quest_integration_test.gd` — 32 kontrole pełnej pętli gry;
- `first_hearth_quest_visual_test.gd` — marker oddania, HUD i screenshot 1280×720;
- `smoke_test.gd` — regresja późniejszego Scout’s Trail;
- `village_game_integration_test.gd` — usługi First Hearth po dodaniu questów.

Wynik wydania: **64/64 Full, 14/14 Visual i 7/7 Benchmark/Soak**.

