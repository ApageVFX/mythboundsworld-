# AI Sprint Board — Mythbounds/CubeForge

Ten plik jest wspólną listą pracy dla człowieka, Codexa, Claude Code i Qwena.
Każda sesja AI ma go przeczytać po `AI_COLLABORATION.md`,
`docs/HANDOFF_2026_07_20.md` i `docs/AI_BRIDGE_V2.md`.

Runtime bridge’a (`work-ai-bridge/v2`) służy do wykonywania tasków. Ten plik
jest trwałym planem i powinien być aktualizowany w Git po każdej sesji.

## Zasady aktualizacji

- Każdy agent przed pracą wybiera najwyższy task ze statusem `Ready`.
- Agent zmienia status na `In Progress` tylko dla taska, który faktycznie bierze.
- Po pracy agent ustawia `Done`, `Blocked` albo `Needs Review`.
- Każda zmiana musi dopisać krótki wpis do sekcji `Session log`.
- Jeśli agent wykonał kod, dopisuje testy i wynik.
- Jeśli agent zużył tokeny albo czas, dopisuje gdzie kontynuować.
- Nie dodawaj losowych dużych celów na górę. Najpierw domykamy pionowe ryzyka.

Statusy:

- `Ready` — można brać od razu.
- `In Progress` — ktoś pracuje.
- `Needs Review` — wynik istnieje, Codex/człowiek musi sprawdzić.
- `Blocked` — wymaga decyzji albo środowiska.
- `Done` — zamknięte i zapisane.

Priorytet:

- `P0` — blokuje dalszą pracę.
- `P1` — najbliższy pionowy rozwój.
- `P2` — ważne, ale może poczekać.
- `P3` — polish/komfort.

## Najbliższy kierunek produktu

Cel na kolejne sesje: stabilny pionowy wycinek Mythbounds z czytelniejszym
CubeForge, wspólną kolejką AI, bazowym co-opem 1–8, grywalnym rozwojem postaci
i pierwszą pełniejszą pętlą regionu Verdant Forest.

Nie idziemy jeszcze w „cały świat jak Cube World”. Najpierw:

1. AI workflow i repo bez chaosu.
2. CubeForge jako wygodne centrum tworzenia danych.
3. Stabilny Godot playground i demo.
4. Co-op host-authoritative fundament.
5. Region/quest/loot/profesje jako jedna grywalna pętla.

## Kolejne sesje — rekomendowana kolejność

| ID | Priorytet | Status | Owner | Obszar | Cel | Definition of Done |
|---|---:|---|---|---|---|---|
| S-001 | P0 | Ready | Codex | AI Bridge | Zdjąć `.git/index.lock`, zacommitować i wypchnąć Bridge v1/v2 oraz `.gitignore`. | Repo clean, commit na GitHub, status bridge’a działa. |
| S-002 | P0 | Ready | Codex | AI Bridge | Dodać automatyczne tworzenie tasków runtime z tej tablicy sprintów. | Komenda bridge’a potrafi pokazać board i utworzyć pending task po ID. |
| S-003 | P0 | Ready | Claude/Qwen | CubeForge UI | Design pass lewego panelu, dashboardu i edytora modeli bez ruszania danych gry. | Screenshoty/patch, brak regresji zapisu, wygodniejsza nawigacja. |
| S-004 | P1 | Ready | Codex | CubeForge | Kategorie assetów: postać, broń, pancerz, budynek, drzewo, skała, chmura, ore, prop. | Model można przypisać do kategorii i eksport nadal działa. |
| S-005 | P1 | Ready | Codex | CubeForge | Edytor budynków i propsów jako wariant modelera z większą siatką. | Presety siatki, zapis, podgląd 3D, test UI. |
| S-006 | P1 | Ready | Codex | Godot | Defense skill 1–300 i pas 8 slotów zdolności zgodnie z GDD. | Testy progresji, HUD/pas działa, zapis odtwarza stan. |
| S-007 | P1 | Ready | Codex | Godot co-op | Host-authoritative czas świata, interakcje i podstawowy stan gracza. | 2 klienty w LAN/Hamachi widzą ruch i stabilny czas. |
| S-008 | P1 | Ready | Claude/Qwen | Content | Quest Journal UI dla First Hearth chain. | Czytelny dziennik, statusy questów, zapis, test UI. |
| S-009 | P1 | Ready | Codex | World | Droga wioska ↔ wioska z latarniami i lekką teksturą drogi. | Deterministyczna droga, latarnie świecą nocą, brak dużego FPS dropu. |
| S-010 | P1 | Ready | Codex | Region | Verdant Forest MVP: waystone, camp, miniboss, dungeon marker, regional intro text. | 15–30 minut pętli bez narzędzi dev. |
| S-011 | P2 | Ready | Qwen | Content data | Rozszerzyć listę materiałów/profesji/receptur bez kodowania mechanik. | Dane walidują się, brak duplikatów ID, raport zmian. |
| S-012 | P2 | Ready | Claude | Class design | Dokończyć opisy skilli Hunter/Bard, Mage/Wizard, Ninja/Samurai pod prosty model LMB/RMB/energia. | Zaktualizowany dokument klas, bez implementacji. |
| S-013 | P2 | Ready | Codex | Godot gameplay | Mage/Wizard vertical prototype po Warrior/Shaman/Vulpin. | 4 sloty, LMB resource, RMB spender, test areny. |
| S-014 | P2 | Ready | Codex | Build/QA | Przygotować paczkę exe demo i checklistę wysyłki koledze. | ZIP w `02_Game_Builds/Current`, README testera, smoke test. |
| S-015 | P3 | Ready | Qwen | Assets | Placeholdery VFX/pocisków klas i elementów. | Proste, lekkie, bez ciężkich tekstur, raport gdzie użyć. |
| S-016 | P2 | Needs Review | Codex | AI Bridge | Matrix Dashboard dla statusów, promptów i kolejek AI. | Lokalny HTML działa, taski można dodawać z formularza, dokumentacja opisuje ograniczenia. |

## Co AI ma robić na końcu każdej sesji

1. Zaktualizować status taska w tej tablicy.
2. Dopisać wpis do `Session log`.
3. Jeśli powstały zadania następcze, dopisać je jako nowe ID na dół tabeli.
4. Jeśli praca była przez bridge, zostawić raport w `work-ai-bridge/v2/logs`.
5. Jeśli były zmiany w kodzie/danych, uruchomić adekwatne testy i podać wynik.

## Session log

### 2026-07-28 — Codex

- Dodano Bridge v2: kolejka runtime, context packi, tryb Qwen/Claude, wykrywanie limitów tokenów i sesje czasowe.
- Dodano rekomendowaną kolejność kolejnych sesji S-001…S-015.
- Potwierdzono, że ostatni temat wyglądu to S-003. Materiały dla Claude są w `C:\Users\Lenovo\Desktop\CubeForge\07_Screenshots\design_review_for_claude`, a istniejący pending task/prompt to `20260728_163703_design-pass-cubeforge-ui-na-podstawie-screenshot`.
- Dodano S-016: lokalny Matrix Dashboard dla Bridge v2 z formularzem tasków, statusem Git, boardem, kolejkami i logami.
- Blokada: `.git/index.lock` uniemożliwia commit/push do czasu ręcznego usunięcia.
