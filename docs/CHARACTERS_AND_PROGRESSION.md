# Postacie i progresja

## Model postaci

```text
Postać
├─ rasa
├─ wariant wyglądu: male/female
├─ typ ciała: body type 1/body type 2
├─ twarz: slot 1–20 dla danej rasy
├─ fryzura: slot 1–20 dla danej rasy
├─ klasa
├─ specjalizacja po osiągnięciu wymaganego poziomu
├─ poziom i XP
├─ maksymalnie 8 przypisanych aktywnych umiejętności
├─ pasywki i traity
└─ wyposażenie
```

Kolejne warstwy składają się zamiast nadpisywać cały rekord. Dzięki temu ta sama rasa może działać z wieloma klasami.

## Rasy

### Purrianie

- Status: pierwsza autorska rasa CubeForge i domyślna rasa startera.
- Pasywka: Koci instynkt.
- Mechanika: +6% szybkości bazowej przez trait rasowy.
- Wygląd: granatowe futro, kocie uszy, długi ogon i delikatnie świecące oczy bez ust ani wystających detali twarzy.
- Wariant bazowy: prosty strój i szalik; pancerz nie jest częścią ciała.
- Fantazja: zwinny, ciekawski wędrowiec; klasy pozostają osobnym wyborem.

### Człowiek

- Pasywka: Adaptacja.
- Mechanika startowa: większa pula zasobu.
- Wygląd: neutralne proporcje i duża różnorodność palet.
- Fantazja: elastyczny wybór dla początkujących.

### Elf

- Pasywka: Sokoli wzrok.
- Mechanika: zwiększona szansa krytyczna.
- Wygląd: smuklejsza sylwetka i charakterystyczne uszy.
- Fantazja: precyzja i mobilność.

### Krasnolud

- Pasywka: Kamienna skóra.
- Mechanika: dodatkowy pancerz.
- Wygląd: niższa i szersza sylwetka.
- Fantazja: odporność i stabilność.

### Ork

- Pasywka: Wojenny zapał.
- Mechanika: mnożnik obrażeń.
- Wygląd: większa masa, mocne barki i opcjonalne kły.
- Fantazja: presja ofensywna.

## Warianty male/female

Male i female są wariantami modelu, nie osobnymi rasami. Statystyki i dostęp do klas pozostają identyczne. Różnić mogą się:

- proporcje sylwetki;
- twarz i włosy;
- paleta;
- opcjonalne elementy kosmetyczne;
- nazwa ścieżki modelu.

Nie należy przypisywać mechanicznych bonusów do płci.

## Modułowy wygląd postaci

CubeForge nie duplikuje całej postaci dla każdej kombinacji kosmetycznej. Wygląd jest składany z lekkich referencji:

```text
Gotowy wygląd
├─ ciało: rasa + male/female + body type 1/2
├─ twarz: jeden z 20 slotów rasy
└─ fryzura: jeden z 20 slotów rasy
```

Dla pięciu ras biblioteka rezerwuje łącznie 220 slotów: 20 modeli ciała, 100 twarzy i 100 fryzur. Pusty slot jest planem produkcyjnym, a nie kopią modelu. Po opublikowaniu assetu z Modelera slot otrzymuje `model_ref` i status `ready`.

Generator postaci pozwala wybrać te trzy części i zapisać je jako rekord `character_looks`. Male/female oraz typ ciała są wyłącznie wizualne. Twarze i fryzury mogą być uniwersalne albo oznaczone wariantem podczas publikacji.

Wszystkie części muszą używać tej samej skali, orientacji i punktu odniesienia. Pivot ciała, twarzy i fryzury powinien znajdować się w tym samym układzie współrzędnych, aby Godot mógł nałożyć meshe bez ręcznych przesunięć.

### Styl i rozdzielczość postaci

Docelowy bohater ma przyjazne, autorskie proporcje chibi: głowa zajmuje około 40–45% wysokości, a tułów i nogi są krótkie. Oczy, brwi, rumieńce i usta są kolorami zastępującymi voxele na powierzchni `-Z`, a nie dodatkowymi voxelami przed twarzą. Purrianie używają jeszcze prostszej twarzy: tylko płaskich świetlistych oczu i subtelnego nosa. Profil **Postać HD** daje przestrzeń 32×32×64 i skalę voxela `0.04`.

### Widoczne wyposażenie

Bazowe ciało nie powinno zawierać pancerza klasowego. Docelowo postać będzie składana warstwowo:

```text
ciało rasy + twarz/futro + fryzura/uszy + hełm + tors + rękawice + buty + broń
```

Każdy element zbroi powinien powstawać jako osobny model w tej samej przestrzeni, skali i z tym samym pivotem. Runtime 0.22 ma pierwszą działającą warstwę nakładek Purrianina: kaptur Miry, pancerz Kamiennego Żuka, karwasze, buty tropiciela, totem oraz pierścień. Wersja 0.23 dodaje Nogawice Zielonego Szlaku i domyka wizualny slot `legs`. Broń i Amulet Strażnika pozostają obsługiwane przez wcześniejsze moduły. Nakładki są przebudowywane po zmianie `GameState.equipped` i pojawiają się również w podglądzie 3D menu.

Obecne nakładki są lekkimi bryłami proceduralnymi potwierdzającymi pipeline, nie finalnymi assetami wszystkich ras. Docelowy model z CubeForge musi zastąpić właściwą warstwę bez zmiany logiki slotu, statystyk ani zapisu.

