# START HERE — pierwszy asset w CubeForge

Tak — **możesz już teraz zacząć uzupełniać CubeForge własnymi modelami i danymi**. Najlepiej zacząć od jednego małego, kompletnego assetu, na przykład drzewa, zamiast od razu tworzyć dziesiątki wariantów.

Ten plik jest krótką instrukcją. Pełne informacje znajdziesz w:

- [głównym README](README.md);
- [pełnym workflow twórcy](docs/CREATOR_WORKFLOW.md);
- [indeksie dokumentacji](docs/INDEX.md).

## 1. Uruchom CubeForge

Otwórz:

```text
C:\Users\Lenovo\Desktop\CubeForge\CubeForge.exe
```

Pracuj zawsze w tej samej aplikacji desktopowej. Autozapis z `index.html` otwartego w zwykłej przeglądarce może należeć do innej pamięci lokalnej.

## 2. Zrób pierwsze drzewo

1. Kliknij **Asset Studio**.
2. Kliknij **＋ Nowy model**.
3. W Modelerze kliknij preset **Drzewo**.
4. Zostaw profil **Przyroda · 48×48×96** albo wybierz mniejszy.
5. Przemaluj i zmień bryłę. Sprawdź model w **Podglądzie 3D**.
6. W sekcji **Dodaj model do gry** ustaw:
   - nazwę, na przykład `Bursztynowe drzewo`;
   - ID, na przykład `drzewo_bursztynowe_01`;
   - kategorię **Drzewo**.
7. Kliknij **＋ Dodaj do biblioteki świata**.
8. Kliknij **Zapisz JSON**, żeby pobrać edytowalną kopię `drzewo_bursztynowe_01.cubeforge.json`.
9. Wróć przez **← CubeForge** i sprawdź kartę w **Asset Studio**.
10. Jeżeli drzewo ma należeć do biomu, otwórz **Biomy** i wpisz w polu **Modele roślin**:

    ```text
    cubeforge://models/drzewo_bursztynowe_01
    ```

## 3. Walidacja i eksport

1. Otwórz zakładkę **Walidacja**.
2. Usuń nowe błędy.
3. Wybierz **Historia → Eksportuj bieżący projekt**, żeby zachować kopię.
4. Kliknij **Eksport do Godota**.
5. Znajdź pobrany `cubeforge_game_data.json`.

## Animowanie postaci i drzew

Po opublikowaniu modelu otwórz **Animation Studio**. Utwórz zestaw, przypisz model i wybierz profil `humanoid`, `creature` albo `environment`. Presety tworzą początkowe klipy `idle`, `walk`, `run`, `jump`, `roll`, `attack`, `hurt`, `death` oraz `tree_sway`; potem poprawiasz je część po części na osi czasu.

Zapis klipu automatycznie trafia do tego samego projektu i eksportu `cubeforge_game_data.json`. Szczegółowa instrukcja, nazwy części i przykład Godota: [Animation Studio](docs/ANIMATION_STUDIO.md).

## 4. Synchronizacja z aktualnym repo

Otwórz PowerShell w katalogu repozytorium i uruchom:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\sync_game_data.ps1 -Source "$env:USERPROFILE\Downloads\cubeforge_game_data.json"
```

Jeżeli plik został pobrany gdzie indziej, podaj jego prawdziwą ścieżkę. Bez `-Source` skrypt pokaże okno wyboru pliku.

## 5. Testy

Po każdej synchronizacji uruchom szybki zestaw:

```powershell
.\scripts\test_game.cmd Quick
```

Przed zakończeniem większej zmiany:

```powershell
.\scripts\test_game.cmd Full
```

Pełna bramka wydania:

```powershell
.\scripts\test_game.cmd All
```

Dostępne tryby to `Quick`, `Full`, `Visual`, `Benchmark` i `All`. Pełny opis znajduje się w [workflow twórcy](docs/CREATOR_WORKFLOW.md#faktycznie-dostępne-komendy-testowe).

Uruchomienie Mythbounds z aktualnego repo:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_game.ps1
```

## Drzewo wdrożone w świecie

Purriańska Łąka od wersji 0.32 odczytuje `cubeforge://models/drzewo_bazowe` przez `KostkaDB`, buduje zoptymalizowany mesh i instancjonuje go przez MultiMesh. Opublikowanie kolejnego drzewa nadal wymaga wskazania jego referencji w `biomes.tree_models` i synchronizacji eksportu, ale pierwszy produkcyjny konsument runtime już działa.

Dlatego rozróżniaj dwa statusy:

- **opublikowany w bibliotece** — karta istnieje w Asset Studio i trafia do eksportu JSON;
- **wdrożony w świecie** — konkretny system Godota tworzy model, a test i kontrola wizualna to potwierdzają. `drzewo_bazowe` ma właśnie ten status.

## Co robić dalej

Najpierw ukończ jedno drzewo razem z eksportem i testem. Potem użyj tego samego workflow dla skały, rośliny, broni albo kompletnego modelu postaci. Nie twórz jeszcze 20 wariantów jednego typu, dopóki pierwszy wariant nie przejdzie pełnej drogi do Godota.
