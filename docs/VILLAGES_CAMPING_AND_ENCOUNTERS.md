# Wioski, obozowanie i spotkania — stan po spotkaniach 0.27

Status: **w toku**. First Hearth, pięciu mieszkańców, luźne zasoby, placement obozu i zegar świata są gotowe w 0.26. Wersja 0.27 dodaje deterministyczne biomowe przerwania snu, zapis bez rerollowania oraz pierwszy lekki patrol Warrior/Hunter/Mage. Studnie, tierowane rośliny i patrole wędrujące poza snem pozostają planowane.

## Cel

Świat Mythbounds ma tworzyć krótką, powtarzalną pętlę: przygotowanie w wiosce, wyprawa po zasoby, obóz podczas podróży, ryzykowny odpoczynek i powrót z łupem. Wioski dają usługi i tożsamość rasową, ale nie zastępują eksploracji. Obozowanie pozwala świadomie zarządzać nocą, lecz nie jest darmowym przyciskiem pomijania zagrożeń.

Pierwszy zakres obejmuje:

- wioski rasowe oraz mieszane;
- cztery role usługowych NPC;
- luźne kamienie i drewno rozmieszczane według biomu oraz cech terenu;
- losowe studnie i naturalne źródła z pobieraniem wody;
- tierowane rośliny związane z krainą, biomem i poziomem profesji zbierania;
- campfire, sleeping bag i lepszy tent;
- sen przyspieszający noc pięciokrotnie;
- przerwania snu przez zwierzęta i trzyosobowe wrogie patrole;
- patrolowych przeciwników używających istniejących klas i zdolności przez wspólną warstwę AI.

Łańcuchy zadań prowadzące z wiosek do dungeonów są etapem późniejszym. MVP najpierw musi udowodnić działanie usług, podróży, obozowania i spotkań.

## Dostarczone w 0.25

- First Hearth jako trwała rasowa wioska Purrian w chunku `(-3, 2)`;
- statyczny budżet 5 MultiMesh i 6 zgrubnych kolizji;
- czterech mieszkańców: Trainer, Recipe Merchant, Blacksmith i General Merchant;
- fizyczne kowadło zamiast zdalnego craftingu w dialogu;
- angielskie menu usług i integracja z Adventure Menu `[P]`;
- GameState save v7 z instancjami POI;
- ProfessionSystem save v2 z trwałymi `known_recipes`;
- pełna bramka 39/39 headless, 11/11 grafika/wydajność oraz 60/60 FPS przy 501 węzłach i 4 mieszkańcach.

Szczegółowy kontrakt wioski znajduje się w `FIRST_HEARTH_025.md`, wykonane obozowanie w `CAMPING_AND_WORLD_TIME_026.md`, a spotkania 0.27 w `REST_ENCOUNTERS_027.md`. Pozostałe rozdziały tego dokumentu są planem dalszych iteracji.

## Pętla gracza

1. Gracz odwiedza wioskę, uzupełnia zapasy i wybiera cel wyprawy.
2. Po drodze zbiera drewno oraz luźne kamienie bez szukania pojedynczego, sztucznego stanowiska.
3. Przed nocą rozstawia campfire i miejsce do spania.
4. Rozpoczyna odpoczynek; czas świata płynie `5×`, a gra okresowo sprawdza zagrożenie biomu.
5. Bezpieczny sen kończy noc lub zadaną część odpoczynku. Przerwanie budzi gracza przed zwierzęciem albo patrolem.
6. Gracz kontynuuje wyprawę, wraca do wioski albo wycofuje się po stracie zasobów i zdrowia.

## Wioski

### Typy osad

- **Rasowa** — jedna rasa jest gospodarzem i określa większość mieszkańców, architekturę, paletę, dekoracje oraz lokalną usługę specjalną.
- **Mieszana** — co najmniej dwie rasy mają istotny udział; osada korzysta ze wspólnej kultury miejsca zamiast losowej mieszanki modeli.

