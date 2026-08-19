# Generator lochów 0.41 — kontrakt danych

Krok 0 bloku „lochy proceduralne”. Sam kontrakt, bez kodu. Reszta kroków
buduje wyłącznie na tym, co jest tutaj.

Zapomniany Gaj **nie jest** objęty tym dokumentem. Zostaje ręcznym lochem
tutorialowym i pierwszą bazą gracza.

## 0. Kierunek

Cel produktu: **odtworzyć Cube World i rozwinąć go dalej** — podobny wygląd
i renderowanie, podobna rodzina klas, plus własne mechaniki. Świat ma być
unikatowy, nie powtarzalny: dwa lochy w tym samym świecie nigdy nie mają
tego samego układu.

## 1. Topologia świata

Region (biom) jest **zamkniętą jednostką**, nie pierścieniem odległości.
Zawiera miasto, potwory, wędrowców, zasoby, punkty odkrycia, minibossy
i lochy; wioski spina siecią dróg.

Kod ma dziś model pierścieniowy (`danger_region_system.gd`, `distance_min/max`).
Generator **nie zależy** od tego, który model wygra — dostaje kontekst:

```
region_context = { region_id, tier, biome_id, seed }
```

Dziś rozwiązuje go system pierścieni, po przebudowie świata — zamknięty biom.
Przebudowa świata to osobny blok, po lochach.

## 2. Ile lochów na region

Region losuje jeden z dwóch wariantów:

| Wariant | Lochów | Budżet segmentów każdego |
|---|---:|---|
| `single_large` | 1 | 100% budżetu tieru |
| `double_small` | 2 | po 55–60% budżetu tieru |

Sumaryczna zawartość regionu zostaje mniej więcej stała, zmienia się kształt
przygody. Wariant jest deterministyczny z `region_context.seed`.

## 3. Budżet segmentów

Segment = jeden korytarz albo jedna komnata.

| Tier | Poziom | Segmenty | Ukryte pokoje | Pułapki |
|---|---:|---:|---:|---:|
| 1 | 1–2 | 8–11 | 0–1 | 0 |
| 2 | 2–4 | 12–16 | 1 | 1–2 |
| 3 | 4–6 | 16–21 | 1–2 | 2–4 |
| 4 | 6–8 | 21–27 | 2–3 | 4–6 |

**Twardy limit: 28.** Właściciel określił, że loch nigdy nie ma mieć 30
segmentów; zostawiamy dwa segmenty marginesu.

Wariant `double_small` liczy budżet po przemnożeniu przez 0,55–0,60 i również
podlega limitowi.

## 4. Rodzaje segmentów

| Rodzaj | Rola | Reguła |
|---|---|---|
| `entrance` | wejście z powierzchni | dokładnie jeden, zawsze pierwszy |
| `corridor` | łącznik | może występować po kilka z rzędu |
| `room` | komnata | miejsce walki i propsów |
| `junction` | rozwidlenie | ma ≥3 połączenia |
| `hidden` | ukryty pokój | zawsze liść, wejście zamaskowane |
| `boss_hall` | sala bossa | dokładnie jedna, zawsze ostatnia na kręgosłupie |

Układ to kręgosłup `entrance → … → boss_hall` z odnogami. Ukryty pokój wisi
na komnacie i wraca do niej — wzorzec `pokój B → ukryty → pokój B`.
Maskowanie wejść spina się z **D-053** (kryształy, mechanizmy, sekrety).

## 5. Propsy — bez własnej taksonomii

Generator **nie definiuje** własnych kategorii. Używa katalogu z Modelera
(`tools/model-editor/asset-catalog.js`), kolekcja `dungeon`, i steruje się
trzema polami wpisu:

- `placement` — `ground` | `wall` | `ceiling`; decyduje, gdzie props może stanąć
  (pochodnie i tak na ścianę, łańcuchy pod sufit)
- `collision` — `solid` | `walkable` | `doorway` | `decorative`; tylko `decorative`
  wolno stawiać na trasie przejścia
- `interaction` — m.in. `light`, `loot`, `trap`, `break`, `inspect`

Zasady rozmieszczania:

1. Każdy loch ma **dokładnie jedną** skrzynię `interaction: loot` w sali bossa
   (D-053: skrzynia na końcu każdego dungeonu). Dodatkowe skrzynie mogą wypaść
   w ukrytych pokojach.
2. `dungeon_trap` stawiamy wyłącznie w korytarzach i tylko w liczbie z tabeli
   tieru. W kroku 4 pułapka to **miejsce na układzie**; jej działanie to osobny
   krok, oparty na istniejącym telegraphu Pradawnego Strażnika.
3. Propsy `solid` nigdy nie zamykają jedynej ścieżki — po ich dostawieniu
   przejezdność `entrance → boss_hall` musi dalej istnieć.

## 6. Światło

