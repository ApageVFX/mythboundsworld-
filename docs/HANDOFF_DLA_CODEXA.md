# Handoff dla Codexa — sesja Claude, 5–10 sierpnia 2026

Stan na HEAD `d0f574c`. **Nic z poniższego nie jest zacommitowane**, bo
`.git/index.lock` blokuje repo (patrz sekcja 6).

---

## 1. Blokada, którą trzeba usunąć jako pierwszą

W `.git/` leży `index.lock`. Żadne `git add` ani `git commit` nie przejdzie —
ani moje, ani twoje. Usuń ręcznie:

```
del "C:\Users\Lenovo\Desktop\CubeForge\03_Source_Code\CubeForge\.git\index.lock"
```

Poniższe pliki wiszą poza historią i przy nieostrożnym `git checkout` przepadną.

**Nowe:**

```
docs/DUNGEON_GENERATOR_041.md
godot/game/scripts/world/dungeon_layout.gd
godot/game/scripts/world/dungeon_rng.gd
godot/game/scripts/world/dungeon_cells.gd
godot/game/scripts/ui/menu_sky.gd
godot/game/tests/dungeon_layout_test.gd
godot/game/tests/dungeon_cells_test.gd
godot/game/tests/menu_sky_test.gd
tools/model-editor/rig-assembler.js
```

**Zmienione:**

```
godot/game/scripts/main_menu.gd            (diorama 3D wymieniona na tło 2D)
godot/game/scripts/world/zapomniany_gaj_builder.gd   (naprawa parse errora)
tools/model-editor/index.html              (UX + wpięcie kreatora rasy)
```

---

## 2. Naprawiony błąd, który wywalał budowę paczki

`zapomniany_gaj_builder.gd` miał w `_wall_transforms()`:

```gdscript
for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
    var neighbour := cell + dir
```

Literał tablicy jest nietypowany → `dir` to Variant → `cell + dir` nie ma typu,
którego `:=` mogłoby się domyślić. Parser przerywał, przez co smoke test paczki
0.41 padał **po** poprawnym spakowaniu ZIP-a.

Zamienione na typowaną stałą `SIDE_DIRS: Array[Vector2i]`. Przy okazji tablica
nie alokuje się dla każdej komórki podłogi (ponad tysiąc razy na budowę lochu).

**To jest wzorzec do wyłapania w całym repo.** Sprawdziłem `stepped_terrain.gd`
i `purrian_village_builder.gd` — mają podobne pętle, ale używają zmiennej wprost,
bez `:=`, więc przechodzą.

---

## 3. Lochy proceduralne — kroki 1 i 2 z sześciu

Kontrakt: **`docs/DUNGEON_GENERATOR_041.md`** — przeczytaj przed dotknięciem
czegokolwiek w tym obszarze. Zawiera budżety per tier, model seedów, reguły
respawnu i budżet różnorodności.

**Zapomniany Gaj zostaje ręcznym lochem tutorialowym.** Generator obsługuje
wyłącznie nowe lochy w regionach.

### Krok 1 — `dungeon_layout.gd` (284 linie) + `dungeon_rng.gd` (54)

Czysty generator grafu, zero węzłów Godota. Wejście `{seed, tier}`, wyjście
lista segmentów `{id, kind, rect, connections, depth, tags}`.

Własny xorshift64\* zamiast `RandomNumberGenerator` — w save trzymamy sam
`layout_seed`, więc układ musi być identyczny na każdej maszynie i po każdej
aktualizacji Godota.

