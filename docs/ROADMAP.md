# Roadmap CubeForge

Statusy: `Planowane`, `W toku`, `Zablokowane`, `Gotowe`.

## Etap 0 — Fundament narzędzi

Status: **Gotowe**

- centrum danych;
- modeler voxelowy;
- malowanie istniejących voxeli;
- format JSON;
- walidator;
- 5 ras;
- 6 rodzin klas;
- 12 specjalizacji;
- 14 drzewek;
- generator postaci;
- biblioteka 220 slotów wyglądu i składanie zestawów postaci;
- profil Postać HD 32×32×64 i szczegółowy preset referencyjny o proporcjach chibi;
- płaskie rysy twarzy oraz pierwszy preset Purrianina z uszami i ogonem;
- Asset Studio, wizualne miniatury i przechodzenie między użyciem danych a edycją modelu;
- bezpieczne scalanie projektów, podgląd konfliktów i trzy migawki historii;
- kategorie środowiska, generatory brył oraz profile siatki do 96×96×192;
- loader Godot;
- tracker Excel;
- dokumentacja repozytorium.
- zaznaczanie i kopiowanie fragmentów między warstwami;
- greedy meshing w loaderze Godota.

Definicja ukończenia: narzędzia otwierają się lokalnie, starter ma 0 błędów walidacji, eksporty powstają, repo jest czyste po commicie.

## Etap 1 — Bootstrap Godota

Status: **Gotowe**

1. Godot 4.7 standard zainstalowany przenośnie.
2. Projekt gry znajduje się w `godot/game`.
3. Renderer Compatibility aktywny.
4. Addon i autoload aktywne.
5. Starter JSON wczytywany przy starcie.
6. Błędy parsera naprawione.
7. Test `tests/smoke_test.gd` przechodzi w trybie headless.

Definicja ukończenia: projekt startuje bez błędów, loader zwraca Purrianina, Warriora i Weapon Mastera, a `build_character()` tworzy statystyki oraz pełną pulę sześciu zdolności specjalizacji.

## Etap 2 — Grywalna postać

Status: **Gotowe dla pierwszego pionowego wycinka**

- CharacterBody3D — gotowe;
- ruch WASD — gotowe;
- kamera TPP — gotowe;
- obrót i podstawowa kolizja — gotowe;
- proceduralny model Purrianina oraz automatyczna podmiana opublikowanym assetem — gotowe;
- 2 sylwetki, 20 twarzy, 20 fryzur, ogon i trzy moduły wyposażenia — gotowe;
- proceduralne idle, walk, attack, hurt i death — gotowe;
- health i stamina — gotowe;
- atak podstawowy i trzy zdolności Warriora — gotowe;
- unik — gotowe;
- skok, sprint, fikołek i wejście na pojedynczy stopień — gotowe w 0.30;
- prosty HUD — gotowe.
- angielskie menu główne z Continue/New Journey/Co-op/Settings oraz wejściami testowymi — gotowe w 0.38.
- kanoniczna walka Shamana: trafiony LMB buduje Spirit, ładowany RMB wydaje 25–100, 4 z 6 zdolności specjalizacji i osobna stamina ruchu — gotowe w 0.39.

Definicja ukończenia: gracz może poruszać się po arenie, atakować cel testowy i nie przenika przez podłoże.

## Etap 3 — Pierwszy przeciwnik i walka

Status: **Gotowe dla pierwszego pionowego wycinka**

- przyjazny voxelowy Leśny Slime — gotowe;
- chase/attack/hurt/death/stun — gotowe;
- aggro i powrót — gotowe;
- hitbox/hurtbox;
- obrażenia i armor;
- drop gałęzi lub miecza — gotowe;
- licznik XP — gotowe;
- Potężne cięcie, Taniec ostrzy i Okrzyk bojowy — gotowe;

Definicja ukończenia: pełna pętla zauważ → walcz → zabij → podnieś loot → zdobądź XP.

## Etap 4 — Pierwszy chunk i biom

Status: **W toku — streaming i pierwszy teren gotowe**

