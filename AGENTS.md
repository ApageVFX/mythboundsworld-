# AGENTS.md — trwałe zasady CubeForge

Ten plik jest instrukcją dla Codexa i innych agentów programistycznych pracujących w repozytorium.

## Cel

Budujemy Mythbounds — lekkie, voxelowe action RPG 3D w Godot 4, działające na Intel UHD 620. CubeForge jest nazwą autorskich narzędzi i formatu danych, nie nazwą gry. Priorytetem jest grywalność, czytelna architektura i mały koszt sprzętowy.

## Przed rozpoczęciem pracy

1. Przeczytaj `README.md`.
2. Przeczytaj `AI_CONTEXT.md`.
3. Przeczytaj dokument tematyczny wskazany w `docs/INDEX.md`.
4. Sprawdź `git status` i nie nadpisuj cudzych zmian.
5. Sprawdź `docs/DECISIONS.md`, zanim zmienisz ustaloną architekturę.
6. Ustal, czy zadanie dotyczy narzędzi, danych, Godota, balansu czy dokumentacji.

## Niezmienne założenia

- Silnik: Godot 4.x, standardowy build, GDScript.
- Renderer docelowy: Compatibility.
- Platforma pierwsza: Windows PC.
- Minimalny cel sprzętowy: i5-8365U, 16 GB RAM, Intel UHD 620.
- Rozdzielczość testowa UI: 1366×768.
- Narzędzia przeglądarkowe muszą działać przez `file://` bez serwera i CDN.
- Desktop build używa Neutralinojs i systemowego WebView2; nie migruj do Electrona bez wyraźnej zgody i uzasadnienia rozmiaru.
- Dane gry używają formatu `kostka-forge-project`.
- ID: wyłącznie małe litery, cyfry i podkreślenia.
- Modele: voxelowe, własne, eksport OBJ + MTL.
- Świat: deterministyczny seed, chunki, streaming.
- Drogi: trwały graf wyłącznie między wioskami; kapliczki, studnie, ruiny i dungeony są dzikimi POI poza siecią. Subtelna nawierzchnia, szare obrzeża, możliwe segmenty jaskiń i najwyżej 8 pobliskich dynamicznych świateł latarni.
- Multiplayer: aktywny etap alpha od 0.36; host jest źródłem prawdy, a klient wysyła zamiar, nigdy gotową nagrodę ani wynik walki.
- Inspiracja cudzymi grami nie pozwala kopiować nazw, assetów ani implementacji.

## Architektura danych

Aktualne kolekcje:

- `races`;
- `character_looks`;
- `classes`;
- `stat_definitions`;
- `stat_profiles`;
- `specializations`;
- `talent_trees`;
- `traits`;
- `abilities`;
- `weapon_skills`;
- `professions`;
- `affixes`;
- `affix_pools`;
- `items`;
- `creatures`;
- `biomes`;
- `loot_tables`;
- `recipes`;
- `quests`;
- `animation_sets`.
- `assets.models` zawiera ścieżki zewnętrzne lub osadzone modele voxelowe publikowane przez Modeler.
- `assets.character_parts` zawiera lekkie sloty ciał, twarzy i fryzur; nie duplikuj w nim danych voxelowych.
- `items` obejmuje również mikstury i inne przedmioty użytkowe z czasem użycia oraz czasowym efektem.

Dodając typ lub pole, zaktualizuj równocześnie:

1. formularz w `index.html`;
2. dane startera;
3. walidator referencji;
4. `schemas/project.schema.json`;
5. `godot/addons/kostka_forge/kostka_database.gd` — jeżeli runtime tego wymaga;
6. `docs/DATA_DICTIONARY.md`;
7. tracker Excel i jego generator, jeśli pole ma znaczenie produkcyjne.

## Zasady narzędzi webowych

