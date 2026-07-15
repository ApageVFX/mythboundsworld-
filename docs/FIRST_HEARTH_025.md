# First Hearth — pionowy wycinek wioski 0.25

## Cel

Mythbounds 0.25 dostarcza pierwszą data-driven wioskę usługową. **First Hearth** jest lekkim, trwałym POI na Purriańskiej Łące i zamyka pętlę: odkrycie osady → rozmowa z mieszkańcem → bezpieczna transakcja lub przekierowanie do stanowiska → autosave → dalsza wyprawa.

To pierwszy zrealizowany fragment szerszego planu wiosek, obozowania i spotkań. Campfire, sleeping bag, tent, sen `5×`, biomowe przerwania i patrole pozostają kolejnymi etapami.

## Położenie i tożsamość

- stabilne ID: `first_hearth`;
- nazwa widoczna: **First Hearth**;
- typ: pierwsza rasowa wioska Purrian;
- stały chunk: `(-3, 2)`;
- rozmieszczenie jest deterministyczne dla seeda świata i wersji generatora;
- footprint wioski wyklucza zwykłe dekoracje chunka, ale zachowuje teren i streaming;
- odkrycie trafia do trwałego stanu świata.

## Budżet sceny

Statyczna sylwetka wioski korzysta z pięciu grup `MultiMesh`: kamienia, drewna, dachów, tkanin i światła. Kolizja nie powstaje z pełnej geometrii voxelowej; sześć zgrubnych brył obsługuje podłoże, zabudowę i centralny element.

Wioska ma cztery lekkie markery usług, jedno fizyczne kowadło, wejście oraz obszar odkrycia. Mieszkańcy są tworzeni tylko podczas aktywności POI i zwalniani poza zasięgiem, bez duplikowania trwałego rekordu osady.

## Czterech mieszkańców i usługi

| Rola | Kontrakt 0.25 |
|---|---|
| Trainer | płatna zmiana specjalizacji wyłącznie wewnątrz bieżącej klasy; nie jest jeszcze resetem punktów talentów |
| Recipe Merchant | zakup i trwałe poznanie receptury po ponownej walidacji złota, poziomu postaci i profesji |
| Blacksmith | wskazuje powiązane fizyczne kowadło; nie wykonuje craftingu zdalnie |
| General Merchant | atomowo sprzedaje kontrolowaną pulę podstawowych zapasów do inventory |

Każdy usługodawca ma stabilne ID, rolę, angielską nazwę, dane oferty i osobny seed wyglądu. Menu nie jest źródłem prawdy: `VillageServiceSystem` ponownie sprawdza dostępność bezpośrednio przed pobraniem złota lub zmianą stanu. Nieudana operacja nie pobiera części opłaty, nie dodaje przedmiotu i nie uczy receptury.

## Fizyczne kowadło

Blacksmith jest przewodnikiem do istniejącego craftingu. Akcja **Use the nearby anvil** zamyka dialog i kieruje gracza do `hearthglow_anvil`. Dopiero interakcja z obiektem otwiera istniejące menu Blacksmithing, filtruje znane receptury i wykonuje atomowy crafting.

Rozdzielenie NPC od stanowiska zachowuje regułę świata: recepturę można poznać u kupca, ale przedmiot powstaje przy właściwym fizycznym stanowisku.

## Angielski runtime UI

Gameplay pozostaje angielski. Interakcja `E`, nazwy mieszkańców, opisy usług, ceny, komunikaty powodzenia i przyczyny blokady są widoczne po angielsku. Adventure Menu pod `P` nadal udostępnia Character, Equipment i Professions; po poznaniu receptury widok profesji odświeża listę znanych planów.

Polskie nazwy i instrukcje narzędzi CubeForge mogą pozostać bez zmian. Stabilne ID nie są tłumaczone.

## Zapis i migracja

Główny zapis gry ma wersję **7**. `world_state.poi_instances` przechowuje rozwiązaną instancję First Hearth: anchor chunka, pozycję, obrót, seed wariantu, wersję generatora i stan odkrycia. Migracja save v6 dodaje pusty słownik POI bez usuwania postaci, świata, questów ani wyposażenia.

`ProfessionSystem` ma osobny save **v2**. Każda profesja zapisuje `level`, `xp`, `total_xp` oraz `known_recipes`. Migracja v1 zachowuje progresję i wylicza domyślne receptury, a receptura kupiona w First Hearth przeżywa F5/F9 i restart gry. Nieznane lub usunięte ID nie mogą zatruć stanu.

## Przepływ runtime

```text
settlements + settlement_npcs
        ↓ SettlementCatalog
trwała instancja POI w chunku (-3, 2)
        ↓ WorldPoiSystem
PurrianVillageBuilder: 5 MultiMesh + 6 kolizji
        ↓
4 × NpcServiceProvider → VillageServiceMenu
        ↓ ponowna walidacja
VillageServiceSystem → GameState / ProfessionSystem / physical anvil
```

## QA 0.25

- 39/39 zestawów headless;
- 11/11 zestawów graficznych i wydajnościowych;
- benchmark bazowy: średnio/minimum 60/60 FPS, 452 węzły;
- aktywny dungeon: 60/60 FPS, 453 węzły;
- Equipment Menu: 60/60 FPS, 586 węzłów, podgląd 76;
- First Hearth: 60/60 FPS, 501 węzłów, 4 mieszkańców;
- builder pilnuje najwyżej 6 grup rysowania i 6 kolizji; finalna wioska używa 5 grup oraz 6 kolizji;
- testy pokrywają deterministyczne POI, streaming, odkrycie, save v7, cztery role, transakcje, fizyczne kowadło, naukę receptury i ProfessionSystem save v2.

## Świadomie poza 0.25

- pełny reset punktów talentów u trainera;
- losowa populacja i wioski mieszane;
- campfire, sleeping bag, tent i system snu;
- biomowe zwierzęta oraz trzyosobowe patrole;
- studnie jako działające źródła wody;
- łańcuchy zadań kończące się kolejnymi dungeonami.

Te elementy pozostają w `VILLAGES_CAMPING_AND_ENCOUNTERS.md` i mają rozwijać wspólny pipeline zamiast tworzyć wyjątki tylko dla First Hearth.