Twardy limit **28 segmentów** (właściciel: „nigdy 30").

### Krok 2 — `dungeon_cells.gd` (170 linii)

Zamienia segmenty na słownik komórek podłogi w **dokładnie tym samym kształcie**,
co `_layout_cells()` w Zapomnianym Gaju. Dzięki temu ściany, sufit i kolizje jadą
istniejącą ścieżką.

Generator zostawia między prostokątami odstęp 1 komórki (żeby ściany się nie
zlewały), więc każde połączenie wymaga wydrążenia przejścia szerokości 3.
Bez tego loch jest zbiorem szczelnych pudełek.

### Zmierzone budżety — ważne przed krokiem 3

| Tier | Podłoga śr./max | Ściany śr./max | Instancje śr./max |
|---|---|---|---|
| 1 | 1041 / 1442 | 329 / 428 | 2411 / 3296 |
| 2 | 1401 / 1851 | 474 / 602 | 3276 / 4304 |
| 3 | 1726 / 2337 | 608 / 760 | 4061 / 5434 |
| 4 | 2146 / 2615 | 779 / 910 | **5073 / 6140** |

Zapomniany Gaj v2 to ~2672 instancje, więc tier 4 jest **2,3× cięższy**.

**Wniosek dla kroku 3: rysowanie nie jest problemem, kolizje są.** 6000 sześcianów
w `MultiMeshInstance3D` to kilka wywołań rysowania i ~74k trójkątów — UHD 620
uniesie. 6000 osobnych colliderów położy fizykę. Trzeba scalać ściany w ciągi.

### Znaleziony i naprawiony błąd projektowy

~3,5% lochów tieru 4 wychodziło z kręgosłupem długości 11 zamiast 21–27 —
generator zakleszczał się geometrycznie i po cichu oddawał kadłubek, czyli
deepwild dawał loch krótszy od startowego. Odrzucanie takich prób naprawiło to
w zerowej liczbie fallbacków na 2400 próbach.

---

## 4. Tło menu głównego — cykl dnia i nocy

`godot/game/scripts/ui/menu_sky.gd` (305 linii) zastępuje obracaną dioramę 3D.
Z `main_menu.gd` usunięte: `WorldEnvironment`, `DirectionalLight3D`, `Camera3D`,
`_world_art`, `_build_island()`, `_build_tree()`, `_box()`. Plik schudł z 527
do 455 linii.

Cykl 600 s (5 min dzień → noc, 5 min z powrotem). Osiem klatek kluczowych palety,
każda z kompletem kolorów — niebo, horyzont, blask, grzbiety, trawa, głębia —
więc w nocy grzbiety robią się granatowe, a nie tylko przyciemnione.

Poświata słońca ma **własny materiał w trybie dodawania**, bo zwykła
przezroczystość dawała mdły efekt.

Rzeczy statyczne (faktura trawy, poświata, przyciemnienie pod panel) są wypalane
**raz** do tekstur. Wcześniejsza wersja rysowała fakturę przez `set_pixel`
w podwójnej pętli — prawie milion wywołań z GDScriptu przy każdym starcie menu.
Test pilnuje progu 400 ms na budowę całego tła.

Ekran ładowania to nadal domyślne logo Godota — `boot_splash` nie jest ustawiony
w `project.godot`. Do zrobienia.

---

## 5. Modele i kreator rasy

### Problem, który to rozwiązuje

Właściciel zauważył w Cube World, że buty i ciało nie licują w kratkach — buty
wystają po 0,5 kratki z każdej strony. To nie fantazja grafika, tylko
**parzystość**: tułów szerokości 12 ma środek na krawędzi voxela, a para butów
6+1+6=13 ma środek na środku voxela.

`kostka_database.gd` centruje każdy model na jego własnym bounding boxie:

```gdscript
var origin := Vector3((minimum.x + maximum.x + 1) * 0.5, minimum.y, (minimum.z + maximum.z + 1) * 0.5)
```

Czyli to przesunięcie **już się dzieje**, tylko przypadkowo i bez kontroli grafika.

### Stan danych

- `character_parts` ma 220 wpisów, ale to 5 ras × (20 twarzy + 20 fryzur +
  4 ciała). **210 jest pustych**, prawdziwych modeli jest 10.
- `part_type` przyjmuje tylko `body`, `face`, `hair`. Całe ciało to jeden model,
  więc nie da się przesunąć butów względem tułowia.
- `character_parts` nie ma **żadnego pola pozycji**.
- `create_character_look_model()` dokłada ciało, twarz i fryzurę w pozycji
  zerowej — kompozycja opiera się wyłącznie na autocentrowaniu.

### Co dodane: `tools/model-editor/rig-assembler.js` (249 linii)

Przycisk **„▣ Kreator rasy"** w nagłówku Modelera. Tabela 14 części:
dwunastka z `ANIMATION_RIGS.humanoid` (`body`, `head`, `arm_l/r`, `hand_l/r`,
`leg_l/r`, `weapon`, `shield`, `tail`) plus `sheath_back` i `sheath_hip`
na broń schowaną.

Decyzja projektowa: **kreator używa dokładnie listy części z Animation Studio**,
więc to, co się składa, jest tym, co się animuje. Zero tłumaczenia między
narzędziami.

Do każdej części model z biblioteki plus przesunięcie X/Y/Z **z krokiem 0,5**.
Dwa widoki ortograficzne (przód i bok) z siatką co kratkę i osią symetrii.
Kolumna „Parzystość" liczy, czy część licuje z tułowiem, czy wypada 0,5 obok.

Podgląd używa **tej samej matematyki co loader gry**, więc kłamie tak samo jak
Godot.

### Nowa kolekcja danych

Zapis idzie do `data.character_rigs` w pliku gry:

```json
{ "id": "purrianie_male_body_type_1", "rig_profile": "humanoid",
  "race_id": "purrianie", "gender": "male", "body_type": "body_type_1",
  "scale": 1.0,
  "parts": { "body":  {"model": "...", "offset": [0, 0, 0]},
             "leg_l": {"model": "...", "offset": [-0.5, 0, 0]} } }
```

`scale` obsługuje inne rasy bez przerysowywania części — krasnolud 0,8, ork 1,15.

### Czego brakuje — to jest robota do wzięcia

**Godot nie czyta `character_rigs`.** `create_character_look_model()` dalej
skleja `body` + `face` + `hair` bez przesunięć. Trzeba dodać odczyt zestawu
i stosowanie `offset` oraz `scale`.

Uwaga: `kostka_database.gd` istnieje w **dwóch kopiach**
(`godot/addons/...` i `godot/game/addons/...`) i parytet między nimi jest
kontraktem z `AI_COLLABORATION.md`.

---

## 6. Czego NIE zweryfikowano

Sandbox, w którym pracowałem, nie ma Godota (są tylko binarki Windows) ani
przeglądarki. Logika lochów jest przewalidowana odwzorowaniem w Pythonie
(800 układów, zero błędów), ale **żaden test GDScript nie był uruchomiony**.

Do odpalenia na Windows:

```
01_Tools\Godot\Godot_v4.7-stable_win64_console.exe --headless ^
  --path 03_Source_Code\CubeForge\godot\game --script res://tests/dungeon_layout_test.gd
      → DUNGEON_LAYOUT_TEST_OK (800 ukladow)

  ... --script res://tests/dungeon_cells_test.gd
      → DUNGEON_CELLS_TEST_OK (240 ukladow)

  ... --script res://tests/menu_sky_test.gd
      → MENU_SKY_TEST_OK
```

Layout Modelera w czterech rozdzielczościach też nie był sprawdzony wizualnie:

```
node scripts/model_editor_check.mjs --layout
```

Paczka `Mythbounds_Tester_0.41` istnieje, ale jej smoke test padł na parse
errorze z sekcji 2. Po naprawie trzeba przebudować — skasuj folder i ZIP 0.41,
jeśli nie chcesz skoczyć na 0.42.

---

## 7. Kolejne kroki w bloku lochów

3. `dungeon_builder.gd` — MultiMesh per segment, scalanie kolizji w ciągi
4. Propsy i światło — pochodnie jako emisja plus pula 6–8 realnych świateł
5. Stan i respawn — `dungeon_runs`, czas światowy
6. Rozmieszczenie — adapter `region_context`, 1–2 wejścia na region

Istnieją już `dungeon_state_test.gd`, `dungeon_runtime_test.gd`
i `dungeon_benchmark_test.gd` dla Zapomnianego Gaju — przed krokiem 5 trzeba je
przejrzeć, żeby nie dublować stanu i respawnu.