- format danych chunka — gotowe dla lekkiego streamera;
- mesh powierzchni;
- paleta materiałów;
- seed — gotowe dla Purriańskiej Łąki;
- prosty heightmap/noise — gotowe jako ciągły schodkowy teren FastNoiseLite;
- drzewa, skały, trawa i kwiaty MultiMesh — gotowe;
- chmury i dodatkowa roślinność z biblioteki Asset Studio;
- ruina jako punkt zainteresowania — gotowe;
- proceduralny Zapomniany Gaj z deterministycznym korytarzem i areną — gotowe;
- lekki budżet dungeonu: 17 węzłów, 3 grupy MultiMesh i 8 uproszczonych kolizji — gotowe;
- strefa wykluczenia dekoracji i płaska arena zachowujące teren oraz kolizję chunka — gotowe;
- ładowanie i zwalnianie 5 chunków wokół gracza — gotowe;
- stopniowany heightmap, zapis różnic i POI ładowane z chunkiem — planowane.

Definicja ukończenia: gracz przechodzi przez kilka chunków bez widocznego długiego zawieszenia i z akceptowalnym FPS.

## Etap 5 — Progresja i wyposażenie

Status: **Gotowe dla pierwszego pionowego wycinka**

- poziomy i XP — gotowe;
- ekwipunek startowy — gotowe;
- statystyki przedmiotów;
- podnoszenie i zakładanie;
- specjalizacja Mistrz Ostrza realnie zmieniająca Wir stali — gotowe;
- Shaman z dwoma specjalizacjami i dynamicznym trzecim slotem — gotowe;
- kostur początkującego, receptura i biegłość kosturów — gotowe;
- save v5 zapisujący klasę, specjalizację, questy i pokonanych bossów oraz odtwarzający runtime przez F9 — gotowe.
- save v6 z dziesięcioma slotami i migracją starego `armor` oraz broni Shamana — gotowe;
- Amulet Strażnika Gaju wpływający na statystyki runtime i widoczny na postaci — gotowe;
- automatyczne wyposażenie pustego slotu i cykl amuletu pod `V` — gotowe;
- interaktywny modal wszystkich slotów, porównanie, equip/unequip, autosave i podgląd 3D — gotowe w 0.22;
- sześć nowych elementów wyposażenia z kilkoma źródłami zdobycia — gotowe w 0.22.
- biegłość mieczy i kosturów wpływająca na ataki podstawowe oraz zdolności — gotowe w 0.23;
- ograniczenia klasowe miecza, kostura i totemu — gotowe w 0.23;
- Nogawice Zielonego Szlaku w dotychczas pustym slocie `legs` — gotowe w 0.23.

Definicja ukończenia: założony przedmiot i poziom zmieniają statystyki, a stan przeżywa restart.

## Etap 6 — Content slice

Status: **W toku — pierwszy dungeon ukończony**

- Purriańska Łąka — gotowe;
- ruina — gotowe;
- pierwsze receptury i wytwarzanie partii — gotowe;
- pierwszy quest — gotowe;
- prosty NPC z dialogiem i znacznikami — gotowe;
- dwa szczegółowe typy przeciwników — gotowe: Leśny Slime i Kamienny Żuk;
- ciągły schodkowy teren pięciu chunków — gotowe;
- sześć profesji, cztery zasoby świata i zapis ich stanu — gotowe;
- cztery stanowiska 3D i wspólne menu receptur — gotowe;
- trzy pełne pętle materiał → użyteczny przedmiot — gotowe;
- respawn zasobów uwzględniający bezpieczny czas offline — gotowe;
- podstawowe VFX Shamana — gotowe;
- pierwszy dungeon biomu z wykrywaniem wejścia i leniwym spawnem bossa — gotowe;
- Pradawny Strażnik z dwiema fazami, okręgiem slam i pasem beam — gotowe;
- HUD bossa i jednorazowa nagroda `rdzen_straznika` + 360 XP + 40 złota — gotowe;
- F9 odświeżające żywego bossa do pełnego spotkania oraz poprawny leash marker — gotowe;
- czwarte zadanie Miry połączone z bossem, materiałami i recepturą amuletu — gotowe;
- quest save v2, retroaktywne rozpoznanie zwycięstwa i atomowe oddanie — gotowe;
- ograniczone skalowanie stworzeń health/damage/XP według poziomu gracza i zakresu danych — gotowe w 0.23;
- bazowe okna TTK Warrior/Shaman dla slime’a, Żuka i Strażnika — gotowe w 0.23;
- nogawice z wagą 5% w znormalizowanej tabeli slime’a — gotowe w 0.23;
- dźwięki klasowe i świata.

