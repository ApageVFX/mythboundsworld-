# Mythbounds 0.32 — autorskie drzewo CubeForge

## Wynik

Model **Drzewo — baza** utworzony przez użytkownika w CubeForge jest wdrożony w Purriańskiej Łące. Runtime nie używa już dla tego biomu placeholdera z pnia i korony. Drzewa są duże, obracane losowo i współdzielą jeden zoptymalizowany mesh.

![Drzewa CubeForge w Purriańskiej Łące](screenshots/0.32/mythbounds_tree_asset_032.png)

## Asset i skala

- ID: `drzewo_bazowe`.
- Referencja: `cubeforge://models/drzewo_bazowe`.
- Kategoria: `tree`.
- Źródło: autosave Modelera CubeForge odzyskany z lokalnego profilu aplikacji.
- Voxele: 17 195.
- Kolory: 4.
- Rozmiar bazowy: 3,12 × 4,32 × 3,12 m.
- Skala instancji: 1,35–1,70.
- Docelowa wysokość: około 5,8–7,3 m.

## Łączenie voxeli

Importer `scripts/import_model_asset.mjs` zachowuje źródłową listę voxeli, a dodatkowo przygotowuje 2 347 prostokątów `greedy_quads`. Sąsiednie widoczne powierzchnie tego samego koloru są łączone, a całkowicie ukryte ściany nie są emitowane. Godot buduje z nich 14 082 wierzchołki w czterech powierzchniach materiałowych i cache’uje wynikowy mesh.

Oznacza to redukcję około 97,7% względem maksymalnych 103 170 pojedynczych ścian voxeli bez zmiany zewnętrznego kształtu drzewa.

## Runtime

- `purrian_meadow.tree_models` wskazuje autorski asset.
- `CubeForgeChunkWorld` ładuje model przez bazę danych.
- Jeden `ArrayMesh` jest współdzielony przez MultiMesh we wszystkich szczegółowych chunkach.
- Każda instancja dostaje deterministyczny obrót i skalę.
- Podstawa mesha jest osadzana na wysokości terenu.
- Nieprawidłowa lub brakująca referencja nadal uruchamia lekki proceduralny fallback.

## QA

- Pełna regresja headless: 58/58.
- Dedykowany test drzewa: 11/11.
- Test wizualny horyzontu: zaliczony na Intel UHD 620.
- Benchmark/soak: 5/5.
- Budowa mesha w teście: 26–52 ms.
- Świat: średnio 132,0 FPS.
- Dungeon: średnio 133,3 FPS.
- Equipment Menu: średnio 134,7 FPS.
- First Hearth: średnio 128,7 FPS.

Pojedyncze minimalne próbki FPS podczas inicjalizacji mogą obejmować jednorazowy upload zasobów; średnie, soak i wszystkie obowiązujące progi testowe zostały zaliczone.

## Pliki dla twórcy

- `examples/models/drzewo_bazowe.cubeforge-model.json` — odzyskany samodzielny model.
- `godot/game/data/cubeforge_game_data.json` — dane runtime z osadzonym modelem.
- `scripts/import_model_asset.mjs` — powtarzalny importer modelu/autosave do danych gry.
- `godot/game/tests/world_tree_asset_test.gd` — kontrakt regresyjny.

Kolejny logiczny krok to lista kilku referencji drzew z wagami zależnymi od biomu, a następnie ten sam pipeline dla skał i roślin.