Typ osady nie blokuje graczowi podstawowych usług. Różnice mają wpływać przede wszystkim na wygląd, rozmieszczenie budynków, dostępne plotki, lokalne materiały i późniejsze questy. Reputacja oraz konflikty między rasami nie należą do pierwszego MVP.

### Minimalne role NPC

| Rola | Odpowiedzialność MVP | Ograniczenie |
|---|---|---|
| Trainer | w 0.25 płatna zmiana specjalizacji w bieżącej klasie | pełny reset punktów talentów pozostaje planowany |
| Recipe merchant | sprzedaje odblokowania receptur z kontrolowanej listy | nie losuje receptur niezgodnych z profesją lub poziomem |
| Blacksmith | stoi przy kowadle, otwiera kowalstwo, naprawę lub ofertę metalowego sprzętu | usługa wymaga aktywnego stanowiska `anvil_forge` |
| General merchant | kupuje i sprzedaje podstawowe materiały, jedzenie oraz wyposażenie podróżne | nie zastępuje rzadkiego lootu i nagród dungeonów |

NPC jest instancją rekordu roli, a nie osobnym skryptem dla każdej postaci. Dialog, oferta, stanowisko i wygląd są referencjami danych. Jedna wioska może nie mieć wszystkich usług, ale MVP testowa osada powinna je zawierać, aby zamknąć pętlę.

## Zbieranie w podróży

Luźne zasoby są lekkimi punktami interakcji przypisanymi do reguł środowiska:

- kamienie są częstsze przy zboczach, podnóżach gór, skalnych odsłonięciach i na skrajach lasu;
- drewno występuje przy drzewach, martwych pniach i na ściółce leśnej;
- zasób nie może pojawić się wewnątrz budynku, na drodze wioski, w arenie bossa ani w kolizji większej dekoracji;
- zebranie zużywa punkt i zapisuje czas odnowienia zgodnie z istniejącym systemem zasobów świata;
- dekoracja oraz interaktywny zasób mogą wyglądać podobnie, ale interaktywny obiekt musi mieć czytelny highlight i komunikat.

Rozmieszczenie wynika z tagów biomu, nachylenia, wysokości, odległości od drzew i stref wykluczenia. Nie zapisujemy ręcznie setek pozycji.

### Woda i tierowane rośliny

- studnie są lekkimi POI przy wioskach, drogach lub opuszczonych zabudowaniach; naturalne źródła powstają tylko w pasujących warunkach terenu;
- oba typy pozwalają pobrać wodę do zgodnego pojemnika, z limitem użyć albo data-driven czasem odnowienia;
- woda jest składnikiem campingu, alchemii i późniejszych receptur, a nie osobnym paskiem pragnienia w pierwszym MVP;
- roślina ma `gathering_tier`, wymagany poziom profesji, dozwolone `region_ids` i `biome_tags`;
- wyższy tier nie może pojawić się w krainie startowej tylko dlatego, że gracz awansował; odblokowanie wymaga dotarcia do właściwego obszaru i odpowiedniej biegłości;
- próba zebrania zbyt trudnej rośliny pokazuje wymagany poziom zamiast niszczyć punkt zasobu.

## Obozowanie i sen

### Przedmioty

| Obiekt | Funkcja | Planowana jakość |
|---|---|---|
| Campfire | światło, punkt obozu i podstawowe receptury terenowe | wspólny rdzeń każdego obozu |
| Sleeping bag | tani odpoczynek z większym ryzykiem wykrycia | sprzęt początkowy lub prosta receptura |
| Tent | lepsza ochrona i niższe ryzyko przerwania | droższa receptura, większy koszt rozstawienia |

Lepszy sprzęt nie daje pełnej nietykalności. Może zmniejszać szansę wykrycia, skracać etap rozstawiania lub dawać niewielki bonus regeneracji. Campfire może zwiększać komfort, ale w niektórych biomach jego światło i dym zwiększą wykrywalność; dokładny modyfikator wymaga testu grywalności.