Definicja ukończenia: 15–30 minut spójnej gry bez używania narzędzi deweloperskich.

## Etap 6A — Wioski, obozowanie i spotkania 0.25+

Status: **W toku — First Hearth, obozowanie 0.26, spotkania 0.27, atmosfera 0.28 i Playground 0.29 gotowe**

- data-driven `village_templates`: wioski rasowe i mieszane;
- jedna purriańska wioska MVP z autorskim układem i visual setem — First Hearth gotowe w chunku `(-3, 2)`;
- 5 MultiMesh, 6 zgrubnych kolizji i 4 usługowych mieszkańców — gotowe w 0.25;
- wspólne role NPC: trainer zmieniający specjalizację, recipe merchant, blacksmith przy fizycznym `anvil_forge` i general merchant — gotowe w 0.25;
- trwałe instancje POI w save v7 oraz `known_recipes` w ProfessionSystem save v2 — gotowe w 0.25;
- luźny kamień i drewno streamowane deterministycznie z chunkami, podnoszone i zapisywane — gotowe w 0.26;
- losowe studnie i naturalne źródła z pobieraniem wody do pojemnika;
- tierowane rośliny ograniczone do konkretnych krain/biomów oraz poziomu profesji zbierania;
- Campfire, Travel Bedroll i Trail Tent z placementem, recepturami i zapisem — gotowe w 0.26;
- zegar świata oraz sen przyspieszający noc `5×`, bez natychmiastowego przeskoku czasu — gotowe w 0.26;
- biomowe ryzyko przerwania przez zwierzęta — deterministyczny Kamienny Żuk gotowy w 0.27;
- trzyosobowy patrol/zwiad — lekki skład Warrior/Hunter/Mage z profilami walki i formacją gotowy w 0.27; pełne loadouty abilities i wspólny kontroler taktyczny pozostają planowane;
- pierścienie/krainy zagrożenia zwiększające poziomy przeciwników z odległością od spawnu, z przecięciem zakresu krainy i stworzenia oraz ograniczoną korektą poziomu gracza;
- deterministyczne kontrole odpoczynku odporne na reroll przez F9 — gotowe w save v9 w 0.27;
- proceduralne niebo dnia/nocy, mgła dystansowa i ciemniejszy profil Zapomnianego Gaju — gotowe w 0.28;
- osobny build TEST i Playground F1 do kontrolowanego testowania pętli świata — gotowe w 0.29;
- lekkie autorskie menu voxel-RPG z zakładkami profesji, w tym First Aid; czytelność może inspirować się Cube World, lecz layout i asset language nie mogą być kopią 1:1;
- English jako docelowy język gry i gameplay UI; polski pozostaje dozwolony w narzędziach CubeForge;
- quest chains i nowe dungeony dopiero po ukończeniu usług, obozu oraz spotkania MVP;
- przegląd oryginalności: własne nazwy, układy, sylwetki, dialogi, UI, palety i reguły — bez kopii 1:1 istniejących gier.

Definicja ukończenia całego etapu: gracz przygotowuje się w First Hearth, zbiera materiały, rozstawia obóz, przesypia lub broni część nocy i wraca do usług bez błędu zapisu. Wioska, luźne i regionalne zasoby, placement obozu, czas, woda, spotkanie zwierzęce, pierścienie zagrożenia i skoordynowany trzyosobowy patrol są ukończone. Etap 6A jest domknięty w 0.34 i utrzymuje minimum 30 FPS na Intel UHD 620.

