# Narzędzia i pipeline zawartości

## Centrum CubeForge

Plik: `index.html`.

### Zapis

Zmiany są automatycznie zapisywane w localStorage przeglądarki. Nie jest to pełna kopia zapasowa. Regularnie używaj eksportu projektu JSON, szczególnie przed:

- dużą zmianą ID;
- importem innego projektu;
- wczytaniem startera;
- czyszczeniem danych przeglądarki;
- pracą na innym komputerze.

### Projekt przykładowy

Starter zastępuje obecne dane. Zawiera kompletny przykład relacji między rasą, klasą, specjalizacją, biomem i innymi systemami. Jest zestawem testowym, a nie finalnym balansem.

### Nawigacja

- Generator postaci — symulacja zestawu gracza.
- Centrum — metryki i skróty.
- Świat i ustawienia — seed, chunk, poziomy i XP.
- Walidacja — spójność danych.
- Zawartość gry — edycja rekordów.

### CRUD

- Dodaj tworzy rekord z bezpiecznymi domyślnymi wartościami.
- Duplikuj kopiuje rekord z nowym ID.
- Usuń wymaga potwierdzenia.
- Zmiana ID aktualizuje część bezpośrednich referencji, ale po każdej zmianie należy uruchomić walidację.

### Walidacja

Sprawdza:

- brak ID;
- duplikaty ID;
- znaki niedozwolone w ID;
- brakujące rekordy wskazane przez `ref:*`;
- brakujące rekordy w listach `refs:*`;
- domyślną rasę i biom.

Walidacja nie sprawdza jeszcze:

- semantycznej poprawności wpisów loot i ingredients;
- cykli questów;
- balansu liczb;
- istnienia plików modeli;
- unikalności nazw wyświetlanych;
- zgodności animacji z modelem.

### Generator postaci

Łączy dane rasy, wariantu, klasy, specjalizacji i poziomu. Pokazuje wynik, ale nie zastępuje runtime Godota. Używaj go do wykrywania oczywistych problemów w danych.

### Prompt dla AI

Generator promptu kopiuje bieżący rekord albo projekt do rozmowy. AI powinno zwrócić poprawiony JSON bez zmiany ID, jeśli nie jest to konieczne. Każdą odpowiedź AI trzeba zweryfikować przed importem.

## Edytor modeli voxelowych

Plik: `tools/model-editor/index.html`.

### Układ osi

- X — poziomo na siatce;
- Z — pionowo na siatce widoku z góry;
- Y — wysokość/warstwa;
- jednostka modelu: 1 voxel.

Godot używa osi Y jako góry, więc eksport odpowiada oczekiwanej orientacji.

### Profile rozdzielczości

Modeler rozdziela liczbę pól od fizycznego rozmiaru voxela:

| Profil | Przestrzeń robocza | `voxel_scale` | Zastosowanie |
|---|---:|---:|---|
| Mały asset | 16×16×32 | 0.10 | broń, mikstury, materiały i małe obiekty |
| Postać | 24×24×48 | 0.06 | prostsze NPC i prototypy |
| Postać HD | 32×32×64 | 0.04 | ciała, twarze, fryzury i bohater gracza |
| Środowisko | 48×48×96 | 0.05 | drzewa, skały, chmury i typowe obiekty świata |
| Środowisko HD | 64×64×128 | 0.05 | ważniejsze budynki i większe elementy terenu |
| Eksperymentalny | 96×96×192 | 0.04 | testy bardzo szczegółowych modeli; możliwe spowolnienie |

Można też wybrać własną siatkę do 96×96 i wysokość do 192. Zmniejszenie przestrzeni wymaga potwierdzenia, jeśli usunęłoby voxele. Zmiana profilu, wymiarów i skali wchodzi do undo/redo oraz autozapisu. Dla sprzętu docelowego domyślnym limitem produkcyjnym pozostaje 48×48×96; większe profile należy mierzyć wskaźnikiem budżetu i później w Godot.

### Narzędzia

- Dodaj — ustawia voxel w pustej lub zajętej komórce i nadaje aktywny kolor.
- Usuń — usuwa voxel.
- Pobierz — odczytuje kolor voxela.
- Maluj — zmienia kolor tylko istniejącego voxela.
- Wypełnij — wypełnia całą aktywną warstwę.

### Symetria

Symetria X i Z powiela operację. Przy modelu postaci najczęściej używaj jednej osi symetrii, a asymetryczne szczegóły dodawaj po jej wyłączeniu.

### Zastępowanie koloru bezpośrednio w 3D

Wybierz kolor z palety, a następnie w podglądzie 3D włącz **🎨 Zastąp w 3D**. Obok przełącznika zawsze widać kolor, który zostanie użyty. Wybranie narzędzia **Maluj** albo skrótu `4` również automatycznie włącza ten tryb. Następnie wybierz zakres:

