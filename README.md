# CubeForge

CubeForge jest lokalnym zestawem narzędzi i projektem gry action RPG 3D o voxelowej, kolorowej grafice. Docelowa gra ma oferować proceduralny świat, eksplorację, walkę, klasy, specjalizacje, rozwój postaci, przedmioty, crafting i proste questy. Projekt czerpie inspirację z dawnych voxelowych RPG, ale nie kopiuje ich nazw, kodu ani assetów.

Projekt jest przygotowany z myślą o laptopie:

- Intel Core i5-8365U;
- 16 GB RAM;
- Intel UHD Graphics 620;
- ekran 1366×768;
- około 60–67 GB wolnego miejsca.

## Aktualny stan

Gotowe i przetestowane:

- centrum danych CubeForge działające po dwukliku w przeglądarce;
- edytor modeli voxelowych z paletą, warstwami, symetrią, podglądem 3D i pędzlem malowania;
- malowanie bezpośrednio w 3D: pojedynczy voxel albo cała połączona ścianka, z obrotem podczas pracy;
- rysowanie na siatce linii, prostokątów, kwadratów i kół — jako obrys lub wypełnienie;
- import i eksport modeli JSON oraz OBJ + MTL;
- publikowanie modelu voxelowego bezpośrednio jako broń, pancerz, miksturę lub inny przedmiot;
- publikowanie ciał, twarzy i fryzur do biblioteki części postaci;
- 20 slotów twarzy i 20 slotów fryzur na każdą rasę oraz body type 1/2 dla male/female;
- składanie i zapisywanie gotowego wyglądu w Generatorze postaci;
- mikstury z czasem użycia, ruchem podczas picia, czasem efektu i cooldownem;
- 5 przykładowych ras z wariantami male/female i pasywkami;
- 7 klas, po 2 specjalizacje każda;
- 14 małych drzewek talentów;
- traity, umiejętności, przedmioty, stworzenia, biomy, loot, crafting i questy;
- generator postaci pokazujący statystyki, XP i aktywne zdolności;
- walidacja ID i powiązań;
- addon/loader danych dla Godota;
- generator `ArrayMesh` z osadzonych modeli voxelowych dla Godota;
- tracker Excel z dashboardem i roadmapą;
- lokalne repozytorium Git.

Nie jest jeszcze gotowe:

- właściwy projekt gry Godot;
- grywalny kontroler postaci;
- generowanie i streaming chunków;
- system walki uruchomiony w silniku;
- finalne modele ras, dwa typy ciała oraz właściwe warianty twarzy i fryzur;
- rig i animacje;
- runtime test addonu, ponieważ Godot nie jest jeszcze zainstalowany.

## Uruchomienie narzędzi

### Aplikacja Windows

Najprościej uruchomić gotowy `CubeForge.exe` znajdujący się obok katalogu repozytorium w folderze `outputs`. Jest to pojedynczy, przenośny plik około 2 MB. Otwiera własne okno aplikacji i korzysta z zainstalowanego Microsoft Edge WebView2; nie otwiera karty zwykłej przeglądarki.

Program nie jest podpisany certyfikatem wydawcy, więc Windows SmartScreen może przy pierwszym uruchomieniu pokazać ostrzeżenie. Plik został zbudowany lokalnie z tego repozytorium.

Źródła i instrukcja ponownego builda znajdują się w `desktop/` oraz `scripts/build_desktop.ps1`.

### Centrum danych

Otwórz `index.html` w Edge albo Chrome. Nie trzeba uruchamiać serwera.

Ta metoda pozostaje awaryjną wersją developerską. Do codziennego użycia wybierz EXE.

1. Kliknij **Projekt przykładowy**.
2. Przejdź do wybranej kategorii w menu bocznym.
3. Edytuj dane; zapisują się automatycznie w pamięci przeglądarki.
4. Otwórz **Walidacja** i usuń wszystkie błędy.
5. Kliknij **Eksport do Godota**.

### Edytor modeli

Otwórz `tools/model-editor/index.html` albo kliknij **Edytor modeli** w centrum.

Podstawowe skróty:

- `1` — dodawanie voxeli;
- `2` — usuwanie;
- `3` — pobranie koloru;
- `4` — malowanie istniejących voxeli;
- `5` — wypełnienie warstwy;
- `Ctrl+Z` — cofnięcie;
- `Ctrl+Y` — ponowienie;
- kółko nad siatką — zmiana warstwy;
- `Page Up` / `Page Down` — warstwa wyżej / niżej;
- przeciąganie podglądu — pełny obrót modelu w dwóch osiach;
- `Shift` + przeciąganie podglądu — przesuwanie kamery;
- kółko nad podglądem — zoom.