### Reguły odpoczynku

- odpoczynek jest możliwy wyłącznie przy prawidłowo rozstawionym sleeping bagu albo namiocie;
- nie można rozpocząć snu podczas walki, po wykryciu przez przeciwnika ani w zakazanej strefie;
- podczas snu zegar świata płynie dokładnie `5×`; symulacja nie przeskakuje natychmiast do świtu;
- gra wykonuje kontrolę spotkania w stałych przedziałach czasu świata, a nie co klatkę;
- po przerwaniu czas wraca do `1×`, postać odzyskuje sterowanie, a zagrożenie pojawia się w bezpiecznej minimalnej odległości z czytelnym ostrzeżeniem;
- zapis musi zachować porę dnia i rozstawione trwałe obiekty, ale nie może odtwarzać gracza w połowie niekontrolowalnego przerwania snu.

## Spotkania podczas snu

Ryzyko jest obliczane z tabeli biomu. Każdy biom określa bazową szansę kontroli, pulę zwierząt, pulę patroli i modyfikatory pory nocy, pogody oraz sprzętu obozowego.

### Zwierzęta

Zwierzęta muszą pasować do biomu i pory. Łąka może generować małe drapieżniki lub padlinożerców, las stada terytorialne, a góry odporniejsze bestie. Spotkanie nie zawsze musi oznaczać natychmiastową walkę: część zwierząt może najpierw badać obóz, kraść jedzenie albo wycofać się po odstraszeniu.

### Wrogie patrole i zwiadowcy

- standardowa grupa ma dokładnie trzy osoby;
- rekord spotkania wybiera role, klasy, poziomy, wyposażenie i zestawy zdolności;
- członkowie używają tej samej definicji klas i abilities co gracz, ale osobnego kontrolera decyzji AI;
- prosty skład MVP: obrońca z przodu, atakujący dystansowy i wsparcie;
- patrol najpierw zbliża się lub obserwuje; przebudzenie powinno dawać krótkie okno na reakcję;
- grupa współdzieli cel i alarm, ale każdy członek sam zarządza cooldownami, zasięgiem i pozycją;
- AI nie może wykonywać zdolności bez kosztu, poza zasięgiem ani bez telegraphu wymaganego od gracza.

Patrole poza snem mogą później poruszać się między POI i wioskami. MVP używa tej samej definicji spotkania, lecz spawnuje grupę wyłącznie jako konsekwencję kontroli obozu.

## Kontrakt danych

W 0.25 kolekcje `settlements` i `settlement_npcs` są wdrożone w schemacie, centrum danych, walidatorze, eksporcie i runtime. Pozostałe kolekcje w tym rozdziale są propozycją dalszych etapów i przed implementacją muszą przejść ten sam pipeline.

### `settlements` — gotowe w 0.25

| Pole | Znaczenie |
|---|---|
| `id` | stabilne ID szablonu |
| `settlement_type` | `racial` albo `mixed` |
| `host_race` | wymagana rasa gospodarza dla osady rasowej |
| `resident_race_weights` | wagi ras mieszkańców; suma dodatnia |
| `biomes` | dozwolone biomy |
| `placement_mode`, `fixed_chunk_x/z` | stałe albo seedowane rozmieszczenie |
| `poi_layout` | lekki układ usług, studni, stacji i dekoracji |
| `visual_set` | architektura, paleta i dekoracje |

### `settlement_npcs` — gotowe w 0.25

| Pole | Znaczenie |
|---|---|
| `id` | np. `trainer`, `recipe_merchant`, `blacksmith`, `general_merchant` |
| `settlement`, `poi_id` | osada i anchor mieszkańca |
| `service_type` | `trainer`, `recipe_merchant`, `blacksmith` lub `general_merchant` |
| `name_key`, `dialogue_key` | angielskie klucze runtime UI |
| `offer_items`, `offer_recipes` | kontrolowana oferta przedmiotów lub receptur |
| `station_type` | wymagane fizyczne stanowisko, np. `anvil` |
| `respec_cost`, `price_multiplier` | opłaty i mnożnik ceny |