Pochodnie (`dungeon_torch`, `placement: wall`, `light: true`) rysujemy jako
**materiał emisyjny** na dowolnej liczbie ścian.

Realnych świateł jest **stała pula 6–8**, przypisywana dynamicznie do pochodni
najbliższych graczowi. Liczba realnych świateł nie rośnie z długością lochu.

Powód jest twardy: docelowa maszyna to Intel UHD 620, świat po Visual Passie
urósł 2,4× i **nie ma potwierdzonego FPS na Windows**. Kilkadziesiąt
`OmniLight3D` położy grę niezależnie od reszty optymalizacji.

## 7. Stan lochu i respawn

Zapis per świat (seed), per loch:

```
dungeon_runs[dungeon_id] = {
  layout_seed,      # WŁASNY seed tego lochu - nie seed świata
  cleared,          # bool — boss pokonany
  last_exit_day,    # doba świata, w której gracz ostatnio wyszedł
  killed_spawns[]   # id pokonanych przeciwników w bieżącym podejściu
}
```

### Model seedów — źródło unikatowości

Seed świata **nie jest** seedem lochu. Łańcuch wygląda tak:

```
seed świata  →  rozkład biomów
             →  dla każdego biomu: ile lochów i gdzie
             →  dla każdego lochu: WŁASNY layout_seed
```

`layout_seed` powstaje z wymieszania seeda świata, id regionu i indeksu lochu
w regionie. Efekt: w świecie `12345` każdy z kilkudziesięciu lochów ma inny
układ, inne rozgałęzienia, inne ukryte pokoje. Żadne dwa nie są bliźniakami.

To jest odpowiedź na „nie może być tak, że każdy loch wygląda tak samo”.
Powtarzalny jest wyłącznie **cały świat jako całość** — ten sam seed świata
odtwarza ten sam zestaw unikatowych lochów.

Reguły:

1. **Boss pokonany → `cleared = true` na stałe.** Przeciwnicy nie wracają nigdy,
   boss nie wraca, loch zostaje pustą, przechodzalną lokacją. Dotyczy wyłącznie
   lochów — potwory w otwartym świecie respawnią się normalnie, bez zmian.
2. **Wyjście przed pokonaniem bossa** zapisuje `last_exit_day`. Po przekroczeniu
   granicy doby świata `killed_spawns` czyści się **w całości** — populacja
   wraca komplet, nie częściowo.
3. **`layout_seed` nie zmienia się po wejściu.** Konkretny loch ma swój kształt
   na stałe, żeby dało się go nauczyć i żeby scenariusz „wyszedłem po jedzenie,
   wracam” miał sens. Unikatowość bierze się z tego, że **każdy loch ma inny
   seed**, a nie z przelosowywania jednego lochu w kółko.
4. **Nowy seed świata = nowy komplet lochów.** Wyczyszczony loch nie wraca
   w obrębie tego samego świata.

Scenariusz kontrolny właściciela, który musi przechodzić w teście:

> Wyczyść loch A. Wejdź do B, zabij część przeciwników, wyjdź. Prześpij noc
> w obozie. Wróć do B — przeciwnicy są z powrotem w komplecie. Wróć do A —
> pusto, bo boss padł.

## 7a. Budżet różnorodności — dlaczego sam graf nie wystarczy

Sama topologia **nasyca się szybko**. Gracz nie widzi grafu, tylko sylwetkę,
paletę, punkty orientacyjne i rytm. Trzydzieści lochów różniących się wyłącznie
liczbą korytarzy będzie odbierane jako trzy lub cztery.

Dlatego różnorodność musi iść po kilku **niezależnych** osiach:

| Oś | Skąd | Wpływ na „to już widziałem” |
|---|---|---|
| Topologia | generator | mały — nasyca się po kilku lochach |
| Motyw i paleta | `dungeon_themes` per biom | **największy** |
| Kształty komnat | pule szablonów | duży |
| Poziomy pionowe | `dungeon_stairs` z katalogu | duży |
| Komnaty-landmarki | ręcznie autorskie, stawiane proceduralnie | **największy** |
| Obsada i propsy | pule per motyw | średni |

Kluczowa decyzja: **układ proceduralny + komnaty autorskie**. Generator układa
graf i trasę, ale 1–3 komnaty w każdym lochu pochodzą z ręcznie zrobionej puli
(krypta, więzienie, biblioteka, kuźnia, zalana sala, sala tronowa). Tak robią
dobre roguelike’i i tak unika się wrażenia maszyny losującej.

To jest też miejsce na twoją pracę ręczną w Modelerze — Codex dodał już presety
konstrukcyjne (`dungeon_room`, `dungeon_corridor`, `dungeon_stairs`) i wyposażenie.
Im więcej autorskich komnat wrzucisz do puli, tym później pojawi się powtarzalność.

### Stan osi

