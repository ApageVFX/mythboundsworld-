# Raport wydania CubeForge 0.16 — Otwarty Szlak

Data: 2026-07-14

## Wynik

Wersja 0.16 rozszerza pojedynczą arenę do lekkiego świata z pięcioma strumieniowanymi chunkami. Gracz spotyka Zwiadowczynię Mirę, przyjmuje i oddaje trzy kolejne zadania, walczy z Leśnymi Slime'ami i Kamiennymi Żukami oraz odkrywa Stare Sanktuarium. Postęp zadań i odkryte miejsca są zapisywane.

## Zawartość

- deterministyczny świat z seedem `70421` i limitem dziewięciu chunków;
- dekoracje świata zgrupowane w lokalne `MultiMesh`;
- proceduralne materiały voxelowe 8/16 px z filtrem nearest;
- Purrianka Mira z dialogiem i stanami znacznika zadania;
- trzy questy: walka, zbieranie i eksploracja;
- Kamienny Żuk z sygnalizowaną szarżą, rudą w łupie i przyjaznym modelem voxelowym;
- HUD pokazujący dialog, aktywne zadanie, seed i statystyki świata;
- tracker Excel uzupełniony o NPC, stworzenie, loot, zadania, modele i następne etapy roadmapy;
- lokalny Godot MCP przypięty do konkretnego commita i skonfigurowany jako narzędzie deweloperskie Codexa.

## Weryfikacja

- Centrum CubeForge: 128/128 kontroli end-to-end, 24/24 zakładki;
- błędy strony, konsoli, żądań i odpowiedzi HTTP: 0;
- dodatkowe regresje: assety postaci, profile HD, publikacja modeli, łączenie danych, warstwy, scroll, kształty, zaznaczenie, malowanie 3D i zapis po restarcie — zaliczone;
- Godot: smoke, chunki, NPC/questy, Kamienny Żuk/materiały, zdolności Warriora, stary quest i test długiego działania — zaliczone;
- test długiego działania: 289 węzłów przy limicie 450;
- benchmark Intel UHD 620: średnio 57,2 FPS, minimum 43 FPS, 360 klatek pomiaru;
- tracker: 19 zakładek, skan błędów formuł bez trafień i kontrola wizualna wszystkich arkuszy.

## Budżet sprzętowy

Aktualny wycinek spełnia cel minimum 30 FPS na Intel UHD 620. Kolejne elementy świata powinny nadal korzystać z ładowania chunków, ograniczonej liczby materiałów oraz instancjonowania dekoracji. Duże profile modelera są przestrzenią roboczą, a nie budżetem do pełnego wypełnienia voxelami.

## Następna kolejność prac

1. Stopniowany teren z `FastNoiseLite`, brzegami chunków i kilkoma wariantami wysokości.
2. Pierwsze węzły profesji: górnictwo, zielarstwo i fishing dostępne dla wszystkich klas.
3. Zbieranie surowców w świecie i podpięcie ich do istniejących receptur.
4. Pierwszy obóz z punktami profesji oraz drugim łańcuchem zadań.
5. Podstawowa generacja wyposażenia z bezpiecznymi prefiksami i widocznymi modułami pancerza na Purrianinie.

Pełny kontynent, sieć i rozbudowana ekonomia pozostają poza zakresem 0.16; będą dodawane dopiero po pomiarach następnego wycinka.
