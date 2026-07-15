# CubeForge 0.18 — Warsztat Polowy

Wersja 0.18 zamyka pierwszą pełną pętlę rzemiosła dostępną bez narzędzi deweloperskich. Gracz zbiera materiał w świecie, odnajduje właściwe stanowisko, wybiera recepturę i ilość, a gotowy przedmiot trafia do wspólnego plecaka. System zachowuje lekki profil renderowania i nie wiąże logiki profesji z konkretnym interfejsem.

## Stanowiska 3D

W obozie znajdują się cztery voxelowe stanowiska:

| ID | Rola | Przykładowy wynik |
|---|---|---|
| `alchemy_table` | alchemia | mikstura leczenia |
| `anvil_forge` | kowalstwo | wyposażenie metalowe |
| `first_aid_kit` | pierwsza pomoc | bandaż |
| `campfire_workbench` | proste rzemiosło polowe | drewniany miecz |

Każde stanowisko określa obsługiwane profesje, tag stacji i opcjonalny zestaw receptur. Model, etykieta interakcji i promień działania należą do stanowiska, natomiast sprawdzanie kosztów oraz właściwa transakcja pozostają w `ProfessionSystem`.

Naciśnięcie `E` w pobliżu stanowiska otwiera menu. Gdy w zasięgu znajduje się również zasób zbieracki, obsługiwana jest bliższa interakcja.

## Menu receptur

Jedno wspólne menu filtruje wpisy według:

- bieżącego stanowiska;
- obsługiwanej profesji;
- poziomu profesji gracza;
- posiadanych składników;
- wybranej liczby wykonywanych sztuk.

Lista może pokazać również zablokowaną recepturę wraz z powodem, zamiast usuwać ją bez wyjaśnienia. Szczegóły zawierają wynik, koszt partii i wymagania. Przycisk wykonania pozostaje nieaktywny, jeśli transakcja nie jest gotowa.

Menu działa myszą i klawiaturą. Gracz może wybrać recepturę, ustawić ilość, zatwierdzić Enterem i zamknąć widok klawiszem Esc. Panel ma 1080×620 px i mieści się w bazowym oknie 1280×720.

## Pierwsze pętle materiałów

Wersja udostępnia trzy czytelne przepływy:

1. zebranie gałęzi → `campfire_workbench` → drewniany miecz;
2. zdobycie materiału lnianego → `first_aid_kit` → bandaż;
3. zebranie ziół i zdobycie fiolki → `alchemy_table` → mikstura leczenia.

Koszt dla wybranej ilości jest sprawdzany przed modyfikacją plecaka. Dopiero kompletna, poprawna partia odejmuje wszystkie składniki, dodaje wynik oraz przyznaje XP profesji. Niepełna transakcja nie może pozostawić częściowo zużytych materiałów.

## Użycie wytworzonych przedmiotów

Bandaż przywraca 35 HP. Szybka interakcja poza zasięgiem NPC, zasobu lub stanowiska najpierw próbuje użyć dostępnego przedmiotu leczącego. Dopiero gdy leczenie nie jest potrzebne lub możliwe, próbuje wyposażyć broń. Chroni to gracza przed przypadkowym przełączeniem wyposażenia w sytuacji, w której oczekuje szybkiego leczenia.

## Respawn podczas czasu offline

Stan punktów zbierania ma format v2 i przechowuje timestamp zapisu. Podczas wczytywania dodatni czas spędzony poza grą skraca pozostały respawn każdego wyczerpanego zasobu.

Zasady bezpieczeństwa:

- maksymalnie zaliczane jest 30 dni czasu offline;
- ujemna różnica po cofnięciu zegara jest traktowana jako 0 sekund;
- starszy zapis bez timestampu nie otrzymuje sztucznego czasu offline;
- po migracji identyfikatory, liczniki i czasy nadal są sanitizowane;
- zasób, którego licznik dojdzie do zera, wraca w zwykłym stanie aktywnym.

## Architektura

Przepływ odpowiedzialności:

1. stanowisko wykrywa interakcję i przekazuje swój opis;
2. menu zbiera i prezentuje zgodne receptury;
3. `ProfessionSystem` wykonuje pełny check ilości i transakcyjną zmianę ekwipunku;
4. kontroler gry odświeża plecak, komunikat oraz menu;
5. zapis przechowuje progresję profesji i wersjonowany stan zasobów.

UI nie odejmuje składników, a wizual stanowiska nie zna zawartości plecaka. Dzięki temu receptury można testować headless, a kolejne stanowiska dodawać bez kopiowania logiki ekonomii.

## Budżet i weryfikacja

- 13 zestawów testów — zaliczone;
- centrum desktopowe — 128/128;
- teren — 33 307 kontroli;
- zasoby — 51 kontroli;
- stanowiska, menu i crafting — 49 kontroli;
- respawn offline — 14 kontroli;
- soak — 369 węzłów przez 450 klatek;
- benchmark Intel UHD 620, OpenGL Compatibility — średnio 60,1 FPS, minimum 58,0 FPS przy 369 węzłach i 360 klatkach.

## Następny krok

Najpierw należy krótko zbalansować koszty receptur, liczbę materiałów, czasy zbierania i siłę leczenia. Potem kolejna iteracja powinna wybrać jeden cel: grywalnego Shamana jako drugą klasę testową albo pierwszy dungeon z bossem biomu.
