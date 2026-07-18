# Zasady współpracy AI nad Mythbounds — OBOWIĄZKOWE

Ten dokument czytają WSZYSTKIE sesje AI (Codex, Claude i inne) przed
jakąkolwiek zmianą. Powstał po incydencie, w którym jednostronna
synchronizacja nadpisała cudzy ukończony refaktor.

## Jedno źródło prawdy

1. **Źródłem prawdy jest repozytorium Git w `03_Source_Code\CubeForge`**
   na Pulpicie. Nie katalogi robocze w `Documents`, nie kopie, nie syncki.
2. Przed rozpoczęciem pracy: `git log --oneline -5` i `git status`.
   Jeśli są niezacommitowane cudze zmiany — najpierw je zacommituj
   z opisem `WIP innej sesji`, nigdy nie nadpisuj.
3. Po każdej zamkniętej zmianie: commit. Małe commity, opis po polsku,
   co i dlaczego. Bez commita praca nie istnieje.
4. **Zakaz kopiowania całych drzew plików na to repo** (rsync/xcopy
   z innego katalogu). Tak właśnie zginął refaktor. Zmiany wprowadzamy
   plik po pliku, na bieżącym stanie repo.

## Pliki krytyczne — zmieniaj tylko świadomie

- `godot/game/scripts/game.gd` — fasada. Ma delegaty wymagane przez testy
  (`_resting`, `_spawn_rest_encounter`, `_open_*_menu`...). Logika żyje w
  modułach: `debug/playground_actions.gd`, `camping/rest_controller.gd`,
  `ui/menu_manager.gd`, `npcs/service_contract_builder.gd`,
  `combat/pressure_combo.gd`, `combat/threat_marker.gd`. NIE wolno wklejać
  starszej, monolitycznej wersji game.gd.
- `addons/kostka_forge/kostka_database.gd` istnieje w DWÓCH kopiach
  (`godot/addons/...` i `godot/game/addons/...`) — po każdej zmianie
  skopiuj nowszą na drugą; parytet jest kontraktem.
- `const GAME_VERSION` w game.gd — jedyne miejsce numeru wersji.
  Podbija je wyłącznie `scripts/release_package.ps1` albo świadoma decyzja.
- Launchery `.cmd`: `%~dp0` kończy się backslashem — NIGDY
  `--path "%ROOT%"`, zawsze `--path "%ROOT%."`.
- Kontrakty testów (liczby chunków, budżety węzłów, TTK) zmieniamy razem
  z kodem i wpisem w CHANGELOG — nigdy "poprawiając test, żeby przeszedł"
  bez zrozumienia.

## Struktura folderów Pulpitu (nie zmieniać nazw)

```
00_Getting_Started  launchery i instrukcje
01_Tools            CubeForge.exe, przenośny Godot
02_Game_Builds      paczki testowe (Current = najnowsze) + ZIP-y
03_Source_Code      REPOZYTORIUM GIT (jedyne źródło prawdy)
04_Assets           modele użytkownika (.cubeforge-model.json)
05_Documentation    kopia doc-ów do czytania (generowana z 03)
06_Tracker          Excel produkcyjny
07_Screenshots      zrzuty wydań
90_Archive          stare wydania; NIE ruszać, NIE przywracać z niego kodu
```

## Testy i wydania

- Po każdej zmianie kodu gry: minimum `smoke_test` + zestawy obszaru,
  przed commitem wydania pełna macierz Full (`test_game.ps1 -Mode All`).
- Paczki testowe buduje wyłącznie `ZBUDUJ_PACZKE_TESTOWA.cmd`
  (`scripts/release_package.ps1`): sam podbija wersję, robi smoke test
  paczki i ZIP w `02_Game_Builds\Current`. Nie buduj paczek ręcznie.
- Dokument kierunku produktu to `docs/MYTHBOUNDS_VISION.md` + `docs/DECISIONS.md`.
  Nowe pomysły właściciela trafiają tam jako decyzje D-xxx, nie do losowych plików.

## Gdy dwie sesje pracują równolegle

Nie pracujemy równolegle na tych samych plikach. Jeśli musisz coś oddać,
a repo jest w trakcie cudzej pracy: zapisz zmiany jako patch
(`git diff > moja_zmiana.patch`) do `00_Getting_Started/inbox/` i opisz
w commit message, zamiast wypychać własną kopię plików.
