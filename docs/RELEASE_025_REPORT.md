# Raport wydania 0.25 — First Hearth

## Wynik

Wydanie dostarcza pierwszą data-driven wioskę usługową Mythbounds. First Hearth działa jako deterministyczne, streamowane i trwałe POI w chunku `(-3, 2)`, zawiera czterech mieszkańców, cztery usługi oraz fizyczne kowadło. Runtime UI pozostaje angielski i współpracuje z Adventure Menu pod `P`.

## Dostarczony zakres

- First Hearth jako rasowa wioska Purrian;
- pięć lekkich grup `MultiMesh` i sześć zgrubnych kolizji;
- Trainer, Recipe Merchant, Blacksmith i General Merchant;
- ponowna walidacja każdej transakcji przed zmianą złota, inventory, specjalizacji lub receptur;
- blacksmith połączony z fizycznym kowadłem zamiast zdalnego craftingu;
- trwałe poznawanie receptur;
- save v7 z instancjami POI i migracją v6;
- ProfessionSystem save v2 z `known_recipes` i migracją v1;
- angielskie menu usług oraz zachowane Adventure Menu `[P]`.

## Automatyczna weryfikacja

| Bramka | Wynik |
|---|---:|
| Pełna macierz headless | 39/39 |
| Grafika i wydajność | 11/11 |
| Wioska | 5 MultiMesh, 6 kolizji, 4 mieszkańców |
| Zapis | GameState v7, ProfessionSystem v2 |

Testy obejmują katalog osad, stabilny seed i fingerprint, builder, wykluczenie dekoracji, idle streaming, integrację gry, czterech providerów, menu usług, walidację domenową, zakup przedmiotu i receptury, zmianę specjalizacji, fizyczne kowadło, migracje oraz zachowanie po F5/F9.

## Wydajność Intel UHD 620

Renderer: OpenGL Compatibility.

| Scena | Średni/minimalny FPS | Węzły | Dodatkowy wynik |
|---|---:|---:|---|
| Gra bazowa | 60/60 | 452 | — |
| Aktywny Zapomniany Gaj | 60/60 | 453 | — |
| Equipment Menu | 60/60 | 586 | podgląd 76 węzłów |
| First Hearth | 60/60 | 501 | 4 mieszkańców |

First Hearth pozostaje poniżej bramki 540 węzłów testu wioski i zachowuje próg minimum 30 FPS z dużym zapasem.

## Kompatybilność

- save v6 migruje do v7 przez dodanie trwałych `poi_instances`;
- zapis profesji v1 migruje do v2 bez utraty poziomu ani XP;
- domyślne receptury pozostają znane, a vendor-only recipe jest utrwalana po zakupie;
- istniejące wyposażenie, questy, pokonany boss i pozycja gracza pozostają zachowane;
- format Adventure Menu 0.24 nie został złamany.

## Ograniczenia

- trainer zmienia specjalizację w bieżącej klasie, ale nie resetuje jeszcze punktów talentów;
- blacksmith nie craftuje w dialogu; użycie wymaga podejścia do kowadła;
- pierwsza wioska ma czterech aktywnych usługodawców, bez symulacji pełnej populacji;
- obozowanie, sen, patrole i kolejne osady nie należą do 0.25;

## Pakiet desktopowy

- wersja: `0.25.0`;
- rozmiar EXE: 1 952 256 bajtów;
- SHA-256: `038860540AAD9AE21AA40D066362860AA75E676C8EA0788B95064271FF664744`;
- źródłowy JavaScript centrum danych i modelera przechodzi parser;
- konfiguracja oraz dane Godota przechodzą parser JSON.
- finalny EXE wystawia port `59321`, a centrum danych i modeler odpowiadają HTTP 200;
- osadzone zasoby zawierają kontrakty `settlements`, `first_hearth` oraz ARIA wyboru warstw modelera.

## Następny etap

Najpierw należy przeprowadzić krótką sesję użyteczności First Hearth, następnie zbudować campfire oraz sleeping bag na istniejącym trwałym pipeline POI. Dopiero później dochodzą sen `5×`, biomowe spotkania, namiot, mieszane wioski i łańcuchy prowadzące do kolejnych dungeonów.