Panel pokazuje warstwy jako stos miniatur, dzięki czemu od razu widać zawartość każdego poziomu Y. Pozwala nazywać, ukrywać, blokować, wstawiać nad aktywną, duplikować i usuwać poziomy. Podgląd 3D oferuje rzuty izometryczny, z góry, z przodu i z boku, siatkę podłoża oraz tryb wyraźnych krawędzi.

Zapis JSON zachowuje edytowalny model. Eksport OBJ + MTL służy do przeniesienia modelu do Godota.

## Struktura repozytorium

```text
CubeForge/
├─ index.html                         centrum danych
├─ README.md                          szybki start
├─ AGENTS.md                          trwałe zasady dla agentów AI
├─ AI_CONTEXT.md                      kompletne przekazanie kontekstu
├─ CONTRIBUTING.md                    zasady zmian i commitów
├─ CHANGELOG.md                       historia wersji
├─ desktop/                           konfiguracja i ikona aplikacji Windows
├─ docs/
│  ├─ INDEX.md                        indeks dokumentacji
│  ├─ GAME_DESIGN.md                  wizja i pętla gry
│  ├─ CHARACTERS_AND_PROGRESSION.md   rasy, klasy i rozwój
│  ├─ TOOLS_AND_CONTENT.md            instrukcja narzędzi i pipeline
│  ├─ DATA_DICTIONARY.md              format i relacje danych
│  ├─ TECHNICAL_ARCHITECTURE.md       architektura techniczna
│  ├─ GODOT_IMPLEMENTATION.md         plan implementacji Godot
│  ├─ TESTING_AND_RELEASE.md          QA, wydajność i wydania
│  ├─ ROADMAP.md                      etapy projektu
│  ├─ DECISIONS.md                    rejestr decyzji
│  └─ GLOSSARY.md                     słownik pojęć
├─ godot/addons/kostka_forge/         plugin i runtime loader
├─ schemas/project.schema.json        schemat projektu
├─ scripts/
│  ├─ build_tracker.mjs               generator trackera Excel
│  └─ build_desktop.ps1               generator aplikacji Windows
├─ tracking/CubeForge_Tracker.xlsx  bieżący tracker
└─ tools/model-editor/index.html      edytor modeli
```

## Integracja z Godot 4

1. Zainstaluj Godot 4.x w wersji standardowej bez .NET.
2. Utwórz projekt z rendererem **Compatibility**.
3. Skopiuj `godot/addons/kostka_forge` do `addons/kostka_forge` projektu.
4. Włącz **CubeForge Data Bridge** w ustawieniach pluginów.
5. Utwórz folder `res://data`.
6. Eksport z centrum zapisz jako `res://data/cubeforge_game_data.json`.
7. Umieść modele i odpowiadające im MTL w `res://models`.

Przykłady:

```gdscript
var race := KostkaDB.get_entry("races", "elf")
var mage := KostkaDB.get_entry("classes", "mage")
var character := KostkaDB.build_character(
    "elf",
    "female",
    "mage",
    "mage_pyromancer",
    20
)
```

## Tracker Excel

`tracking/CubeForge_Tracker.xlsx` zawiera:

- dashboard projektu;
- roadmapę z priorytetem, statusem, właścicielem i zależnościami;
- macierz 5 ras × 7 klas;
- listy modeli i statusów animacji;
- pełne tabele wszystkich danych startowych;
- edytowalną krzywą XP;
- walidacje i formatowanie warunkowe.

Statusy są ręcznie edytowalne. Dashboard i procent roadmapy wynikają z formuł. Na razie nie ma automatycznej synchronizacji Excel ↔ przeglądarka; JSON pozostaje źródłem danych dla gry, a Excel źródłem planowania i kontroli produkcji.

## Zasady projektu

- Najpierw pionowy wycinek, potem skala.
- Gameplay ma działać na Intel UHD 620.
- Każdy system musi dać się testować osobno.
- Dane gry mają być niezależne od kodu.
- Rasa, klasa i specjalizacja powinny zmieniać styl, nie tylko liczby.
- Drzewka pozostają małe i czytelne.
- Multiplayer nie należy do pierwszej wersji.
- Nie kopiujemy cudzych assetów, nazw ani kodu.

## Zalecany następny etap

Pierwszy grywalny pionowy wycinek:

1. instalacja Godota;
2. pusty projekt z Compatibility;
3. kontroler TPP i kamera;
4. jedna tymczasowa postać Warrior;
5. płaska arena lub jeden chunk;
6. Leśny slime;
7. atak, obrażenia i śmierć;
8. jeden drop i podniesienie przedmiotu;
9. XP i awans na drugi poziom;
10. pomiar FPS na tym laptopie.

Pełny plan znajduje się w `docs/ROADMAP.md`.
