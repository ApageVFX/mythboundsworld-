# Kostka Forge

Lekki, lokalny zestaw narzędzi do tworzenia voxelowej gry action RPG w Godot 4. Nie wymaga instalacji ani serwera — centrum projektu i edytor modeli otwierają się w przeglądarce.

## Uruchomienie

1. Otwórz `index.html` w Edge albo Chrome.
2. Na ekranie Centrum wybierz „Projekt przykładowy”.
3. Twórz dane w edytorach po lewej stronie.
4. Użyj „Walidacja”, a następnie „Eksport do Godota”.

Edytor modeli znajduje się w `tools/model-editor/index.html`. Eksportuje parę `model.obj` + `model.mtl` oraz edytowalny plik JSON.

## Co zawiera zestaw

- edytor modeli voxelowych z podglądem 3D i pędzlem malowania istniejących voxeli;
- pięć przykładowych ras z wariantami male/female i unikalnymi pasywkami;
- klasy, specjalizacje, niewielkie drzewka talentów i generator postaci;
- edytory ras, traitów, umiejętności i zestawów animacji;
- edytory przedmiotów, stworzeń, biomów, tabel łupów, receptur i questów;
- ustawienia świata dobrane do słabszego sprzętu;
- walidację ID i odwołań pomiędzy elementami;
- generator kontekstu/promptu do dalszej pracy z AI;
- import i eksport całego projektu JSON;
- addon Godot z loaderem danych, naliczaniem traitów i losowaniem łupów.

## Integracja z Godot 4

1. Skopiuj katalog `godot/addons/kostka_forge` do `addons/kostka_forge` w projekcie Godot.
2. W Godot włącz plugin **Kostka Forge Data Bridge** w ustawieniach projektu.
3. Utwórz folder `data` w projekcie Godot.
4. Wyeksportowany plik nazwij `kostka_forge_game_data.json` i umieść w `data`.
5. Dane będą dostępne przez autoload `KostkaDB`, np. `KostkaDB.get_entry("races", "czlowiek")`.

Gotową konfigurację postaci można policzyć przez `KostkaDB.build_character("elf", "female", "mage", "mage_pyromancer", 20)`.

Modele OBJ i MTL trzymaj razem w tym samym folderze, np. `models/human.obj` i `models/human.mtl`.

## Repozytorium

Ten katalog jest lokalnym repozytorium Git na gałęzi `main`. Nie ma skonfigurowanego zdalnego repozytorium i nic nie jest publikowane w internecie.