- **Topologia** — zrobione (`dungeon_layout.gd`).
- **Komnaty-landmarki** — zrobione (`dungeon_landmarks.gd`). Cztery wzory
  stemplowane na komnatach: `pillar_hall`, `monolith_hall`, `octagon_hall`,
  `inner_sanctum`. Nie wymagają żadnych nowych modeli, bo zmieniają sam kształt
  wnętrza; assety mogą dojść później jako dekoracja.
  Liczba per tier: 1 / 1 / 2 / 3.
- **Motyw i paleta per biom** — zrobione (`dungeon_themes.gd`). Sześć motywów:
  `quarry`, `ossuary`, `flooded`, `overgrown`, `emberforge`, `timbered`.
  Każdy opisuje cztery powierzchnie (podłoga, sufit, ściana, żar pochodni)
  rodziną tekstury i kolorem, więc działa na gotowej geometrii bez nowych
  modeli. Biom zawęża pulę — w łąki nie trafi zarzewie. Wybór deterministyczny
  z `layout_seed`, osobnym strumieniem losowym niż układ i landmarki.
- **Obsada i propsy** — wykończenie zrobione (`dungeon_props.gd`): skrzynie,
  kości i gruz, wszystko sterowane motywem. Skrzynia w sali bossa jest
  gwarantowana (D-053), ukryte pokoje dostają własną. Propsy **nie usuwają
  komórek i nie dostają kolizji** — dlatego nie mogą odciąć trasy ani rozdać
  fizyce nowych kształtów; wąskim gardłem lochu są kolizje, nie rysowanie.
  Obsada przeciwników per motyw — do zrobienia.
- **Poziomy pionowe** (`dungeon_stairs`) — do zrobienia. To jedyna oś, która
  wymaga przejścia komórek z `Vector2i` na model 3D, więc jest najdroższa.

Uwaga na kierunek działania wzorów: usunięcie komórki z `cells` **nie robi dziury
w podłodze**, tylko zostawia lity kamień, bo ściany generują się wokół każdej
pustki. Dlatego wzory nazywają się tym, czym faktycznie są.

## 8. Potwory proceduralne — interfejs, nie implementacja

Generowanie potworów ze statystykami jest **osobnym blokiem** i osobnym
plikiem. Loch nie wie, jak powstaje przeciwnik — dostaje gotowy rekord.

Nie budujemy tego od zera. W danych są już wszystkie klocki:

- `creatures` — baza z `level_min/max`, `health`, `damage`, `xp_reward`
  oraz `health_growth`, `damage_growth`, `xp_growth` (skalowanie per poziom)
- `affixes` — wzorzec `position` (prefix/suffix), `rarity`, `stat`, `operation`,
  `min_value`/`max_value`, `weight`, `min_level`; dziś dla przedmiotów
- `traits` (26) i `abilities` (139) do doklejania zachowań
- konwencja `model: "procedural://creatures/<id>"` — już używana przez
  Kamiennego Żuka i Pradawnego Strażnika

Propozycja: **kolekcja `creature_affixes` zbudowana dokładnie jak `affixes`**.
Potwór proceduralny to `bazowe stworzenie + poziom + 0–3 afiksy`, np.
„Ostry Leśny Slime” z podbitym `damage`. Ten sam mechanizm, który już działa
dla przedmiotów, tylko inna pula i inne dozwolone tagi.

Kontrakt między blokami — loch prosi o obsadę:

```
spawn_request  = { tier, level_min, level_max, count, role }   # role: trash | elite | boss
spawn_response = [ { creature_id, level, affixes[], stats{}, spawn_id } ]
```

Dzięki temu krok 5 (stan i respawn) operuje na `spawn_id` i nie musi wiedzieć,
czy przeciwnik był losowany, czy wpisany ręcznie.

## 9. Czego generator nie robi

- Nie rusza Zapomnianego Gaju.
- Nie definiuje własnych kategorii assetów — katalog Modelera jest źródłem prawdy.
- Nie zmienia modelu świata z pierścieni na biomy; czyta go przez `region_context`.
- Nie losuje statystyk potworów — prosi o obsadę przez `spawn_request`.
- Nie tworzy `OmniLight3D` per pochodnia.
- Nie przekracza 28 segmentów w żadnym wariancie ani tierze.

## 10. Kolejność bloków

1. **Lochy — układ** (kroki 1–3): generator grafu, komórki, builder. Tu jesteśmy.
2. **Lochy — wykończenie** (kroki 4–6): propsy, światło, stan i respawn, rozmieszczenie.
3. **Potwory proceduralne**: `creature_affixes` i generator obsady.
4. **Świat na zamknięte biomy**: zamiana pierścieni na siatkę regionów w stylu
   Cube World, wioski spięte drogami.

Bloki 3 i 4 są większe niż wygląda i każdy dotyka innych plików. Robienie ich
równolegle z lochami oznacza trzy duże zmiany naraz na repo, które przez
tydzień nie miało ani jednego commita.