Początkowy budżet to około 2–8 tys. zapisanych voxeli na kompletną postać i możliwie mało kolorów-materiałów. To nie jest sztywny limit; zostanie skorygowany po pomiarze w Godot na Intel UHD 620. Kierunek artystyczny może przypominać kolorowe voxelowe RPG, lecz wszystkie sylwetki, twarze, fryzury, palety i stroje CubeForge muszą być autorskie.

## Klasy i specjalizacje

Bazowy roster ma sześć rodzin i dwanaście specjalizacji:

| Rodzina | Specjalizacja A | Specjalizacja B | Zasób |
|---|---|---|---|
| Warrior | Weapon Master | Berserker | Rage |
| Shaman | Spirit Shaman | Elementalist | Spirit |
| Priest | Priest of Light | Cult Priest | Mana |
| Mage | Phase Mage | Wizard | Mana |
| Ninja | Shinobi | Samurai | Focus |
| Wanderer | Hunter | Bard | Focus/Rhythm |

Każda rodzina zaczyna z akcją LMB generującą zasób po trafieniu i ładowaną akcją RMB zużywającą 25–100. Każda specjalizacja ma sześć zdolności, z których gracz przypisuje cztery. Pełny opis broni, pasywek, zdolności i talentów znajduje się w `CLASS_COMBAT_DESIGN.md`.

## Zasady specjalizacji

- Specjalizacja jest wybierana od początku; umiejętności odblokowują się kolejno w małym drzewku.
- Jedna specjalizacja aktywna jednocześnie.
- Zmiana specjalizacji może być dozwolona w osadzie lub za koszt, nie w walce.
- Specjalizacja daje pasywkę i sześć aktywnych zdolności, ale tylko cztery mieszczą się na pasku.
- Różnica ma być widoczna w decyzjach podczas walki.
- Nie wystarczy zmiana `+8% damage`.

## Małe drzewka i punkty co poziom

Każdy poziom daje jeden `character_point`. Punkty są wydawane w krótkim drzewku klasy, specjalizacji albo przygody. Drzewka pozostają niewielkie dzięki węzłom wielorangowym i znaczącym rozwidleniom zamiast dziesiątek drobnych bonusów.

Przykładowa struktura jednego fragmentu:

```text
Fundament (1–3 rangi)
        |
   ┌────┴────┐
Wariant A  Wariant B (po 2–3 rangi)
   └────┬────┘
Mistrzostwo (1–3 rangi)
```

Wariant A i B powinny być alternatywą, nie obowiązkowym kompletem. Runtime potrzebuje struktury `id`, `max_rank`, `cost`, `level_required`, `prerequisites`, `effect`. Trainer w wiosce resetuje punkty za złoto.

## XP i poziomy

Domyślne ustawienia:

- maksymalny poziom: 50;
- bazowe XP: 100;
- wzrost: 1.16;
- specjalizacja: poziom 10;
- jeden `character_point` za każdy zdobyty poziom;
- utrata XP po śmierci nie może obniżyć poziomu ani odebrać wydanych punktów.

Obecna krzywa:

```text
xp_total(level) = xp_base × (growth^(level-1) - 1) / (growth - 1)
```

Wartości muszą zostać przetestowane na rzeczywistym tempie walki. Maksymalny poziom nie oznacza, że MVP potrzebuje zawartości do 50.

## Wzrost statystyk

Aktualna funkcja prototypowa:

- +5 health za poziom;
- +0.7 damage za poziom;
- +1 armor co 4 poziomy;
- +1 stamina co 2 poziomy;
- następnie pasywki rasowe, klasowe i specjalizacyjne.

To jest placeholder do generatora postaci. Finalny balans powinien używać jawnych krzywych lub tabel, a nie stałych ukrytych w kodzie.

## Kolejność modyfikatorów

1. Statystyki bazowe rasy.
2. Bonusy bazowe klasy.
3. Wzrost poziomu.
4. Modyfikatory `add`.
5. Modyfikatory `multiply`.
6. Modyfikatory `override` tylko dla wyjątkowych mechanik.
7. Sprzęt.
8. Efekty czasowe.

Obecny loader stosuje traity kolejno. Przed balansem produkcyjnym należy ustalić deterministyczne grupowanie operacji.

## Build postaci

Build powinien zawierać:

- rasa i jej pasywka;
- klasa;
- specjalizacja;
- 4 aktywne umiejętności wybrane z sześciu zdolności specjalizacji, poza stałymi LMB/RMB;
- niewielką liczbę rozpoznawalnych węzłów, część z kilkoma rangami;
- broń;
- pancerz lub akcesoria;
- 0–2 dodatkowe traity.

Gracz powinien rozumieć powód zmiany wyniku bez kalkulatora.

## Balans klas

Oceniamy:

- czas zabicia zwykłego przeciwnika;
- czas przeżycia pod presją;
- mobilność;
- kontrolę grupy;
- koszt i regenerację zasobu;
- trudność wykonania;
- użyteczność poza czystym DPS.

Nie balansujemy wyłącznie przez identyczny DPS. Klasy mogą mieć różne profile, ale każda musi mieć sensowną odpowiedź na typowe sytuacje.

## Pierwsza klasa runtime

Warrior jest rekomendowany jako pierwszy pionowy wycinek:

- proste ataki melee;
- łatwy hitbox;
- stamina;
- tarcza pozwala testować defensywę;
- brak pocisków i skomplikowanych summonów;
- dobra baza do testu animacji sztywnych części.
