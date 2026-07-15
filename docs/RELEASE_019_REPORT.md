# Raport wydania CubeForge 0.19

Data: 2026-07-14

Wersja: 0.19.0

## Wynik

Wersja 0.19 dodaje drugą grywalną klasę: Shamana. Gracz może w dowolnej chwili otworzyć klawiszem `C` modal ścieżki bohatera, wybrać Warriora albo Shamana oraz jedną z dwóch zgodnych specjalizacji. Potwierdzenie atomowo zapisuje build, przebudowuje statystyki, broń, kontroler zdolności, HUD i wygląd postaci, a anulowanie wraca do gry bez zmiany stanu.

Shaman posiada trzy aktywne sloty zależne od specjalizacji:

- Pocisk ducha — atak dystansowy;
- Totem odnowy — leczenie obszarowe;
- Echo przodków dla Przywoływacza Duchów albo Łańcuch błyskawic dla Tkacza Burz.

Interfejs dynamicznie pokazuje klasę, specjalizację, trzy aktualne zdolności oraz właściwy zasób. Lekkie voxelowe VFX pocisku, totemu, echa i błyskawicy zostały zaprojektowane pod renderer Compatibility i Intel UHD 620. Model postaci przełącza widoczność miecza i kostura zgodnie z klasą.

## Progresja, wyposażenie i zapis

- Kostur początkującego jest prawdziwą bronią Shamana i rozwija biegłość `kostury`.
- Receptura `Kostur z gałęzi` działa od poziomu 1 przy warsztacie i wymaga 4 gałęzi oraz 2 srebrników łąkowych.
- Warrior zachowuje staminę, miecze i dotychczasowy zestaw zdolności.
- Shaman używa Ducha i posiada osobny profil statystyk oraz dwie specjalizacje.
- Save został podniesiony do wersji 4 i jawnie przechowuje klasę oraz specjalizację.
- Migracja zapisów v1–v3 zachowuje poziom, XP, złoto, ekwipunek, questy, profesje, świat i pozycję. Starsza specjalizacja Shamana pozwala bezpiecznie wywnioskować klasę; nieprawidłowa para wraca do poprawnego buildu domyślnego.
- Szybkie wczytanie F9 przebudowuje aktywny kontroler klasy, HUD i wyposażenie postaci.

## Weryfikacja funkcjonalna

Macierz wydania obejmuje 20 zestawów runtime/visual. Składa się z 19 automatycznych przebiegów headless oraz jednego audytu wizualnego wykonanego w dwóch scenach: panelu craftingu i grywalnego Shamana.

Najważniejsze wyniki:

- runtime klasy gracza — 31 kontroli;
- kontroler Shamana — 49 kontroli;
- integracja modalu, pauzy, craftingu, zapisu i F9 — 17 kontroli;
- osobne testy stanu klasy, migracji save v4 i menu wyboru — zaliczone;
- regresja Warriora, smoke, questów, profesji, zbierania, craftingu, terenu i streamingu — zaliczona;
- audyt wizualny craftingu i Shamana — zaliczony;
- soak — 419 węzłów przy limicie 450;
- parser projektu Godot — bez błędów.

Test integracyjny potwierdza, że modal nie otwiera się podczas craftingu ani istniejącej pauzy, zawsze poprawnie oddaje kursor, nie pozostawia dwóch kontrolerów klasy i po F9 odtwarza klasę zapisaną na dysku.

## Benchmark sprzętowy

Sprzęt i konfiguracja docelowa:

- Intel Core i5-8365U;
- Intel UHD Graphics 620;
- OpenGL Compatibility;
- 419 węzłów sceny;
- próbka 360 klatek.

Wynik:

- średnio 59,5 FPS;
- minimum 57,0 FPS;
- limit 30 FPS zachowany z dużym zapasem mimo drugiej klasy, dynamicznego HUD-u i nowych VFX.

## Centrum desktopowe

Parser JavaScript przechodzi bez błędów. Pełna regresja gotowej aplikacji desktopowej zakończyła się wynikiem 128/128 kontroli na 24 zakładkach. Serwer zasobów odpowiedział HTTP 200, tytuł okna był prawidłowy, a test nie wykrył błędów strony, konsoli, żądań ani odpowiedzi HTTP.

## Znane ograniczenia

- obrażenia, leczenie, koszty zasobów i cooldowny obu klas wymagają jeszcze wspólnego balansu w dłuższej sesji;
- Shaman ma kompletny grywalny zestaw prototypowy, lecz VFX i animacje kostura pozostają celowo lekkie;
- specjalizacje są dostępne wcześniej niż docelowy próg progresji i wymagają decyzji balansowej przed demem;
- świat nadal nie zawiera pełnego dungeonu ani bossa zamykającego dłuższą pętlę eksploracji.

## Następny priorytet

Najbliższa iteracja powinna wybrać jeden z dwóch wąskich celów: balans Warriora i Shamana na wspólnej arenie albo pierwszy dungeon zakończony bossem. Balans zmniejszy ryzyko dalszego rozjazdu klas, natomiast dungeon najszybciej rozszerzy obecną pętlę eksploracji, walki, lootu i craftingu.