Szczegóły: `VILLAGES_CAMPING_AND_ENCOUNTERS.md`.

### Aktualizacja 0.33 — Living Regions

Woda, regionalne rośliny i pierścienie zagrożenia są ukończone. First Hearth ma studnię, general merchant sprzedaje Empty Flask, a naturalne źródła i cztery tiery roślin są streamowane deterministycznie. Save v10 przechowuje stan regionalnych zasobów. Do domknięcia etapu 6A pozostaje pełniejsza taktyka trzyosobowych patroli.

### Aktualizacja 0.34 — Coordinated Patrols

Jeden lekki kontroler taktyczny prowadzi trzyosobowy patrol Warrior/Hunter/Mage. Grupa ma wspólny cel, role Vanguard/Skirmisher/Artillery, data-driven abilities oraz ograniczony czasowo odwrót po utracie składu lub HP. Etap 6A jest ukończony. Następny krok to quest chain łączący First Hearth, Empty Flask, regionalne zioła, obóz i obronę przed patrolem.

### Aktualizacja 0.35 — First Hearth Quest Chain

Pięć questów wielu NPC tworzy pierwszy pełny rozdział: Empty Flask, studnia, Meadow Silverleaf, Travel Bedroll oraz nocna obrona przed patrolem. Dziennik zapisuje stan po stabilnych ID, nagrody są atomowe, a ukończenie otwiera Scout’s Trail. CubeForge edytuje i waliduje ten sam graf. Następny krok to pełny ekran Quest Journal w istniejącym Adventure Menu.

## Etap 6B — Pierwsza pełna kraina Mythbounds

Status: **Planowane po stabilizacji host-authoritative co-opu**

- kanoniczny kontrakt produktu i regionalnej pętli — gotowy w `MYTHBOUNDS_VISION.md`;
- klasyfikacja szary/zielony/żółty/pomarańczowy/czerwony zamiast numeru poziomu w HUD;
- `pressure_combo` przełamujące część redukcji trudnego celu;
- Defense 1–300 z zabezpieczeniem przed treningiem na środowisku i trywialnych celach;
- punkt postaci co poziom i maksymalnie osiem aktywnych zdolności na pasku;
- rozszerzenie ekwipunku do 11 slotów noszonych oraz `weapon/off_hand`, z migracją save;
- śmierć przy najbliższym aktywnym waystone, utrata części złota i XP bez utraty poziomu;
- generator krainy: jedna wioska standardowo, dwie tylko dla dużej krainy i minimum sześć chunków dystansu;
- Verdant Forest z regionalnym rozdziałem, dzikim obozem, minibossem i jednym głównym proceduralnym dungeonem;
- drugi dungeon wyłącznie jako opcjonalny wynik dużej krainy;
- wspinanie, skradanie i wspólny framework zdolności podróżnych;
- minimapa 3D, mapa `M`, napis wejścia do krainy, muzyka i blend skyboxu;
- wspólny zwykły loot first-pick i osobny boss `personal_loot_claim` w co-opie;
- brak swobodnej destrukcji terenu; tylko oznaczone blockery jaskiń dla ładunków.

Definicja ukończenia: drużyna 1–8 graczy przechodzi pełną pętlę Verdant Forest opisaną w `MYTHBOUNDS_VISION.md`, zachowuje stan po reconnect, klient utrzymuje minimum 30 FPS na Intel UHD 620, a host przechodzi testy obciążenia 2 → 4 → 8.

## Etap 7 — Pięć ras, sześć rodzin klas i dwanaście specjalizacji

Status: **W toku — dwie klasy grywalne**