### `camping_items`

| Pole | Znaczenie |
|---|---|
| `item_id` | referencja do `items` |
| `camp_role` | `fire`, `bedroll` albo `tent` |
| `placement_tags` | dozwolone podłoże i strefy |
| `setup_seconds` | czas rozstawienia |
| `encounter_risk_multiplier` | mnożnik ryzyka, nigdy wartość ujemna |
| `rest_regen_multiplier` | mnożnik regeneracji |
| `recipe_id` | opcjonalna receptura wytworzenia |

### `rest_encounters` — gotowe w 0.27

| Pole | Znaczenie |
|---|---|
| `id` | stabilne ID tabeli biomu |
| `outcome_type` | `biome_animal` albo `class_patrol` |
| `biomes` | lista dozwolonych biomów |
| `chance_weight` | dodatnia waga wyboru zdarzenia |
| `minimum_rest_seconds` | minimalny realny czas snu przed zdarzeniem |
| `party_size` | 1 dla zwierzęcia, dokładnie 3 dla patrolu MVP |
| `creature_pool`, `class_pool` | ważone referencje istniejących stworzeń albo klas |
| `level_offset_min/max` | ograniczony zakres korekty poziomu |
| `spawn_radius` | czytelna odległość pojawienia się od obozu |

### `ai_encounter_groups`

| Pole | Znaczenie |
|---|---|
| `id` | stabilne ID składu |
| `member_count` | dla patrolu MVP musi wynosić 3 |
| `members` | trzy rekordy: `class_id`, `specialization_id`, `ability_loadout_id`, `equipment_profile_id`, `combat_role` |
| `level_rule` | ograniczona reguła poziomu grupy |
| `formation_id` | ustawienie początkowe |
| `behavior_profile_id` | wykrycie, alarm, odwrót i wybór celu |
| `loot_table_id` | kontrolowana nagroda grupy |

### `world_resource_rules` i `danger_regions`

Reguła zasobu zawiera `resource_id`, `region_ids`, `biome_tags`, warunki terenu, `gathering_tier`, `required_profession_id`, `required_profession_level`, czas odnowienia i strefy wykluczenia. Studnia lub źródło dodatkowo wskazuje `water_yield`, wymagany typ pojemnika i limit użyć.

Poziom przeciwnika nie powinien zależeć wyłącznie od poziomu gracza. `danger_regions` dzielą świat na pierścienie lub nazwane krainy mierzone od punktu startowego. Każdy rekord ma `distance_min`, `distance_max`, `level_min`, `level_max` i dozwolone archetypy. Runtime najpierw wybiera krainę z pozycji, następnie wyznacza poziom bazowy pierścienia i dopiero na końcu stosuje ograniczoną korektę względem gracza:

```text
region_level = curve(distance_from_spawn, region.level_min, region.level_max)
enemy_level = clamp(region_level + bounded_player_offset, creature.level_min, creature.level_max, region.level_min, region.level_max)
```

Dokładna składnia clamp zostanie ustalona w kodzie; kontraktem jest przecięcie zakresu stworzenia i krainy oraz mała, ograniczona korekta gracza. Daleka podróż ma oznaczać realnie trudniejszy świat, a powrót do startu ma pokazywać wzrost siły postaci.

### Walidacja

- każda referencja ID musi istnieć;
- osada rasowa ma jednego `host_race_id`, a mieszana co najmniej dwie dodatnie wagi ras;
- blacksmith wymaga `anvil_forge` w layoucie wioski;
- tabela odpoczynku nie może mieć ujemnych wag ani prawdopodobieństwa poza 0–1;
- patrol MVP ma trzy poprawne klasy, istniejące abilities i zgodne wyposażenie;
- źródła wody wymagają poprawnego pojemnika, a rośliny poprawnej krainy, biomu i poziomu profesji;
- zakres poziomu przeciwnika musi należeć jednocześnie do stworzenia i aktywnej krainy;
- suma szans przerwania po modyfikatorach jest ograniczana do 0–1;
- seed świata, ID obozu i numer kontroli dają deterministyczny wynik testowy.