- Nie dodawaj npm, frameworka ani zewnętrznych skryptów bez wyraźnej potrzeby.
- Zachowuj pojedynczy, przenośny HTML, dopóki rozmiar pozostaje zarządzalny.
- Nie wymagaj localhost.
- LocalStorage jest autozapisem, ale eksport JSON jest kopią przenośną.
- Każda operacja destrukcyjna wymaga potwierdzenia.
- Nowe funkcje muszą działać myszą i mieć czytelną wskazówkę.
- Modeler musi zachować import wcześniejszych plików JSON.
- Aplikacja desktopowa musi osadzać zasoby i działać jako pojedynczy EXE.
- Stały port desktopu `59321` zapewnia trwałość localStorage; zmiana portu wymaga migracji lub jasnego ostrzeżenia.
- Nie zmieniaj osi modelu bez migracji i dokumentacji.

## Zasady Godota

- Preferuj małe sceny i komponenty nad monolityczne skrypty.
- Dane statyczne wczytuje `KostkaDB`; kod gameplayu nie powinien duplikować tabel.
- Używaj typed GDScript tam, gdzie zwiększa bezpieczeństwo.
- Unikaj kosztownych procesów `_process` na każdym obiekcie.
- Stworzenia poza zasięgiem gracza powinny być uśpione.
- Chunki generuj poza głównym przebiegiem klatki albo etapami.
- Unikaj GI, volumetric fog, SSR i ciężkich shaderów w profilu domyślnym.
- Każdy system runtime powinien mieć scenę testową.
- Co-op używa ENet/UDP 7777 i wersjonowanego protokołu. Ruch może być zawodny, ale zmiany świata wymagają hosta, walidacji i niezawodnej lub idempotentnej wiadomości.
- Nie ufaj pozycji, obrażeniom, przedmiotom, XP, goldowi ani postępowi questa przesłanym przez klienta.

## Budżety wydajności MVP

- cel: co najmniej stabilne 30 FPS, preferowane 60 FPS w 1366×768;
- zasięg świata: 4–6 chunków na początek;
- chunk startowy: 16×16×16;
- aktywne stworzenia: 12–20;
- jedna główna lampa kierunkowa;
- ograniczone cienie;
- brak generowania całej mapy jednocześnie;
- atlas/paleta materiałów zamiast setek materiałów;
- pooling pocisków, dropów i efektów po potwierdzeniu potrzeby.

## Testy wymagane przed commitem

Narzędzia:

- kontrola składni JavaScript obu HTML;
- starter tworzy 5 ras, 7 klas, 14 specjalizacji i 14 drzewek;
- walidator startera pokazuje 0 błędów;
- generator postaci ma 5 ras i 7 klas;
- pędzel zmienia kolor istniejącego voxela w JSON;
- eksport tworzy oczekiwane pliki.
- EXE uruchamia centrum i modeler bez błędów runtime;
- zamknięcie aplikacji zwalnia port 59321.

Godot — po instalacji:

- projekt otwiera się bez błędów parsera;
- addon włącza się;
- baza wczytuje JSON;
- `build_character()` zwraca poprawne statystyki;
- testowa scena działa w Compatibility;
- pomiar FPS nie wykazuje oczywistych regresji.

Dokumentacja:

- linki względne działają;
- nazwy kategorii odpowiadają kodowi;
- liczby ras, klas i specjalizacji są aktualne;
- roadmapa nie deklaruje nieistniejących funkcji jako gotowych.

## Git

- Gałąź bazowa: `main`.
- Commity powinny opisywać jeden logiczny rezultat.
- Nie używaj `git reset --hard` ani destrukcyjnego checkoutu.
- Nie publikuj repozytorium ani nie dodawaj remote bez zgody użytkownika.
- Przed commitem: `git diff --check`, testy i `git status`.
- Duże binaria dodawaj tylko świadomie. Tracker XLSX jest akceptowalny; generowane buildy gry nie są.

## Jak przekazywać pracę kolejnemu AI

Zaktualizuj:

- `CHANGELOG.md`;
- bieżący etap w `docs/ROADMAP.md`;
- decyzje w `docs/DECISIONS.md`, jeżeli podjęto trwałą decyzję;
- sekcję aktualnego stanu w `AI_CONTEXT.md`;
- tracker Excel, jeśli zmienił się status produkcyjny.

W podsumowaniu podaj:

- co faktycznie działa;
- czego nie testowano;
- znane ograniczenia;
- zmienione pliki;
- commit;
- najbezpieczniejszy kolejny krok.