- finalne modele 5 ras male/female;
- Purrian body type 1/2 — gotowe proceduralnie;
- 20 twarzy i 20 fryzur Purrianina — gotowe proceduralnie;
- widoczny napierśnik, miecz i tarcza, sześć nakładek 0.22 oraz nogawice 0.23 — gotowe; finalne modele kolejnych ras nadal planowane;
- animacje części sztywnych Purrianina — gotowe;
- Animation Studio do ręcznego tworzenia klipów postaci, stworzeń i drzew — gotowe w pierwszej wersji; finalne klipy assetów pozostają pracą twórczą;
- runtime modal wyboru Warrior/Shaman i specjalizacji — zachowany jako narzędzie testowe; skrót `C` jest wyłączony w normalnej pętli 0.25, a specjalizację zmienia trainer;
- pasywki ras;
- Warrior/Weapon Master — kanoniczna pętla LMB–Rage–ładowany RMB oraz cztery sloty wdrożone i przetestowane;
- Shaman — grywalny starszy kontroler; następny w kolejce do migracji Spirit–RMB i czterech slotów;
- pozostałe cztery rodziny i wszystkie 12 zestawów zdolności — zatwierdzone w danych i `CLASS_COMBAT_DESIGN.md`, jeszcze nie grywalne;
- dwie specjalizacje Shamana z różnym trzecim slotem — gotowe;
- kolejne klasy pojedynczo po balansie istniejącej pary;
- docelowe odblokowanie specjalizacji na poziomie 10; poziom 1 pozostaje wyjątkiem testowym 0.19.

Definicja ukończenia: każda ukończona klasa ma czytelny styl, komplet podstawowych animacji i scenę testową.

## Etap 8 — Optymalizacja i demo

Status: **W toku — benchmark pierwszego wycinka gotowy**

- benchmark Intel UHD 620: 60 FPS przy 168 węzłach — gotowe;
- benchmark Otwartego Szlaku 0.16: średnio 57,2 FPS, minimum 43 FPS przy 289 węzłach — gotowe;
- benchmark Szlaku Rzemieślników 0.17: średnio/minimum 60 FPS przy 310 węzłach — gotowe;
- benchmark Warsztatu Polowego 0.18: średnio 60,1 FPS, minimum 58,0 FPS przy 369 węzłach — gotowe;
- benchmark Ścieżek Żywiołów 0.19: średnio 59,5 FPS, minimum 57 FPS przy 419 węzłach i 360 klatkach — gotowe;
- benchmark Zapomnianego Gaju 0.20: średnio/minimum 60 FPS przy 440 węzłach i 360 klatkach — gotowe;
- benchmark z aktywnym Pradawnym Strażnikiem 0.20: średnio/minimum 60 FPS przy 441 węzłach i 360 klatkach — gotowe;
- soak 0.20: 440 węzłów przy limicie 470 — gotowe;
- pełny test aplikacji desktopowej 0.20: HTTP 200, 128/128 kontroli, 24 zakładki i 0 błędów — gotowe;
- benchmark wyposażenia 0.21: średnio/minimum 60 FPS przy 447 węzłach i 360 klatkach — gotowe;
- benchmark 0.21 z aktywnym bossem: średnio/minimum 60 FPS przy 448 węzłach i 360 klatkach — gotowe;
- cztery testy wizualne 0.21 — gotowe;
- pełny rerun 26 zestawów headless i desktop 0.21 — gotowe;
- dedykowane testy 0.22: menu 23/23 i zawartość 17/17 przy 1025 losowaniach — gotowe;
- audyt wizualny ekranu wyposażenia 1280×720 — gotowe;
- benchmark 0.22 bazowy: średnio/minimum 60 FPS, 449 węzłów i 360 klatek — gotowe;
- benchmark 0.22 z aktywnym bossem: średnio/minimum 60 FPS, 450 węzłów i 360 klatek — gotowe;
- benchmark 0.22 z menu: średnio/minimum 60 FPS, 587 węzłów, podgląd 78 węzłów i 360 klatek — gotowe;
- pełna regresja 0.22: 26/26 headless i 8/8 graficznych/wydajnościowych — gotowe;
- desktop QA 0.22: HTTP 200, 24/24 zakładki, generator postaci, regresja warstw i 0 błędów/ostrzeżeń — gotowe;
- pełna regresja 0.23: 27/27 headless i 8/8 graficznych/wydajnościowych — gotowe;
- benchmark 0.23 bazowy: średnio/minimum 60 FPS, 449 węzłów i 360 klatek — gotowe;
- benchmark 0.23 z aktywnym bossem: średnio/minimum 60 FPS, 450 węzłów i 360 klatek — gotowe;
- benchmark 0.23 z menu: średnio/minimum 60 FPS, 583 węzły i 360 klatek — gotowe;
- desktop QA 0.23: 24/24 zakładki i 0 błędów, ostrzeżeń lub logów — gotowe;
- pełna regresja 0.24: 28/28 headless i 10/10 graficznych/wydajnościowych — gotowe;
- Adventure Menu 0.24: angielskie Character, Equipment i Professions z First Aid, 21/21 kontroli i audyt 1280×720 — gotowe;
- benchmark 0.24: baza 60/60 FPS przy 450 węzłach, boss 60/60 przy 451, menu 60/60 przy 584 — gotowe;
- pełna regresja 0.25: 39/39 headless i 11/11 graficznych/wydajnościowych — gotowe;
- benchmark 0.25: baza 60/60 FPS przy 452 węzłach, dungeon 60/60 przy 453, Equipment Menu 60/60 przy 586 z podglądem 76 — gotowe;
- benchmark First Hearth: 60/60 FPS, 501 węzłów i 4 mieszkańców — gotowe;
- pełna regresja atmosfery 0.28: 53/53 headless, 9/9 visual i 5/5 benchmark/soak — gotowe;
- benchmark 0.28 z proceduralnym skyboxem i mgłą: świat 124,9 FPS przy 526 węzłach, dungeon 124,9/527, Equipment Menu 126,8/660 i First Hearth 125,4/582 — gotowe;
- Playground 0.29: osobne save'y, 20 bezpiecznych akcji, 54/54 headless, 10/10 visual, 5/5 benchmark/soak i audyt 1280×720 — gotowe;
- Horizon Streaming 0.31: 61 chunków terenu, 13 chunków detali/POI/zasobów, horyzont 80 m i mgła graniczna; 56/56 headless, 11/11 visual i 5/5 benchmark/soak — gotowe;
- dalszy benchmark greedy meshing na finalnych modelach;
- ograniczenie draw calli;
- pooling;
- ustawienia Low/Medium;
- stabilność zapisu;
- onboarding;
- build Windows;
- 30-minutowe demo.

