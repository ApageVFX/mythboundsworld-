# Mythbounds Main Menu 0.38

## Zakres

Gra uruchamia się teraz w angielskim menu głównym z lekkim, obracającym się tłem voxelowym. Interfejs jest przygotowany dla bazowej rozdzielczości 1280×720 i renderera Compatibility na Intel UHD 620.

## Dostępne akcje

- **Continue** — wczytuje istniejący zapis; przycisk jest wyłączony, gdy zapis nie istnieje.
- **New Journey** — czyści stan bieżącej postaci i rozpoczyna nową grę.
- **Co-op** — uruchamia świat i od razu otwiera panel Host / Join by IP.
- **Testing Grounds** — startuje izolowaną wersję testową.
- **Playground** — startuje świat z narzędziami deweloperskimi F1.
- **Settings** — Master Volume, Windowed/Fullscreen i VSync.
- **Quit** — zapisuje ustawienia i zamyka grę.

Ustawienia są zapisywane w `user://mythbounds_settings.cfg`. Istniejące zapisy postaci zachowują dotychczasowy katalog użytkownika.

## Uruchamianie

W paczce Windows uruchom `START_MYTHBOUNDS.cmd` albo `Mythbounds.exe`. Skróty `HOST_COOP.cmd`, `JOIN_COOP.cmd`, `TEST_BUILD.cmd` i `PLAYGROUND.cmd` nadal omijają menu i uruchamiają odpowiedni tryb bezpośrednio.

## Kontrakt techniczny

- scena startowa: `res://scenes/main_menu.tscn`;
- kontroler: `res://scripts/main_menu.gd`;
- scena gry: `res://scenes/main.tscn`;
- wybrany tryb jest przekazywany przez metadane roota `mythbounds_launch_mode`;
- argumenty `--coop-host`, `--coop-join=`, `--test-build`, `--playground` i narzędzia capture zachowują automatyczny start.

## Testy

- `main_menu_test.gd`: 12/12 kontroli funkcjonalnych;
- `main_menu_visual_test.gd`: scena, zapis zrzutu i granice 1280×720;
- pełna macierz Godota po zmianie: 66/66.
