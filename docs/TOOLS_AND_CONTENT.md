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

### Narzędzia

- Dodaj — ustawia voxel w pustej lub zajętej komórce i nadaje aktywny kolor.
- Usuń — usuwa voxel.
- Pobierz — odczytuje kolor voxela.
- Maluj — zmienia kolor tylko istniejącego voxela.
- Wypełnij — wypełnia całą aktywną warstwę.

### Symetria

Symetria X i Z powiela operację. Przy modelu postaci najczęściej używaj jednej osi symetrii, a asymetryczne szczegóły dodawaj po jej wyłączeniu.

### Malowanie bezpośrednio w 3D

W podglądzie 3D włącz **Malowanie 3D** i wybierz zakres:

- **Jedna kostka** — zmienia kolor jednego wskazanego voxela;
- **Cała połączona ścianka** — zmienia kolor wszystkich połączonych voxeli tworzących odsłoniętą powierzchnię o tym samym kierunku.

Kliknięcie maluje wybranym kolorem. Przeciągnięcie obraca widok, `Shift` + przeciągnięcie przesuwa, a kółko przybliża. Ukryte i zablokowane warstwy nie są malowane.

Kółko myszy nad siatką 2D, przyciski **Wyżej/Niżej** oraz klawisze PageUp/PageDown przeskakują wyłącznie między istniejącymi warstwami — pomijają puste wysokości i nigdy nie tworzą nowej warstwy. Suwak wysokości nadal pozwala wybrać pustą wysokość jako **podgląd**; pojawi się ona na liście zapisanych warstw dopiero po narysowaniu pierwszego voxela.

### Rysowanie kształtów na siatce

Wybierz narzędzie **Kształty** albo naciśnij `6`, a następnie wybierz:

- linię;
- prostokąt jako obrys lub wypełnienie;
- kwadrat jako obrys lub wypełnienie;
- okrąg albo pełne koło.

Dla linii, prostokątów i kwadratów przeciągnij od punktu początkowego do końcowego. Dla koła kliknij jego środek i przeciągnij promień. Półprzezroczysty podgląd pokazuje wynik przed puszczeniem przycisku. LPM dodaje voxele, PPM usuwa, a cały kształt można cofnąć jednym `Ctrl+Z`. Symetria X i Z powiela kompletny kształt.

### Warstwy i podgląd 3D

Każdy poziom Y może mieć własną nazwę, widoczność i blokadę edycji. Warstwy można tworzyć, duplikować i usuwać. Ukryte warstwy nie pojawiają się w podglądzie, a zablokowanych nie można przypadkowo przemalować.

Podgląd obsługuje orbitę kamery w dwóch osiach, zoom, przesuwanie z klawiszem `Shift`, cztery gotowe rzuty, siatkę podłoża, osie XYZ i opcjonalnie mocniejsze krawędzie voxeli. Aktywna warstwa jest zaznaczona jasnym obrysem.

### Presety

Presety są testami funkcji, nie assetami produkcyjnymi. Można je nadpisać i zapisać jako nowy projekt.

### Format JSON modelu

Modeler zapisuje metadane `id`, `name` i `category`. Dla broni, pancerza, mikstury, materiału, narzędzia i zwykłego przedmiotu przycisk publikowania osadza model w projekcie, tworzy odwołanie `cubeforge://models/<id>` i automatycznie tworzy albo aktualizuje wpis w `data.items`.

Kategoria **Postać / element wyglądu** nie tworzy przedmiotu. Pokazuje dodatkowe pola: rasa, element (`body`, `face`, `hair`, `complete`), wariant male/female, body type 1/2 i numer wariantu 1–20. Model trafia do `assets.models`, a odpowiadający mu slot w `assets.character_parts` otrzymuje referencję. Gotowy zestaw składa się i zapisuje w **Generatorze postaci**.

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
5. Zachowaj wspólną skalę, osie i pivot dla wszystkich części.
6. Otwórz Generator postaci i wybierz ciało, twarz oraz fryzurę.
7. Kliknij **Zapisz jako postać**, aby utworzyć rekord `character_looks`.
8. Eksportuj projekt do Godota.
9. Użyj `create_character_look_model()` do złożenia meshy.
10. Dopiero po potwierdzeniu pipeline jednej postaci przygotuj pozostałe 20 wariantów.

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
