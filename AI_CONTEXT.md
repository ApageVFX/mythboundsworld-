# AI_CONTEXT — przekazanie projektu CubeForge

## Jednozdaniowy opis

CubeForge to lekki toolkit i plan voxelowego action RPG w Godot 4, z autorskim edytorem modeli, data-driven systemem postaci i celem działania na Intel UHD 620.

## Stan repozytorium

- Lokalne repo Git.
- Gałąź `main`.
- Brak remote i brak publikacji.
- Narzędzia webowe działają lokalnie.
- Gotowa aplikacja Windows jest budowana jako pojedynczy `CubeForge.exe` przez Neutralinojs 6.8.0 i systemowy WebView2.
- Godot nie jest zainstalowany; kod GDScript nie przeszedł jeszcze testu w silniku.
- Modele z odwołaniem `cubeforge://models/<id>` są osadzonymi modelami voxelowymi. Nie zastępuj ich pustą ścieżką OBJ.
- Efekt mikstury, czas picia, możliwość ruchu, przerwanie obrażeniem i cooldown są niezależnymi ustawieniami.
- Tracker Excel istnieje w `tracking/`.

## Co działa

### Centrum danych

- CRUD dla danych rozgrywki oraz gotowych wyglądów postaci.
- Autozapis localStorage.
- Import/eksport całego projektu JSON.
- Walidacja ID i referencji.
- Starter o spójnych powiązaniach.
- Generator promptu dla AI.
- Generator postaci.

### Desktop

- własne okno Windows;
- pojedynczy EXE około 2 MB;
- zasoby centrum i modelera osadzone w pliku;
- stały port 59321 dla trwałego localStorage;
- bez bundlowania Chromium;
- niepodpisany cyfrowo — możliwe ostrzeżenie SmartScreen.

### Modeler

- siatki 8/16/24/32;
- 32 warstwy wysokości;
- dodawanie, usuwanie, pobieranie koloru, malowanie i wypełnianie;
- symetria X/Z;
- paleta i własny kolor;
- undo/redo;
- podgląd izometryczny;
- presety postaci, drzewa i platformy;
- autozapis;
- JSON i OBJ + MTL.
- publikowanie osadzonego modelu jako broni, pancerza, mikstury lub innego przedmiotu.
- malowanie w podglądzie 3D: pojedynczy voxel lub cała połączona ścianka; przeciągnięcie obraca bez malowania.
- narzędzie Kształty na siatce 2D: linie, prostokąty, kwadraty i koła z podglądem, usuwaniem PPM, undo oraz symetrią.
- publikowanie modeli jako ciało, twarz, fryzura albo kompletny model postaci bez tworzenia przypadkowego przedmiotu.
- biblioteka 220 lekkich slotów: 20 ciał, 100 twarzy i 100 fryzur dla pięciu ras.

### Dane startera

- 5 ras;
- 7 klas;
- 14 specjalizacji;
- 14 małych drzewek;
- 29 traitów;
- 48 umiejętności;
- 8 przedmiotów, w tym dwie mikstury i bandaż;
- 1 stworzenie;
- 1 biom;
- 1 loot table;
- 1 receptura;
- 1 quest;
- 1 zestaw animacji.

### Godot bridge

`kostka_database.gd` potrafi:

- wczytać i zindeksować paczkę JSON;
- pobierać rekordy po typie i ID;
- parsować listy CSV;
- naliczać traity;
- obliczać XP;
- składać postać z rasy, płci, klasy, specjalizacji i poziomu;
- losować loot.
- naliczać postęp biegłości broni i profesji;
- sprawdzać oraz wykonywać receptury atomowo;
- losować warianty przedmiotów z kontrolowanych pul afiksów.
- budować voxelowy `ArrayMesh` i tworzyć model przedmiotu;
- rozwiązywać sloty wyglądu i składać `Node3D` postaci z ciała, twarzy i fryzury;
- zwracać parametry czasowego użycia mikstur, jedzenia i bandaży.