- **Jedna kostka (box)** — zmienia kolor jednego wskazanego voxela i podaje jego współrzędne `X/Y/Z`;
- **Cała połączona ścianka** — zmienia kolor wszystkich połączonych voxeli tworzących odsłoniętą powierzchnię o tym samym kierunku.

Najechanie podświetla docelową kostkę wybranym kolorem i pokazuje jej współrzędne przed zmianą. Kliknięcie zastępuje wyłącznie kolor istniejących voxeli — nie dodaje kostek ani warstw. Przeciągnięcie nadal obraca widok, `Shift` + przeciągnięcie przesuwa, a kółko przybliża. Każde kliknięcie jest jednym krokiem `Ctrl+Z`. Ukryte i zablokowane warstwy nie są malowane; przy blokadzie pojawia się czytelny komunikat.

Kółko myszy nad siatką 2D, przyciski **Wyżej/Niżej** oraz klawisze PageUp/PageDown przeskakują wyłącznie między istniejącymi warstwami — pomijają puste wysokości i nigdy nie tworzą nowej warstwy. Suwak wysokości nadal pozwala wybrać pustą wysokość jako **podgląd**; pojawi się ona na liście zapisanych warstw dopiero po narysowaniu pierwszego voxela.

### Rysowanie kształtów na siatce

Wybierz narzędzie **Kształty** albo naciśnij `6`, a następnie wybierz:

- linię;
- prostokąt jako obrys lub wypełnienie;
- kwadrat jako obrys lub wypełnienie;
- okrąg albo pełne koło.

Dla linii, prostokątów i kwadratów przeciągnij od punktu początkowego do końcowego. Dla koła kliknij jego środek i przeciągnij promień. Półprzezroczysty podgląd pokazuje wynik przed puszczeniem przycisku. LPM dodaje voxele, PPM usuwa, a cały kształt można cofnąć jednym `Ctrl+Z`. Symetria X i Z powiela kompletny kształt.

### Warstwy i podgląd 3D

Każdy poziom Y może mieć własną nazwę, grupę, widoczność i blokadę edycji. Warstwy można tworzyć, duplikować, grupować, izolować, obracać o 90°, przesuwać w poziomie, wyciągać w pionie i usuwać. Ukryte warstwy nie pojawiają się w podglądzie, a zablokowanych nie można przypadkowo przemalować. Operacje warstw są pojedynczymi krokami undo/redo.

Podgląd obsługuje orbitę kamery w dwóch osiach, zoom, przesuwanie z klawiszem `Shift`, cztery gotowe rzuty, siatkę podłoża, osie XYZ i opcjonalnie mocniejsze krawędzie voxeli. Aktywna warstwa jest zaznaczona jasnym obrysem.

Rzut **Przód** pokazuje powierzchnię skierowaną ku `-Z`, czyli standardowy kierunek forward Godota. Domyślna izometria również eksponuje twarz, aby od razu było widać oczy, usta i linię włosów.

### Presety

**Postać chibi HD** jest przyjaznym modelem referencyjnym: używa 32×32×64, skali `0.04`, dużej kwadratowej głowy, krótkich nóg i miękkich naramienników. Duże oczy mają źrenice oraz jasne refleksy, usta tworzą mały uśmiech, a policzki mają subtelny rumieniec. Twarz, warstwowa fryzura, strój, pas, dłonie i buty mają osobne kolory oraz czytelne powierzchnie do przemalowania. Pozostaje bazą do przeróbki, a nie finalnym assetem konkretnej rasy.

**Purrianin HD** tworzy pierwszy szkic autorskiej kociej rasy: uszy, segmentowy ogon, granatowe futro, szalik i świetliste oczy. Oczy leżą na tej samej płaszczyźnie co przód głowy. Preset ustawia rasę `purrianie`, kategorię postaci i kompletny model referencyjny.

**Drzewo**, **Skała** i **Chmura** ustawiają profil środowiska, poprawną kategorię oraz gotową bazę do przemalowania. Generator brył dodaje pudełko, pustą skrzynię, kulę, elipsoidę, walec albo stożek do aktualnego modelu.

### Format JSON modelu

Modeler zapisuje metadane `id`, `name`, `category`, wymiary przestrzeni oraz `voxel_scale`. Dla broni, pancerza, mikstury, materiału, narzędzia i zwykłego przedmiotu przycisk publikowania osadza model w projekcie, tworzy odwołanie `cubeforge://models/<id>` i automatycznie tworzy albo aktualizuje wpis w `data.items`.

Kategoria **Postać / element wyglądu** nie tworzy przedmiotu. Pokazuje dodatkowe pola: rasa, element (`body`, `face`, `hair`, `complete`), wariant male/female, body type 1/2 i numer wariantu 1–20. Model trafia do `assets.models`, a odpowiadający mu slot w `assets.character_parts` otrzymuje referencję. Gotowy zestaw składa się i zapisuje w **Generatorze postaci**.

