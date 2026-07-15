# Raport wydania CubeForge 0.17

Data: 2026-07-14

## Wynik

Wersja 0.17 jest grywalnym rozszerzeniem 0.16. Płaski obszar został zastąpiony lekkim terenem schodkowym. Gracz może znaleźć cztery rodzaje zasobów, zebrać je klawiszem `E`, otrzymać przedmioty i rozwijać jedną z sześciu profesji wspólnych dla wszystkich klas. Stan przeżywa zapis i wczytanie.

## Weryfikacja

- teren: 33 307 kontroli deterministyczności, ciągłości szwów, zakresu i budżetu;
- profesje: 34/34 kontroli XP, awansów, progów, skill checków, craftingu i importu;
- zasoby: 51/51 kontroli dystansu, wymagań, łupu, wyczerpania, respawnu i zapisu;
- pełny smoke oraz stare testy chunków, NPC, przeciwników, zdolności i questów — zaliczone;
- soak: 310 węzłów przy limicie 450;
- benchmark Intel UHD 620: średnio 60 FPS, minimum 60 FPS, 360 klatek.

## Następny priorytet

Następny wycinek powinien udostępnić crafting z poziomu gry: stół alchemiczny, kowadło i zestaw pierwszej pomocy, ekran receptur z filtrem „mogę wykonać”, animację wytwarzania oraz pierwsze przedmioty powstające wyłącznie z zasobów zebranych w świecie.
