# Changelog

## 0.10.0 — 2026-07-13

- Dodano kategorię Modelera **Postać / element wyglądu** z wyborem rasy, ciała, twarzy, fryzury, male/female, body type 1/2 i wariantu 1–20.
- Biblioteka rezerwuje 220 lekkich slotów: 20 ciał, 100 twarzy i 100 fryzur dla pięciu ras.
- Generator postaci pozwala wybrać części i zapisać ich kombinację jako gotowy rekord `character_looks`.
- Publikowanie elementu postaci nie tworzy już przypadkowego wpisu w przedmiotach.
- Addon Godota potrafi znaleźć część wyglądu i złożyć ciało, twarz oraz fryzurę w jeden `Node3D`.
- Tracker Excel otrzymał arkusz **Wyglądy** i zadania produkcyjne dla całej biblioteki.

## 0.9.1 — 2026-07-13

- Kółko myszy nad siatką przeskakuje teraz wyłącznie między istniejącymi warstwami.
- Przyciski Wyżej/Niżej oraz PageUp/PageDown korzystają z tej samej nawigacji i pomijają puste wysokości.
- Nawigacja nie tworzy nowych warstw; pustą wysokość można nadal świadomie wybrać suwakiem.

## 0.9.0 — 2026-07-13

- Dodano narzędzie Kształty dostępne także skrótem `6`.
- Dostępne są linia, obrys i wypełnienie prostokąta, obrys i wypełnienie kwadratu oraz obrys i wypełnienie koła.
- Podczas przeciągania siatka pokazuje półprzezroczysty podgląd kształtu przed zapisaniem.
- Lewy przycisk dodaje kształt, a prawy usuwa go z warstwy.
- Cały kształt jest pojedynczą operacją undo/redo i respektuje symetrię X/Z.

## 0.8.0 — 2026-07-13

- Przewijanie wysokości nie dodaje nawet tymczasowego wiersza do listy warstw.
- Pusta wysokość jest oznaczona jako podgląd i staje się warstwą dopiero po narysowaniu voxela.
- Dodano malowanie bezpośrednio w podglądzie 3D z dokładnym wybieraniem widocznej powierzchni.
- Tryb `Jedna kostka` maluje jeden wskazany voxel.
- Tryb `Cała połączona ścianka` maluje ciągłą, odsłoniętą powierzchnię modelu.
- W trybie malowania kliknięcie maluje, przeciągnięcie obraca, Shift+przeciągnięcie przesuwa, a kółko przybliża.

## 0.7.1 — 2026-07-13

- Naprawiono tworzenie pustej warstwy podczas zwykłego wybierania warstwy z listy.
- Odczyt widoczności, blokady i podglądu niższej warstwy nie modyfikuje już modelu.
- Nowa warstwa jest zapisywana dopiero po dodaniu, duplikowaniu, zmianie jej ustawień albo narysowaniu voxela.

## 0.7.0 — 2026-07-13

- Modeler publikuje gotowy model bezpośrednio jako broń, pancerz, miksturę, materiał, narzędzie lub zwykły przedmiot.
- Modele voxelowe mogą być osadzone w danych projektu pod odwołaniem `cubeforge://models/<id>`.
- Godot potrafi zbudować `ArrayMesh` z osadzonych voxeli i utworzyć `MeshInstance3D` dla przedmiotu.
- Przedmioty użytkowe otrzymały czas użycia, ruch podczas używania, przerwanie obrażeniem, czas efektu, cooldown i opis efektu.
- Projekt przykładowy zawiera miksturę leczenia oraz godzinny eliksir pośpiechu.

## 0.6.0 — 2026-07-13

- Dodano definicje uniwersalnych efektów statystyk oraz edytowalne profile wag dla każdej klasy.
- Strength, Agility, Intellect, Stamina i Spirit działają na wszystkie klasy, niezależnie od głównej statystyki.
- Dodano arkusz statystyk postaci z wyborem klasy, poziomu, wyposażenia i ręczną symulacją wartości.
- Agility zwiększa ruch i unik również magowi; profil klasy steruje wyłącznie wkładem do Mocy klasy.
- Dodano Critical Strike, Haste, Mastery i Versatility jako ratingi zależne od poziomu.
- Dodano typy pancerza cloth, leather, mail i plate oraz listę dozwolonych pancerzy dla klas.
- Przedmioty przechowują komplet statystyk podstawowych i dodatkowych.
- Runtime Godota oblicza statystyki klasy i odrzuca wyposażenie niedozwolonego typu.
- Tracker Excel otrzymał arkusze Statystyki i Profile statystyk oraz rozszerzoną tabelę przedmiotów.