Kategorie środowiska (`tree`, `rock`, `cloud`, `plant`, `building`, `terrain`, `effect`) również nie tworzą przedmiotu. Publikują model wraz z miniaturą WebP do `assets.models`, skąd pojawia się on w Asset Studio.

## Asset Studio, powiązania i import

**Asset Studio** jest wspólną biblioteką opublikowanych modeli. Karty można filtrować po kategorii i nazwie; każda pokazuje miniaturę, liczbę voxeli i liczbę rekordów używających assetu. Przycisk **Edytuj w Modelerze** ładuje pełny model do autozapisu Modelera.

Formularze danych pokazują sekcję powiązań wychodzących i przychodzących. Zmiana ID aktualizuje zarówno pojedyncze pola `ref:`, jak i listy `refs:`. Przed usunięciem używanego rekordu pojawia się lista zależności i ostrzeżenie.

Import ma cztery tryby: zastąpienie projektu, import tylko modeli, scalenie z zachowaniem bieżących konfliktów oraz scalenie z nadpisaniem konfliktów. Przed zastosowaniem program pokazuje liczby rekordów, modeli i konfliktów. Historia przechowuje maksymalnie trzy lokalne migawki pełnego projektu; przed dużą zmianą warto utworzyć ręczny punkt przywracania.

Każdy voxel ma:

```json
{
  "position": [7, 1, 7],
  "color": "#ff0000"
}
```

JSON jest źródłem do dalszej edycji. OBJ jest źródłem do importu silnika.

### OBJ + MTL

Eksport zawiera tylko widoczne ściany sąsiadujących voxeli. Każdy kolor staje się materiałem w MTL. Przy większych modelach należy rozważyć:

- atlas kolorów;
- vertex colors;
- łączenie powierzchni tego samego materiału;
- greedy meshing;
- osobne sztywne części dla animacji.

### Nazewnictwo modeli

```text
models/races/czlowiek_male.obj
models/races/czlowiek_female.obj
models/creatures/lesny_slime.obj
models/items/drewniany_miecz.obj
models/environment/tree_oak_01.obj
```

MTL powinien leżeć obok odpowiadającego OBJ.

## Pipeline postaci

1. Wybierz rasę, male/female i body type 1/2.
2. Zbuduj ciało w modelerze i opublikuj je jako **Postać → Ciało**.
3. Zbuduj twarz, wybierz numer 1–20 i opublikuj ją do tego slotu.
4. Zbuduj fryzurę, wybierz numer 1–20 i opublikuj ją do tego slotu.
5. Dla wszystkich części wybierz **Postać HD**, zachowaj skalę `0.04`, osie i wspólny pivot.
6. Otwórz Generator postaci i wybierz ciało, twarz oraz fryzurę.
7. Kliknij **Zapisz jako postać**, aby utworzyć rekord `character_looks`.
8. Eksportuj projekt do Godota.
9. Użyj `create_character_look_model()` do złożenia meshy.
10. Dopiero po potwierdzeniu pipeline jednej postaci przygotuj pozostałe 20 wariantów.

### Pipeline widocznej zbroi — plan

1. Bazowe ciało modeluj bez hełmu i pancerza klasowego.
2. Dla hełmu, torsu, rękawic i butów użyj tej samej siatki 32×32×64, skali `0.04` i pivotu.
3. Publikuj zbroję jako przedmiot z odpowiednim slotem.
4. Runtime Godota będzie włączał model przedmiotu nad ciałem i ukrywał poprzedni model tego slotu.
5. Przed produkcją wielu zestawów sprawdź przenikanie części na jednym kompletnym zestawie Purrianina.

## Pipeline stworzenia

1. Model i materiały.
2. Rekord `creatures`.
3. Biom.
4. Umiejętności.
5. Loot table.
6. Zachowanie AI.
7. Scena testowa.
8. Test czasu zabicia i dropu.

## Pipeline przedmiotu

1. ID i typ.
2. Model.
3. Statystyki.
4. Umiejętności lub traity.
5. Loot/crafting.
6. Ikona — przyszły moduł.
7. Test założenia i zapisu.

## Tracker Excel

Tracker jest przeznaczony do zarządzania produkcją, nie do bezpośredniego wczytywania przez grę.

Edytuj:

- Status danych;
- Status modelu/VFX/animacji;
- Status balansu;
- Właściciel;
- Termin;
- Notatki.

Nie zmieniaj bez równoległej aktualizacji JSON:

- ID runtime;
- wartości statystyk;
- powiązań rekordów.

Docelowy synchronizator może później uczynić XLSX widokiem JSON, ale nie powinien powstać przed pierwszym runtime slice.
