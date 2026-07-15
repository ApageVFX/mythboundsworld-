# Raport wydania 0.26 — obozowanie, czas świata i quest data

## Wynik

Wydanie 0.26 zamyka pierwszy grywalny fragment pętli `wioska → zbieranie → obóz → odpoczynek`. Mythbounds otrzymało luźny kamień i drewno strumieniowane razem z chunkami, trzy ustawiane obiekty obozowe, zegar świata, sen przyspieszający czas `5×` oraz angielskie menu wszystkich sześciu profesji. CubeForge otrzymał dane obozowania i stabilne połączenia łańcuchów zadań między NPC.

## Dostarczone elementy

- `loose_stone` i `firewood` pojawiają się deterministycznie, mają trwały stan i nie tworzą nieograniczonej liczby węzłów;
- `Campfire`, `Travel Bedroll` i `Trail Tent` mają koszt, zielony/czerwony podgląd ustawienia, walidację terenu, zapis i ponowne wczytanie;
- ognisko otwiera istniejący crafting terenowy;
- śpiwór i namiot pozwalają odpocząć po zmroku, przyspieszają czas `5×`, leczą i kończą odpoczynek o 06:00;
- zegar świata rozróżnia dawn/day/dusk/night i steruje światłem sceny;
- Adventure Menu pod `P` pokazuje Mining, Herbalism, Fishing, First Aid, Alchemy i Blacksmithing;
- First Hearth ma pięciu lekkich mieszkańców, w tym Mirę jako jawnego givera i odbiorcę questów;
- rekord questa obsługuje `giver_npc_id`, `turn_in_npc_id`, `prerequisite_quest_id`, `reward_gold` i `next_quest`;
- GameState save v8 przechowuje `world_time` oraz `placed_camps` i bezpiecznie migruje starsze zapisy.

## QA

| Zakres | Wynik |
|---|---:|
| Testy funkcjonalne headless | 47/47 |
| Testy wizualne | 8/8 |
| Benchmarki + soak | 5/5 |
| Typy danych CubeForge | 23 |
| Elementy danych | 213 |
| Przedmioty / receptury / obiekty obozu | 26 / 13 / 3 |
| Questy / NPC First Hearth | 5 / 5 |

Poprawione oczekiwania testowe obejmują save v8, piątego mieszkańca First Hearth oraz jawny budżet puli luźnych zasobów. Żaden błąd funkcjonalny nie pozostał ukryty przez podniesienie budżetu: progi nadal wymagają co najmniej 30 FPS i ograniczonej liczby węzłów.

## Benchmark lokalny

Pomiary uruchomiono w Godot 4.7 przez renderer zgodny z docelowym Intel UHD 620. Headless nie odzwierciedla dokładnie kosztu GPU, dlatego bramką pozostaje również zestaw prawdziwych testów graficznych.

| Scenariusz | Średni FPS | Węzły | Dodatkowy warunek |
|---|---:|---:|---|
| Świat bazowy | 133,8 | 525 | 5 aktywnych chunków |
| Aktywny dungeon | 134,6 | 526 | boss aktywny |
| Equipment Menu | 134,6 | 659 | 76 węzłów podglądu |
| First Hearth | 130,7 | 581 | 5 mieszkańców |
| Soak | — | 525 | brak wycieku i niechcianej wioski |

## Galeria ważnych elementów

### CubeForge — modeler HD Purrian

![Modeler voxelowy z modelem Purrian HD](screenshots/0.26/cubeforge_modeler_purrian.png)

### CubeForge — dane obozowania

![Dane Campfire, Travel Bedroll i Trail Tent](screenshots/0.26/cubeforge_camping_data.png)

### CubeForge — manager questów

![Łańcuch Green Menace z giverem i odbiorcą Mira](screenshots/0.26/cubeforge_quest_manager.png)

### CubeForge — kreator receptur

![Receptura Campfire Kit](screenshots/0.26/cubeforge_recipe_creator.png)

### Mythbounds — menu profesji

![Angielskie Adventure Menu z sześcioma profesjami](screenshots/0.26/mythbounds_professions.png)

### Mythbounds — menu obozu

![Menu wyboru obiektu obozowego](screenshots/0.26/mythbounds_camp_menu.png)

### Mythbounds — First Hearth i usługi

![First Hearth](screenshots/0.26/mythbounds_first_hearth.png)

![Usługa mieszkańca First Hearth](screenshots/0.26/mythbounds_village_services.png)

### Mythbounds — crafting, wyposażenie i dungeon

![Crafting](screenshots/0.26/mythbounds_crafting.png)

![Wyposażenie](screenshots/0.26/mythbounds_equipment.png)

![Zapomniany Gaj](screenshots/0.26/mythbounds_dungeon.png)

## Świadomie następne

System odpoczynku ma już poprawny czas i zapis, lecz biomowe przerwania snu, zwierzęta oraz trzyosobowe patrole klasowe są następną warstwą. Manager questów ma działający kontrakt stabilnych ID i edytor listy; wizualny graf węzłów jest opisany w `QUEST_CHAIN_MANAGER.md` i pozostaje kolejnym rozszerzeniem interfejsu.

## Artefakt desktop

- wersja: `0.26.0`;
- plik: `CubeForge-win_x64.exe`;
- rozmiar: 1 965 568 bajtów;
- SHA-256: `A5E4272AB10F868B8BF286668C70FC2B3E3B6AE01452CC25001D6F74F31318C3`;
- centrum danych i modeler: HTTP 200 po uruchomieniu finalnego EXE;
- osadzone dane: `camping_items` i pola połączeń questów potwierdzone.