## Stan runtime i zapis

Gotowe `SettlementCatalog` i `WorldPoiSystem` rozwiązują First Hearth do lekkiego, streamowanego POI, a `PurrianVillageBuilder` buduje jej statyczną reprezentację. Providerzy, `VillageServiceMenu` i `VillageServiceSystem` realizują usługi. `CampingSystem` odpowiada za placement, stan odpoczynku i mnożnik czasu. `RestEncounterSystem` rozstrzyga deterministyczne kontrole biomu, a lekki patrol 0.27 realizuje pierwszy skład trzech klas. Pełny współdzielony kontroler taktyczny grupy pozostaje planowany.

Save v7 przechowuje już trwałe instancje POI i stan odkrycia First Hearth. Dalsze wersje powinny przechowywać także:

- kolejne odkryte wioski i ich stabilne warianty;
- przyszły wynik pełnego resetu talentów w istniejącym stanie postaci;
- rozstawione trwałe obiekty obozu albo ich jednoznaczne usunięcie po spakowaniu;
- porę dnia;
- seed i numer ostatniej rozstrzygniętej kontroli odpoczynku, aby F9 nie przerzucało wyniku w nieskończoność;
- żywe, trwałe patrole tylko wtedy, gdy późniejszy projekt dopuści ich wędrówkę poza spotkaniem obozowym.

Migracja 0.25 podniosła GameState z v6 do v7 dla `poi_instances`, a ProfessionSystem z v1 do v2 dla `known_recipes`. Kolejne podniesienie numeru jest dozwolone dopiero po dodaniu następnych trwałych pól.

## Etapy implementacji

### MVP A — wioska usługowa

Status: **gotowe w 0.25 jako First Hearth**, z wyjątkiem pełnego resetu punktów talentów. Trainer obecnie bezpiecznie przełącza specjalizację w tej samej klasie. Recipe Merchant, General Merchant, Blacksmith, fizyczne kowadło, trwałość i testy transakcji są gotowe.

### MVP B — zasoby i obóz

- luźny kamień oraz drewno rozmieszczane regułami biomu;
- jedna studnia, jedno naturalne źródło i pobieranie wody do pojemnika;
- co najmniej dwa tiery roślin z blokadą profesji i biomu;
- campfire i sleeping bag;
- placement, spakowanie, crafting i zapis;
- sen `5×`, blokada w walce i bezpieczne zakończenie o świcie;
- jedna tabela zwierząt dla Purriańskiej Łąki.

### MVP C — ryzykowne spotkanie

- tent jako ulepszenie ryzyka;
- trzyosobowy patrol z jedną prostą kompozycją;
- klasy, cooldowny i abilities pobierane z danych;
- wspólny alarm, czytelne przebudzenie i możliwość ucieczki;
- deterministyczne testy szans oraz test soak na docelowym laptopie.

### Rozszerzenie

- po jednej rasowej wiosce dla kolejnych ras;
- wioski mieszane z własnym visual setem i historią miejsca;
- patrole chodzące między POI, obozami i drogami;
- spójny graf dróg łączący wioski między krainami, z powierzchniowymi szlakami, przełęczami i niebezpiecznymi odcinkami jaskiń;
- subtelna nawierzchnia, nieregularne szare obrzeża i oszczędne latarnie emisyjne z ograniczonym poolem świateł nocnych;
- zachowania zwierząt inne niż walka;
- quest chains rozpoczynane przez role i problemy konkretnej osady;
- dungeony odkrywane jako finał wybranych łańcuchów, bez powielania unikalnych nagród.

## Menu i język