Definicja ukończenia: demo działa na laptopie docelowym bez krytycznych błędów i utrzymuje co najmniej 30 FPS w typowej scenie.

## Kolejność bez skrótów

Nie przechodź do pełnego proceduralnego świata przed ukończeniem walki na arenie. Nie modeluj wszystkich ras przed potwierdzeniem pipeline jednej postaci. Implementuj specjalizacje pionowo, zaczynając od migracji Warrior/Weapon Master do LMB–Rage–RMB. Każdy kolejny etap ma redukować ryzyko następnego.

Etap 0.36: działający co-op alpha host + jeden gość, ruch i obecność po ENet/UDP 7777 — gotowe lokalnie. Najbliższy krok: 15-minutowy test dwóch fizycznych komputerów w LAN, potem host-authoritative czas świata, przeciwnicy, walka i loot. Następnie pojemność rośnie etapami 2 → 4 → 8 z interest management; docelowy limit to host + siedmiu gości. Quest Journal UI może rozwijać się równolegle jako widok, ale synchronizacja questów wejdzie dopiero po walce, loocie i interakcjach zarządzanych przez hosta.

Po stabilizacji podstawowego co-opu następny etap świata łączy testową drogę między First Hearth i drugim hubem z fundamentem regionów. Droga nadal prowadzi wyłącznie wioska ↔ wioska. Następnie powstaje Verdant Forest: kolory zagrożenia, regionalny quest, waystone, dungeon, personal loot bossa i finał prowadzący dalej. Projekty są zapisane w `WORLD_ROADS_AND_LANTERNS.md` oraz `MYTHBOUNDS_VISION.md`; runtime pozostaje planowany.