Przedmioty losowe zawsze zachowują `base_item_id`. Afiksy muszą przejść filtry tagów i poziomu. Receptury odwołują się wyłącznie do istniejących rekordów `items`.

Nie wiadomo jeszcze, czy skrypt przechodzi parser aktualnej wersji Godota.

## System postaci

Postać = rasa + wariant male/female + body type 1/2 + twarz 1–20 + fryzura 1–20 + klasa + opcjonalna specjalizacja + poziom + sprzęt + traity.

Assety wyglądu są przechowywane jako modele w `assets.models`, natomiast `assets.character_parts` trzyma wyłącznie slot i `model_ref`. Gotowe kombinacje zapisuje `data.character_looks`. Nie twórz 200 kopii pełnej postaci.

Statystyki mają dwa poziomy: efekt uniwersalny dla każdej postaci oraz wagę zależną od profilu klasy. Nigdy nie zeruj Agility, Strength ani Intellect tylko dlatego, że nie są główną statystyką klasy. Szczegóły i wzory znajdują się w `docs/STATS_AND_ARMOR.md`.

Rasy:

- Człowiek — Adaptacja;
- Elf — Sokoli wzrok;
- Krasnolud — Kamienna skóra;
- Ork — Wojenny zapał;
- Lunari — Księżycowy przepływ.

Klasy:

- Shaman;
- Priest;
- Mage;
- Warrior;
- Berserker;
- Ninja;
- Hunter.

Każda klasa ma 2 specjalizacje. Specjalizacja odblokowuje się domyślnie na poziomie 10. Ma własną pasywkę, aktywną umiejętność i drzewko maksymalnie 5 punktów.

## Techniczne priorytety

1. Zainstalować Godot.
2. Utworzyć minimalny projekt Compatibility.
3. Skopiować addon i naprawić ewentualne błędy parsera.
4. Wczytać dane startera.
5. Zbudować scenę testową postaci.
6. Zbudować kontroler TPP.
7. Dodać testowego slime’a i atak.
8. Zmierzyć FPS.
9. Dopiero później generator chunków.

## Czego nie robić teraz

- multiplayera;
- nieskończonego świata;
- kompletnej fabuły;
- setek przedmiotów;
- rozbudowanego skill tree;
- zaawansowanych shaderów;
- lokalnego modelu AI;
- migracji do C#;
- publikacji repo bez zgody.

## Znane ryzyka

- Zintegrowana grafika ogranicza draw calle, cienie i zasięg widzenia.
- Naiwny voxel mesh może mieć zbyt wiele ścian i materiałów.
- OBJ z osobnym materiałem dla każdego koloru może wymagać optymalizacji.
- Proceduralny świat może blokować główny wątek.
- Specjalizacje mogą stać się wyłącznie modyfikatorami liczb zamiast zmieniać styl.
- Ręczne utrzymanie JSON i Excela może doprowadzić do rozjazdu danych.

## Najbliższe decyzje

- struktura sceny postaci;
- sposób składania sztywnych części modelu;
- format chunków i mesh generation;
- pierwsza grywalna klasa;
- kierunek kamery i sterowania;
- czy Excel pozostaje trackerem, czy powstaje synchronizator JSON ↔ XLSX.

## Definicja pionowego wycinka

Gracz uruchamia grę, wybiera Człowieka male/female i klasę Warrior, porusza się po małej Zielonej Łące, zabija slime’a, podnosi gałąź lub miecz, zdobywa XP i awansuje. Całość utrzymuje akceptowalny FPS na laptopie docelowym.

## Pliki obowiązkowe przed zmianą

- `README.md` — szybki obraz całości;
- `AGENTS.md` — zasady pracy;
- `docs/INDEX.md` — routing dokumentacji;
- `docs/ROADMAP.md` — aktualny etap;
- `docs/DECISIONS.md` — ustalenia;
- właściwy dokument tematyczny.