Docelowe menu gameplayu ma być lekkie, szybkie i czytelne jak dobre interfejsy voxel-RPG, z wyczuwalną inspiracją prostotą Cube World, ale bez kopiowania layoutu, ramek, ikon, fontów lub animacji 1:1. Mythbounds otrzymuje własny układ ekranów, paletę, typografię, kształt kontrolek i język assetów. Menu postaci obejmie zakładki wyposażenia, talentów i profesji; lista profesji zawiera także **First Aid** obok zbierania i wytwarzania.

Docelowym językiem gry, dialogów i całego UI gameplayu jest **English**. Identyfikatory danych pozostają stabilne niezależnie od języka, a teksty powinny korzystać z kluczy lokalizacyjnych zamiast być wpisane w logikę. Narzędzia produkcyjne CubeForge i ich instrukcje mogą pozostać po polsku. Polska wersja gry może wrócić później jako osobny pakiet tłumaczenia.

## Kryteria QA MVP

- ta sama kombinacja seed + wioska daje ten sam skład, usługi i układ;
- każda z czterech usług działa myszą i klawiaturą oraz nie duplikuje kosztu ani zakupu;
- kamień i drewno nie powstają w strefach wykluczenia;
- sen przez 60 sekund czasu realnego przesuwa czas świata o około 300 sekund, z tolerancją testową;
- przerwanie zawsze przywraca skalę czasu `1×` i sterowanie;
- sleeping bag oraz tent dają statystycznie różne ryzyko przy tym samym seedowanym zbiorze prób;
- zwierzęta pochodzą wyłącznie z tabeli aktywnego biomu;
- studnie i źródła poprawnie napełniają pojemnik bez duplikacji, a rośliny respektują tier, biom i profesję;
- poziom tego samego archetypu rośnie między wybranymi pierścieniami od spawnu, lecz zawsze pozostaje w obu zakresach clamp;
- patrol ma dokładnie trzy poprawnie wyposażone postacie, nie łamie kosztów, cooldownów i zasięgów ability;
- wszystkie nowe teksty gameplayu są po angielsku i pobierane przez klucze lokalizacyjne;
- zapis/wczytanie nie pozwala powtarzać tej samej kontroli snu w celu rerollowania wyniku;
- benchmark i soak nadal spełniają minimum 30 FPS na Intel UHD 620.

## Zasady oryginalności

Inspiracją może być poczucie wyprawy, przygotowania i żywego świata znane z gatunku action RPG/MMO, ale realizacja ma być własna.

- Nie kopiujemy układów konkretnych wiosek, nazw, sylwetek budynków, dialogów, ikon, dźwięków, questów ani składów spotkań z Cube World, World of Warcraft lub innych gier.
- Każda wioska otrzymuje autorski układ, paletę, materiały, motyw kulturowy i lokalny problem wynikający z lore Mythbounds.
- Role usługowe są funkcjami gatunkowymi; ich postacie, UI, ceny, teksty i reguły są projektowane od zera.
- Czytelność menu może czerpać z konwencji voxel-RPG, ale finalny layout, font, ikony, ramki, paleta i animacje muszą tworzyć własny język Mythbounds.
- Patrole używają klas Mythbounds i własnych ability loadoutów. Nie odtwarzamy nazw, rotacji ani wyglądu cudzych klas 1:1.
- Referencje wizualne służą do opisania nastroju i czytelności. Finalny asset musi przejść przegląd sylwetki, palety, proporcji i nazewnictwa pod kątem samodzielności.
- Gdy element jest zbyt łatwo rozpoznawalny jako odpowiednik jednej gry, zmieniamy co najmniej jego funkcję, formę i kontekst, a nie tylko nazwę.

## Świadomie poza pierwszym MVP

- pełne miasta i dziesiątki mieszkańców;
- reputacja frakcji, kradzież i ekonomia symulowana;
- proceduralne dialogi generowane przez AI w runtime;
- najazdy na wioski i trwałe niszczenie budynków;
- wiele jednocześnie symulowanych patroli poza aktywnymi chunkami;
- rozbudowane quest chains i nowe dungeony przed zamknięciem pętli usług oraz obozowania.
