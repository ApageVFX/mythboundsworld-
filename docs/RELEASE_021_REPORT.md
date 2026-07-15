# Raport wydania CubeForge 0.21

Data: 2026-07-14
Wersja: 0.21.0
Nazwa wycinka: Dziedzictwo Strażnika

## Wynik implementacji

Pętla wyposażenia jest ukończona i przeszła pełną bramkę wydania: boss, czwarty quest Miry, materiały, Kowalstwo, receptura, amulet, sloty, statystyki, HUD i migracje tworzą jeden przepływ. Testy Godota, benchmarki i gotowa aplikacja desktopowa są zielone.

## Zakres dostarczony

- nazwa właściwej gry: **Mythbounds**, przy zachowaniu CubeForge jako nazwy narzędzi i kompatybilnego katalogu zapisów;
- czwarty quest `mira_straznik_gaju` prowadzący do Pradawnego Strażnika;
- retroaktywne zaliczenie aktywnego celu na podstawie zapisanej historii bossa;
- nagroda: 220 XP, 55 monet, 2 rudy złota i 4 materiały lniane;
- komplet 3 rud i 6 lnu po uwzględnieniu poprzednich zadań Miry;
- receptura Kowalstwa 1 przy kowadle, zużywająca rdzeń i materiały;
- `amulet_straznika_gaju` z voxelowym modelem i statystykami;
- 10 trwałych slotów wyposażenia;
- auto-equip pustego slotu oraz cykl amuletów pod `V`;
- runtime zdrowia, ruchu, mocy klasy, pancerza, Versatility i regeneracji;
- rozszerzony HUD plecaka;
- save v6 i quest save v2;
- migracja `armor` → `chest`, broni starego Shamana i ukończonego łańcucha trzech zadań;
- atomowe oddanie questa i brak powielenia nagrody;
- dane: 14 przedmiotów i 6 receptur.

## QA Godota

- macierz headless: 26 zestawów;
- pełny powtórny przebieg headless: **26/26 ZALICZONE**;
- testy wizualne: 4 zestawy — zaliczone;
- dedykowany equipment runtime: 23 kontrole, w tym niezależne przełączanie `ring_1` i `ring_2`;
- benchmark bazowy: średnio/minimum 60 FPS, 447 węzłów, 360 klatek;
- benchmark z aktywnym bossem: średnio/minimum 60 FPS, 448 węzłów, 360 klatek;
- sprzęt: Intel UHD 620, OpenGL Compatibility.

## Bramka desktopowa

**STATUS: ZALICZONA.**

- host aplikacji: HTTP 200 na porcie 59321;
- centrum: 24/24 zakładki renderują aktywny tytuł i stabilny układ;
- modeler: płótna 2D/3D, narzędzia kształtów i malowania 3D są dostępne, wysokość strony pozostaje równa viewportowi;
- warstwy: kliknięcie wybiera istniejącą warstwę, a kółko przełącza wyłącznie między dwiema istniejącymi warstwami bez tworzenia kolejnej;
- błędy konsoli: 0;
- proces po teście został poprawnie zamknięty, a port przestał odpowiadać;
- EXE: 1 926 656 bajtów, SHA-256 `5B0EF4C27B8B469CA1FCF27F5FA1EEC0A8FC89E5F4B47B21A28ED921B4A2C567`.

## Zgodność zapisów

Save v6 normalizuje nowe sloty i zachowuje starszy pancerz w `chest`. Dla zapisów sprzed v6 dobiera klasową broń: posiadany kostur starego Shamana staje się aktywny. Quest save v2 otwiera czwarte zadanie po ukończonym starym łańcuchu, a zapisane zwycięstwo nad bossem retroaktywnie kończy aktywny cel dokładnie raz.

## Ryzyka pozostające

- statystyki amuletu wymagają porównania TTK obu klas;
- lekki HUD tekstowy nie zastępuje interaktywnego ekranu slotów;
- pozostałe sloty potrzebują kontrolowanego lootu i czytelnego porównywania przedmiotów.

## Następny priorytet

1. Porównać TTK Warriora i Shamana z amuletem oraz bez niego.
2. Zbudować interaktywny ekran pełnego wyposażenia.
3. Dodać loot dla kolejnych slotów z użyciem wspólnego pipeline statystyk.