## 0.5.0 — 2026-07-13

- Dodano kreator biegłości rodzajów broni rosnących przez poprawne używanie.
- Dodano profesje dostępne dla wszystkich: górnictwo, wędkarstwo, pierwszą pomoc, alchemię, kowalstwo i krawiectwo.
- Kreator receptur ma wizualne wiersze „przedmiot + ilość” korzystające ze wspólnej bazy przedmiotów.
- Rozbudowano kreator przedmiotów o sloty, stosy, poziomy, biegłość broni i tryb losowych afiksów.
- Dodano kreatory afiksów oraz pul losowych cech z filtrami tagów, poziomu i wagami.
- Dodano podgląd losowania wariantu przedmiotu.
- Runtime Godota potrafi naliczać biegłości, wykonywać crafting atomowo i losować warianty przedmiotów.
- Tracker Excel zawiera nowe arkusze Biegłości, Profesje i Afiksy oraz rozbudowane Przedmioty i Receptury.

## 0.4.3 — 2026-07-13

- Uodporniono wybór warstwy na przebudowy miniatur i różne miejsca kliknięcia w karcie.
- Kliknięcie miniatury, nazwy lub tła karty korzysta teraz z jednego stałego mechanizmu wyboru.
- Aktywna karta ma dodatkową etykietę „AKTYWNA”.
- Karty warstw można wybierać klawiszami `Enter` i `Spacja`.

## 0.4.2 — 2026-07-13

- Naprawiono samoczynne wydłużanie strony i przesuwanie edytora w dół.
- Obszar roboczy jest teraz ograniczony do wysokości okna, a panel warstw przewija się niezależnie.
- Lista i miniatury warstw nie są już przebudowywane przy każdej klatce rysowania i zmianie rozmiaru.
- Poprawiono zachowanie układu w mniejszych oknach.

## 0.4.1 — 2026-07-12

- Warstwy są teraz pokazane jako wizualny stos z miniaturami zawartości.
- Nad siatką dodano duże przełączniki „Niżej” i „Wyżej” oraz nazwę aktywnego plastra.
- „Dodaj nad” wstawia warstwę bezpośrednio nad aktywną; zajęte wyższe warstwy są bezpiecznie przesuwane.
- `Page Up` i `Page Down` przełączają wysokość bez odrywania ręki od narzędzi.

## 0.4.0 — 2026-07-12

- Rozbudowany podgląd 3D: pełna orbita kamery, przesuwanie, zoom i siatka podłoża.
- Dodane rzuty izometryczny, z góry, z przodu i z boku.
- Dodany tryb wyraźnych krawędzi oraz wskaźnik osi XYZ.
- Dodany edytor warstw z nazwami, widocznością, blokadą, duplikowaniem i usuwaniem.
- Format modelu v2 zapisuje metadane warstw i zachowuje zgodność z wcześniejszymi plikami.

## Unreleased

- Rebranding całej warstwy użytkowej z dawnej nazwy na `CubeForge` i `CubeForge Modeler`.
- Nowe nazwy artefaktów: `CubeForge.exe`, `CubeForge_Tracker.xlsx`, `cubeforge_game_data.json` i `model.cubeforge.json`.
- Lekka aplikacja Windows `CubeForge.exe` oparta o Neutralinojs/WebView2.
- Pojedynczy plik wykonywalny z osadzonym centrum i modelerem.
- Pełna dokumentacja projektu i instrukcje dla agentów AI.
- Tracker Excel z dashboardem, roadmapą i tabelami systemów.

## 0.2.0 — Character systems

- 5 ras z wariantami male/female.
- 7 klas.
- 14 specjalizacji.
- 14 małych drzewek talentów.
- Generator postaci i progresja XP.
- Pędzel malowania istniejących voxeli.
- Rozszerzony loader Godota.

## 0.1.0 — Toolkit foundation

- Centrum danych.
- Modeler voxelowy.
- Walidacja i eksport.
- Schemat JSON.
- Pierwsza wersja addonu Godota.
