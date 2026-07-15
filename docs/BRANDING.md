# Nazwy projektu: Mythbounds i CubeForge

## Mythbounds

**Mythbounds** jest nazwą właściwej gry action RPG uruchamianej w Godot. Ta nazwa ma być widoczna w tytule okna gry, materiałach fabularnych, dokumentacji game designu i przyszłych buildach gry.

## CubeForge

**CubeForge** jest nazwą zestawu narzędzi produkcyjnych: centrum danych, edytora voxelowego, formatu `kostka-forge-project`, generatorów, trackera oraz aplikacji `CubeForge.exe`. Nazwy klas technicznych i adresy `cubeforge://` pozostają bez zmian, ponieważ opisują pipeline, a nie świat gry.

## Kompatybilność zapisów

Godot używa tytułu `Mythbounds`, ale ustawienie `application/config/custom_user_dir_name` zachowuje katalog `CubeForge — Vertical Slice`. Dzięki temu istniejący `cubeforge_save.json`, ustawienia i zrzuty testowe pozostają dostępne po zmianie nazwy. Zmiana katalogu zapisów wymaga osobnej migracji.

## Zasada dla kolejnych AI

- pisząc o doświadczeniu gracza, świecie, klasach i wydaniu gry, używaj nazwy **Mythbounds**;
- pisząc o modelerze, centrum danych, schemacie, URI assetów lub EXE narzędziowym, używaj nazwy **CubeForge**;
- historyczne raporty wydań CubeForge mogą zachować dawne tytuły, ale nowe dokumenty powinny jasno rozdzielać obie marki.
