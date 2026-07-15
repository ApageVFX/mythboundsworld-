# Raport Mythbounds 0.23.0

Data raportu: 2026-07-14.

Status: **wydanie funkcjonalne i wszystkie bramki QA zielone**.

## Zakres dostarczony

- wspólny `MythboundsCombatBalance` dla trzech przeciwników;
- poziom gracza ograniczony zakresem `level_min`–`level_max` stworzenia;
- niezależne, data-driven tempo wzrostu health, damage i XP;
- podstawowe okna TTK Warriora i Shamana dla slime’a, Żuka i Strażnika;
- maksymalna różnica 30% w bazowym tempie bossa;
- realny runtime bonusu obrażeń z biegłości mieczy i kosturów;
- efektywne obrażenia i mastery widoczne w HUD-zie oraz ekranie wyposażenia;
- `allowed_classes` dla miecza, kostura i totemu;
- F9 odświeżające aktywnych wrogów dla wczytanego poziomu z zachowaniem procentu HP;
- jednokrotne, idempotentne skalowanie fallbacków ataków specjalnych;
- sanitizacja niezgodnej broni po zmianie klasy i imporcie save bez usuwania jej z inventory;
- defensywne pomijanie niezgodnej broni przez auto-equip i Playera;
- parytet obu loaderów dodatku dla `allowed_classes` oraz cache tabel lootu;
- Nogawice Zielonego Szlaku w slocie `legs`, loot slime’a, auto-equip, save/load i nakładka 3D;
- zachowana wersja save v6.

## Kryteria balansu

| Cel | Zakres podstawowego TTK obu klas |
|---|---:|
| Leśny Slime | 3–4,5 s |
| Kamienny Żuk | 6–10 s |
| Pradawny Strażnik poziomu 5 | 40–60 s |

Test używa pełnego okna `hits × attack_interval` i wyłącznie podstawowych ataków. Rzeczywiste walki mogą być szybsze dzięki zdolnościom, biegłości, wyposażeniu i wykonaniu gracza.

## Automatyczna weryfikacja

| Bramka | Wynik |
|---|---|
| Pełna macierz headless | 27/27 |
| Grafika i wydajność | 8/8 |
| Combat balance | 18/18 |
| Equipment content | 21/21, 3025 losowań |
| Equipment runtime | 32/32 |
| Player class runtime | 36/36 |
| Desktop CubeForge | 24/24 zakładki, 0 błędów/ostrzeżeń/logów |

Test balansu potwierdza minimum i maksimum skalowania, wzrost zdrowia/obrażeń/XP, trzy okna TTK, limit różnicy bossowej, semantykę czasu od pierwszego trafienia, mastery 1/100/300 oraz cztery reguły zgodności klasowej.

Test zawartości potwierdza siedem przedmiotów rozszerzenia, nowy slot i model nogawic, częstotliwość 5%, zachowanie 7% pancerza Żuka, gwarantowany rdzeń, receptury i transakcyjny crafting. Runtime wyposażenia 32/32 potwierdza auto-equip, save/load, nakładkę `GreenTrailLeggings`, pomijanie niezgodnej broni i sanitizację importu bez utraty inventory. Runtime klasy 36/36 potwierdza sanitizację po zmianie klasy oraz odrzucenie surowego niezgodnego wpisu przez Playera. Regresja F9 sprawdza zachowanie procentu HP i brak kumulacji mnożnika ataków specjalnych.

## Wydajność Intel UHD 620

Renderer: OpenGL Compatibility. Każda próbka obejmuje 360 klatek.

| Scena | Średni/minimalny FPS | Węzły |
|---|---:|---:|
| Gra bazowa | 60/60 | 449 |
| Aktywny Pradawny Strażnik | 60/60 | 450 |
| Otwarty ekran wyposażenia | 60/60 | 583 |

Skalowanie jest obliczane przy spawnie i nie dodaje pracy co klatkę. Nowa nakładka mieści się w dotychczasowym limicie menu 620 węzłów.

## Stan wydania

- pełna regresja Godota — zaliczona;
- grafika i benchmarki na docelowym GPU — zaliczone;
- aplikacja desktopowa — zaliczona;
- dokumentacja — zaktualizowana;
- finalny CubeForge EXE — wersja 0.23.0, 1 932 800 bajtów, SHA-256 `A7F07325AF230C4AB24F86E6E2C75C416ED2FF8CC2F782F12C83AD9EE8D9D1A8`.

## Znane ograniczenia

- TTK nie jest symulacją pełnej rotacji ani walki ruchowej;
- przeciwnik zachowuje poziom ustalony przy spawnie podczas zwykłej gry; jawne F9 przelicza aktywne instancje dla wczytanego poziomu, zachowując procent HP;
- `accuracy_percent` biegłości jest widoczny w danych, ale nie steruje jeszcze szansą trafienia;
- specjalizacje nadal są odblokowane wcześniej w trybie prototypowym;
- proceduralne nogawice są pierwszą warstwą referencyjną Purrianina, nie finalnym modelem wszystkich ras.

## Następny priorytet

1. Trwałe różnice chunków i punkty zainteresowania ładowane razem z terenem.
2. Sesyjny balans zdolności, leczenia, przeżywalności i pełnych zestawów wyposażenia.
3. Dalszy loot oraz finalne modele warstw dla kolejnych ras.
4. Trzecia grywalna klasa dopiero po utrzymaniu kontraktu obecnej pary.
