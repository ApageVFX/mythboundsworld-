# Handoff dla Claude Code — Mythbounds / CubeForge

Aktualizacja: 16 sierpnia 2026. Ten dokument jest pierwszym źródłem bieżącego
stanu dla kolejnej sesji Claude. Starsze handoffy są kontekstem historycznym i
nie mogą nadpisywać stanu opisanego tutaj.

## 1. Zanim cokolwiek zmienisz

Jedynym źródłem prawdy jest repozytorium:

`C:\Users\Lenovo\Desktop\CubeForge\03_Source_Code\CubeForge`

Wykonaj kolejno:

```powershell
git status --short --branch
git log --oneline --decorate -8
git branch --show-current
```

Przeczytaj w całości `AI_COLLABORATION.md`, `AGENTS.md`, `CLAUDE.md`, ten plik
oraz dokument tematyczny wskazany w `docs/INDEX.md`.

Nie kopiuj całych drzew plików. Nie przywracaj starego monolitycznego `game.gd`.
Jeżeli repo jest brudne, nie nadpisuj zmian: najpierw ustal ich właściciela i
zabezpiecz je małym commitem WIP. Dwie kopie `kostka_database.gd` muszą pozostać
identyczne.

## 2. Stan Git

Aktywna gałąź podczas tego handoffu: `agent/stabilize-rigs-dungeons`.

Ostatnie zamknięte commity:

```text
a47510e Dodaj brakujace identyfikatory zasobow Godota
18e134f Dokoncz runtime proceduralnych lochow
1b6b0c0 Polacz avatary i dopasuj assety ekwipunku
72969d5 Ustabilizuj duza wioske i tutorialowy loch
d761ba8 Dodaj modularne rigi postaci z CubeForge
```

Gałąź była czysta i 24 commity przed `origin/main`. Push nie został wykonany,
ponieważ na komputerze nie ma GitHub CLI `gh`. Nie omijaj tego inną metodą bez
świadomej decyzji właściciela. Właściciel może zainstalować `gh`, wykonać
`gh auth login`, a następnie poprosić o publikację.

## 3. Ostatnia weryfikacja

Pełna macierz gry przeszła: `Mythbounds QA Full: 83/83`.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\test_game.ps1 -Mode Full
```

Dodatkowo:

- `ITEM_GENERATOR_CHECK_OK palettes=9 mapped_colors=4 runtime_parity=ok`;
- kontrola Modelera: 50/50, bez overflow w 1250×720, 1366×768, 1500×860 i 1920×1080;
- pięć kolejnych przebiegów `player_movement_test.gd` przeszło;
- istniejący `camp_object_test.gd` wypisuje przy zamykaniu ostrzeżenie o kilku
  zasobach pozostających w użyciu, ale test i pełna macierz kończą się kodem 0.

## 4. Połączony system postaci — nie rozdzielaj go ponownie

Jedynym runtime'owym punktem tworzenia postaci jest
`godot/game/scripts/avatar/character_avatar_factory.gd`.

Priorytet: kompletny rig CubeForge → proceduralny avatar V3 → stary placeholder
wyłącznie jako awaryjny fallback. Z tej samej fabryki korzystają gracz, proxy
co-op i Purrian scout NPC. Synchronizacja ekwipunku także przechodzi przez nią.

Autorski pancerz z Asset Studio może używać pola `model_slots`, np. `helmet`,
`glove_l, glove_r` albo `boot_l, boot_r`. Gdy pole jest puste, sockety wynikają
ze slotu itemu. Model skaluje się do fit-boxa rasy, prawa część może być odbita,
a `color_map` generatora wariantów pozostaje aktywne. Proceduralny zestaw jest
fallbackiem dla itemów bez `cubeforge://models/...`.

## 5. Proceduralne lochy — kroki 1–6

Zapomniany Gaj pozostaje ręcznym lochem tutorialowym. Jego scalony builder ma
43 węzły w teście.

Nowe lochy regionalne używają:

- `dungeon_rng.gd` — deterministyczny PRNG;
- `dungeon_layout.gd` — graf i twardy limit 28 segmentów;
- `dungeon_cells.gd` — komórki, przejścia i ściany;
- `dungeon_builder.gd` — MultiMesh, scalone kolizje, markery, pochodnie emisyjne
  i stała pula 6–8 świateł;
- `dungeon_run_state.gd` — `layout_seed`, `cleared`, `last_exit_day` i
  `killed_spawns` w `GameState.world_state.dungeon_runs`;
- `dungeon_region_placer.gd` — deterministycznie jeden duży albo dwa mniejsze
  lochy w regionie, z osobnymi seedami i omijaniem zablokowanych obszarów.

Niedokończony loch odnawia przeciwników po przekroczeniu granicy doby;
ukończony pozostaje pusty na stałe. Następny krok to podłączenie deskryptorów
wejść do przyszłego streamingu zamkniętych regionów oraz autorskie landmark rooms.

## 6. Duża wioska i teren

First Hearth jest osadą 112×100, odsuniętą od spawnu na chunk `(-7, 5)`.
Spłaszczanie terenu zachowuje jawny poziom i apron. Blacksmith stoi przy
fizycznym kowadle. Nie przywracaj starej pozycji `(-3, 2)` ani footprintu 48×48.

## 7. Zatwierdzony redesign CubeForge

Właściciel zatwierdził poniższy kierunek. Codex rozpoczyna wdrożenie po commicie
tego handoffu. Jeżeli przejmujesz projekt później, najpierw obejrzyj istniejący
diff i testy; nie zaczynaj konkurencyjnej przebudowy.

- forge black `#07090d`, grafitowe powierzchnie i cienkie separatory;
- turkus `#35e5d3` jako aktywna akcja, bursztyn dla ostrzeżeń;
- delikatnie ścięte/pixelowe narożniki, bez ogromnych współczesnych kart;
- stałe okno robocze bez nieskończonego scrollowania całej strony;
- zwijany panel boczny około 250 px, pogrupowane kategorie i ikony;
- układ lista → szczegóły, a Modeler jako pełny workspace;
- Asset Studio: wyszukiwanie, filtry, karty i stały podgląd 3D;
- Dashboard: status pliku gry, liczniki, ostatnie assety i błędy;
- wspólna powłoka dla assetów, postaci, animacji, itemów, świata i walidacji;
- gęstość `compact` dla 1366×768 oraz `comfortable` dla większych ekranów;
- Chakra Petch / IBM Plex Sans / JetBrains Mono z lokalnymi fallbackami bez CDN;
- działanie przez `file://`, Neutralino/WebView2 i pojedynczy EXE.

Redesign nie może popsuć bezpośredniego zapisu 18 MB JSON do
`godot/game/data/cubeforge_game_data.json`, Modelera, kreatora rasy, generatora
itemów ani Animation Studio.

## 8. Kolejność dalszej pracy

1. Dokończ i zweryfikuj redesign w 1366×768 i 1920×1080.
2. Zachowaj wszystkie funkcje i bezpośredni bridge pliku gry.
3. Sprawdź kliki, overflow, zapis/odczyt i generator itemów.
4. Zrób mały commit wyłącznie dla zamkniętego redesignu.
5. Po decyzji właściciela opublikuj gałąź przez GitHub CLI.
6. Potem podłącz regionalne wejścia lochów do zamkniętych regionów; nie
   przebudowuj równocześnie walki, sieci i generatora świata.

## 9. Raport wymagany od kolejnej sesji

Podaj zmienione pliki i commit, testy, rzeczy nieweryfikowane wizualnie, znane
ograniczenia, najbezpieczniejszy kolejny krok oraz stan pushu i czystości gałęzi.
