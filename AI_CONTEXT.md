# AI_CONTEXT — przekazanie projektu CubeForge

## Kanon klas po aktualizacji 2026-07-16

- Bazowy roster to 6 rodzin / 12 specjalizacji: Warrior (Weapon Master/Berserker), Shaman (Spirit Shaman/Elementalist), Priest (Priest of Light/Cult Priest), Mage (Phase Mage/Wizard), Ninja (Shinobi/Samurai), Wanderer (Hunter/Bard).
- Pełne zestawy broni, pasywek i 72 zdolności specjalizacji opisuje `docs/CLASS_COMBAT_DESIGN.md`; dane JSON i schema są z nim zsynchronizowane.
- LMB buduje zasób tylko po trafieniu, ładowany RMB zużywa 25–100, a z sześciu zdolności specjalizacji gracz przypisuje cztery. Fizyczna stamina ruchu jest osobna.
- Sterowanie ruchu: `Shift` sprint, `Space` skok, `MMB` unik/fikołek, `Ctrl` wspinanie.
- Warrior/Weapon Master ma kanoniczny runtime: trafiony LMB daje 14 Rage, RMB wydaje 25–100, a cztery sloty to Charge, Whirlwind, Guard Break i Weapon Guard. Shaman 0.39 używa tego samego kontraktu: trafiony LMB daje 10 Spirit, RMB wydaje 25–100, obie specjalizacje mają po 6 grywalnych zdolności i 4 aktywne sloty. Pozostałych klas nie wolno opisywać jako zaimplementowanych przed pionowym wdrożeniem i testami.
- Modeler publikuje kategorie `building/wall/roof/door/window/floor/furniture/lamp/road` do `data.building_assets`; kanon workflow i ograniczenia runtime są w `docs/BUILDING_EDITOR.md`.

## Jednozdaniowy opis

Mythbounds to voxelowe action RPG w Godot 4. CubeForge jest lekkim toolkitem projektu z autorskim edytorem modeli, data-driven systemem postaci i celem działania na Intel UHD 620.

## Stan repozytorium

- Mythbounds 0.39 uruchamia się w `scenes/main_menu.tscn`. Menu 0.38 pozostaje wejściem do Continue/New Journey/Co-op/Testing Grounds/Playground/Settings/Quit, a wydanie 0.39 dodaje kanoniczny runtime Shamana. QA: 66/66 Full, Shaman 59/59, integracja klas 45/45 i test wizualny na Intel UHD 620. Czytaj `docs/MAIN_MENU_038.md` oraz `docs/SHAMAN_RUNTIME_039.md`.
- Lokalne repo Git.
- Gałąź `main`.
- Brak remote i brak publikacji.
- Mythbounds 0.36 ma prawdziwy dwuosobowy co-op alpha przez ENet/UDP 7777. `CoopSession` synchronizuje ruch/nazwy, host waliduje klienta, a `CoopLobby` obsługuje Host/Join by IP. Dwuprocesowy loopback jest zielony. Stan świata klienta pozostaje zablokowany do czasu host-authoritative walki, lootu, interakcji i questów. To ograniczenie alpha; docelowy produkt obsługuje do 8 graczy (host + 7 gości), rozwijanych etapami 2 → 4 → 8 z interest management. Czytaj `docs/AI_HANDOFF_036.md` oraz `docs/NETWORK_ARCHITECTURE.md`.
- Finalny przenośny ZIP 0.36 ma 84 225 458 bajtów i SHA-256 `76093288BA60DD806C07608F886FEFA231782633F57A0C2DDB356B572F2CD5F1`. Czysta paczka przeszła dwuprocesowy test host/client, utworzyła oba zdalne proxy i zgłosiła 0 błędów skryptów. Pulpit jest podzielony na katalogi `00_START`–`07_SCREENSHOTY` oraz niedestrukcyjne `90_ARCHIWUM`.
- Trwałe założenie świata: wyłącznie wioski są połączone deterministycznym grafem dróg między krainami. Kapliczki, studnie, ruiny i dungeony pozostają dzikimi POI poza siecią. Drogi mają subtelną nawierzchnię, nieregularne szare obrzeże i rzadkie latarnie; mogą przechodzić przez niebezpieczne jaskinie/przełęcze. Limit to 8 najbliższych `OmniLight3D`, reszta używa emisji. Przed implementacją czytaj `docs/WORLD_ROADS_AND_LANTERNS.md`.
- Kanoniczna wizja po 0.36 znajduje się w `docs/MYTHBOUNDS_VISION.md`: eksploracja i walka w duchu Cube World Alpha, progresja klas/statystyk/profesji inspirowana klasycznymi MMORPG, lecz w pełni autorskie assety, nazwy i UI. Standardowa kraina ma jedną wioskę i główny dungeon, duża może mieć dwie odległe wioski oraz drugi opcjonalny dungeon. Pierwsze docelowe biomy to Verdant Forest, Gloamwood i Ashen Caldera.
- Docelowy HUD nie pokazuje poziomu przeciwnika. Używa szarego, zielonego, żółtego, pomarańczowego i czerwonego zagrożenia; przyjazny rozpoznany NPC jest niebieski. Pomarańczowy/czerwony cel może być przełamywany przez `pressure_combo`.
- Docelowa progresja obejmuje punkt co poziom, weapon skill 1–300, Defense 1–300 i sześć profesji. Śmierć odbiera wyłącznie część złota oraz XP bieżącego poziomu; nie obniża poziomu.
- Docelowy co-op używa wspólnego zwykłego dropu first-pick oraz osobnego `personal_loot_claim` każdego uczestnika przy skrzyni bossa.
- Narzędzia webowe działają lokalnie.
- Gotowa aplikacja Windows jest budowana jako pojedynczy `CubeForge.exe` przez Neutralinojs 6.8.0 i systemowy WebView2.
- CubeForge ma Animation Studio dla sztywnych części: profile `humanoid/creature/environment/custom`, oś czasu, presety idle/walk/run/jump/roll/attack/hurt/death/tree_sway, klatki pozycji/obrotu/skali oraz eksport w `animation_sets.clips`.
- Godot odtwarza te dane przez `CubeForgeAnimationPlayer`; nazwy ścieżek muszą odpowiadać nazwom dzieci `Node3D`, a test `cube_forge_animation_player_test.gd` sprawdza interpolację i pętlę.
- Mythbounds 0.35 używa `MythboundsQuestJournal`: wiele rozdziałów i NPC, stany `locked/available/active/ready_to_turn_in/completed`, save według ID oraz zdarzenia purchase/gather/place_camp/encounter. Referencyjny `first_hearth_preparations` ma pięć etapów i odblokowuje Scout’s Trail.
- CubeForge Desktop 0.29.0 ma 2 021 888 bajtów i SHA-256 `A8F38458BAF16A4760C07FFCF175F5EDE90CD6A893BA20C285BC1A3B09F28B0F`. Zachowuje **Zastąp w 3D** i dodaje pełny formularz questów wielu NPC oraz podsumowanie grafu. Walidacja i konsola przeszły z wynikiem 0 błędów.
- Godot 4.7 standard jest zainstalowany przenośnie w `C:\Users\Lenovo\Desktop\CubeForge\01_NARZEDZIA\Godot` i ma poprawny podpis cyfrowy.
- Projekt `godot/game` przeszedł pełne testy runtime: Purriańska Łąka, szczegółowy Purrian, Warrior i Shaman, cztery specjalizacje dostępne w prototypie, voxelowe stworzenia, questy, profesje, crafting, Zapomniany Gaj, Pradawny Strażnik, HUD, loot, XP i zapis.
- Benchmark 0.20 na Intel UHD 620 w OpenGL Compatibility: średnio/minimum 60 FPS przy 440 węzłach w scenie bazowej i 441 węzłach z aktywnym bossem; oba pomiary obejmują 360 klatek i zachowują próg 30 FPS.
- Modele z odwołaniem `cubeforge://models/<id>` są osadzonymi modelami voxelowymi. Nie zastępuj ich pustą ścieżką OBJ.
- Efekt mikstury, czas picia, możliwość ruchu, przerwanie obrażeniem i cooldown są niezależnymi ustawieniami.
- Tracker Excel istnieje w `tracking/`.
- Wersja 0.16 dodaje 5 strumieniowanych chunków, Zwiadowczynię Mirę, trzy zadania do przyjęcia i oddania, Stare Sanktuarium oraz Kamiennego Żuka.
- Wersja 0.17 dodaje schodkowy teren, sześć profesji, cztery zasoby zbierackie oraz zapis progresji i wyczerpania zasobów w save v3.
- Wersja 0.18 dodaje cztery stanowiska 3D, menu receptur z filtrowaniem i ilością, trzy kompletne pętle craftingu oraz offline respawn zasobów.
- Wersja 0.19 dodaje drugą grywalną klasę Shaman, modal `C`, dwie specjalizacje z dynamicznym trzecim slotem, osobny Spirit, kostur z recepturą, klasowe VFX, HUD oraz save v4 odtwarzany przez F9.
- Wersja 0.20 dodaje proceduralny Zapomniany Gaj, leniwie tworzony pojedynek z Pradawnym Strażnikiem, dwie fazy i telegraphy, HUD bossa, jednorazową nagrodę oraz save v5 odtwarzający stan dungeonu po F9.
- QA 0.20: 23 zestawy headless i 3 zestawy wizualne są zielone. Aplikacja desktopowa przeszła 128/128 kontroli na 24 zakładkach przy HTTP 200 i 0 błędów strony, konsoli, żądań lub odpowiedzi HTTP.
- Wersja 0.21 dodaje czwarty quest Miry, recepturę Amuletu Strażnika Gaju, dziesięć trwałych slotów wyposażenia, runtime statystyk, voxelowy wizual amuletu oraz save v6 i quest save v2.
- Widoczna nazwa gry to `Mythbounds`; CubeForge pozostaje nazwą narzędzi i formatu danych. Godot zachowuje dawny katalog użytkownika, aby nie utracić istniejących save’ów.
- QA 0.21: 26 zestawów headless i 4 zestawy wizualne są zielone. Desktop 0.21 przeszedł HTTP 200, 24/24 zakładki, test warstw modelera i zakończenie procesu przy 0 błędów konsoli.
- Wersja 0.22.0 dodaje leniwie budowany modal pełnego wyposażenia, sześć nowych przedmiotów, trzy receptury workbencha, rozszerzone nagrody Miry i rzadki drop Kamiennego Żuka. Schemat zapisu nie zmienił się: nadal obowiązuje save v6.
- QA 0.22 jest zielone: pełna macierz 26/26 headless i 8/8 graficznych/wydajnościowych, w tym 23 kontrole menu, 17 kontroli zawartości i 1025 losowań oraz audyt wizualny 1280×720. Benchmarki przez 360 klatek: baza 60/60 FPS przy 449 węzłach, aktywny boss 60/60 przy 450, menu 60/60 przy 587, w tym 78 węzłach podglądu. Desktop 0.22 przeszedł HTTP 200, 24/24 zakładki, generator postaci, regresję wyboru/scrolla warstw i 0 błędów lub ostrzeżeń konsoli. Finalny EXE ma 1 930 240 bajtów i SHA-256 `5A90A27576EA3F23AE5D9876F848FD0A420EED7277E43EE65C56854204772416`.
- Wersja 0.23.0 dodaje `MythboundsCombatBalance`, ograniczone zakresami stworzeń skalowanie health/damage/XP, testowy kontrakt podstawowego TTK obu klas, runtime bonusu biegłości, `allowed_classes` dla sprzętu i Nogawice Zielonego Szlaku w slocie `legs`. Save pozostaje v6.
- QA 0.23 jest zielone: 27/27 headless i 8/8 graficznych/wydajnościowych; `equipment_runtime_test.gd` ma 32/32, a `player_class_runtime_test.gd` 36/36. Na Intel UHD 620 wszystkie trzy pomiary przez 360 klatek osiągają średnio/minimum 60 FPS: baza 449 węzłów, aktywny boss 450, ekran wyposażenia 583. Desktop przeszedł 24/24 zakładki i zakończył się przy 0 błędów, ostrzeżeń oraz logów. Finalny EXE 0.23.0 ma 1 932 800 bajtów i SHA-256 `A7F07325AF230C4AB24F86E6E2C75C416ED2FF8CC2F782F12C83AD9EE8D9D1A8`.
- Wersja 0.24.0 dodaje angielskie Adventure Menu pod `P`, strony Character/Professions, przejście do Equipment, sześć profesji 1–100 z First Aid oraz katalog stabilnych kluczy lokalizacji. CubeForge normalizuje stare projekty i usuwa historyczne Tailoring.
- QA 0.24: 28/28 headless i 10/10 graficznych/wydajnościowych; Adventure Menu 21/21, konsystencja danych profesji zielona. Intel UHD 620: baza/boss/menu 60 FPS. EXE 0.24.0 ma 1 934 848 bajtów i SHA-256 `CAC69F7D86390575271E3192FCC4C34CADDF6AD3E062E53893A55B0C8EAC0480`; ukryty gate portu wymaga jeszcze ręcznego powtórzenia.
- Wersja 0.25.0 dodaje First Hearth: data-driven rasową wioskę Purrian w chunku `(-3, 2)`, 5 MultiMesh, 6 zgrubnych kolizji, czterech usługodawców, fizyczne kowadło, trwałe poznawanie receptur, GameState save v7 i ProfessionSystem save v2.
- Wersja 0.26.0 dodaje strumieniowany loose stone/firewood, Campfire/Travel Bedroll/Trail Tent, placement 3D, WorldClock, sen `5×`, GameState save v8 oraz pięciu mieszkańców First Hearth z Mirą jako stabilnym giverem/turn-in NPC.
- QA 0.26 jest zielone: 47/47 headless, 8/8 visual i 5/5 benchmark/soak. Średnie pomiary: świat 133,8 FPS przy 525 węzłach, dungeon 134,6/526, Equipment Menu 134,6/659 i First Hearth 130,7/581 z 5 mieszkańcami.
- Wersja 0.27.0 dodaje kolekcję `rest_encounters`, deterministyczne kontrole podczas snu, biomowe przebudzenie przez Kamiennego Żuka, lekki patrol Warrior/Hunter/Mage oraz GameState save v9 odporny na reroll i duplikację po F9.
- QA 0.27 jest zielone: 52/52 headless, 9/9 visual i 5/5 benchmark/soak. Średnio: świat 132,6 FPS przy 526 węzłach, dungeon 127,5/527, Equipment Menu 134,3/660 i First Hearth 124,8/582 z 5 mieszkańcami. Desktop przeszedł HTTP 200, 28/28 zakładek, regresję wyboru/scrolla 52 warstw oraz 0 błędów i ostrzeżeń konsoli. EXE ma 1 971 712 bajtów i SHA-256 `8378DC86AE90C7971090BA0CE8EEC399AD0BA90048228188549AC30D9A9F1BDB`.
- Poprawka po QA 0.27 odwraca indeksy quadów `CubeForgeSteppedTerrain` do clockwise winding Godota. Wcześniej kolizja działała, ale górne powierzchnie ziemi znikały przez back-face culling. `terrain_streaming_test.gd` zawiera trwałą kontrolę widocznego windingu.
- Wersja 0.28.0 dodaje `MythboundsAtmosphere`: proceduralny skybox, zależną od czasu paletę, lekką mgłę dystansową, radiance 128 i lokalny blend Zapomnianego Gaju. Kamera TPP ma `far=90`. QA: 53/53 headless, 9/9 visual i 5/5 benchmark/soak; UHD 620 utrzymuje średnio 124,9 FPS w świecie i dungeonie.
- Wersja 0.31.0 dodaje Horizon Streaming: romb terenu o promieniu 5 (61 chunków, 10 chunków szerokości, 80 m horyzontu) oraz osobny romb detali, POI i luźnych zasobów o promieniu 2 (13 chunków). Mgła dzienna ma gęstość 0.012, kamera nadal `far=90`, a odległa wioska ładuje się dopiero po wejściu do strefy detali.
- QA 0.31 jest zielone: 56/56 headless, 11/11 visual i 5/5 benchmark/soak. Intel UHD 620: świat 133,8 FPS przy 873 węzłach, dungeon 134,1/876, Equipment Menu 128,6/815 i First Hearth 134,6/931. Dedykowany `world_horizon_test.gd` przechodzi 11/11, a `world_horizon_visual_test.gd` zapisuje dowód PNG.
- Wersja 0.32 wdraża autorski asset `drzewo_bazowe` z CubeForge do Purriańskiej Łąki. Model ma 17 195 voxeli i cztery kolory; importer prekompiluje 2 347 quadów greedy, a Godot tworzy 14 082 wierzchołki i współdzieli mesh przez MultiMesh. Drzewa mają skalę 1,35–1,70 i około 5,8–7,3 m wysokości.
- QA 0.32: 58/58 headless, wizualne potwierdzenie świata i 5/5 benchmark/soak. `world_tree_asset_test.gd` przechodzi 11/11, a budowa cache’owanego mesha trwa około 26–52 ms.
- Repo ma wspólny runner `scripts/test_game.cmd` / `test_game.ps1` z trybami Quick, Full, Visual, Benchmark i All. Praktyczna instrukcja tworzenia modeli i danych zaczyna się w `README_TWORCY.md`.
- Klawisz `B` otwiera Camp Menu. Placement potwierdza `E`, LPM lub Enter; Esc anuluje. Ognisko otwiera crafting, a śpiwór/namiot po zmroku uruchamiają odpoczynek do 06:00.
- QA 0.25 jest zielone: 39/39 headless i 11/11 graficznych/wydajnościowych. Intel UHD 620 utrzymuje 60/60 FPS: baza 452 węzły, dungeon 453, Equipment Menu 586 z podglądem 76 oraz First Hearth 501 z 4 mieszkańcami.
- W 0.25 prototypowy skrót `C` nie jest obsługiwany w normalnej pętli gry. Gracz zmienia specjalizację u trainera w First Hearth; API starego modala pozostaje wyłącznie dla testów i narzędzi deweloperskich.
- Finalny CubeForge EXE 0.25.0 ma 1 952 256 bajtów i SHA-256 `038860540AAD9AE21AA40D066362860AA75E676C8EA0788B95064271FF664744`.
- Kierunek 0.37+ zaczyna się od fizycznego testu co-opu, host-authoritative czasu, przeciwników, walki oraz lootu. Następnie powstaje pierwsza pełna kraina Verdant Forest z regionalnym questem, waystone, dungeonem i finałem prowadzącym dalej. Szczegóły: `docs/MYTHBOUNDS_VISION.md`.
- Trainer 0.25 zmienia specjalizację w aktywnej klasie, Recipe Merchant utrwala vendor-only recipe, General Merchant sprzedaje zapasy, a Blacksmith kieruje do fizycznego kowadła. Wyniki kontroli snu 0.27 zapisują się w `world_state.rest_encounters`.
- Godot MCP z repozytorium Coding-Solo jest przypięty do commita `1209744` i zainstalowany lokalnie na Pulpicie; konfiguracja zaczyna działać po restarcie Codexa.

## Co działa

### Centrum danych

- CRUD dla danych rozgrywki oraz gotowych wyglądów postaci.
- Autozapis localStorage.
- Import/eksport całego projektu JSON.
- podgląd konfliktów i scalanie projektu: zachowaj bieżące, nadpisz konflikty, tylko modele albo pełne zastąpienie;
- Asset Studio z miniaturami, kategoriami, użyciami i otwieraniem assetu w Modelerze;
- trzy lokalne migawki historii oraz ostrzeżenia przed usunięciem używanego rekordu;
- Walidacja ID i referencji.
- Starter o spójnych powiązaniach.
- Generator promptu dla AI.
- Generator postaci.

### Desktop

- własne okno Windows;
- pojedynczy EXE około 2 MB;
- zasoby centrum i modelera osadzone w pliku;
- stały port 59321 dla trwałego localStorage;
- bez bundlowania Chromium;
- niepodpisany cyfrowo — możliwe ostrzeżenie SmartScreen.

### Modeler

- siatki 8/16/24/32/40/48/64/96 oraz wysokość do 192;
- profile: mały asset 16×16×32 (`voxel_scale=0.10`), postać 24×24×48 (`0.06`), Postać HD 32×32×64 (`0.04`), środowisko 48×48×96 (`0.05`), środowisko HD 64×64×128 (`0.05`) i eksperymentalny 96×96×192 (`0.04`);
- dodawanie, usuwanie, pobieranie koloru, malowanie i wypełnianie;
- symetria X/Z;
- paleta i własny kolor;
- undo/redo;
- grupowanie, izolowanie, obracanie, przesuwanie i wyciąganie warstw;
- podgląd izometryczny;
- dokładny preset Postać chibi HD (głowa stanowi około 44% wysokości, duże oczy z refleksami, mały uśmiech, rumieńce, miękka fryzura, krótkie nogi i jasny strój), a także presety drzewa i platformy;
- preset **Purrianin HD**: granatowe futro, kocie uszy, segmentowy ogon, szalik i płaskie świetliste oczy; baza bez pancerza;
- autozapis;
- JSON i OBJ + MTL.
- kategorie drzewa, skały, chmury, rośliny, budynki, teren i efekty; presety drzewa/skały/chmury oraz generator sześciu brył.
- licznik budżetu voxeli i przybliżonej liczby trójkątów; profile 64/96 wymagają szczególnej ostrożności na laptopie docelowym.
- narzędzie Zaznacz oraz kopiowanie/wklejanie prostokątnego fragmentu między warstwami.
- publikowanie osadzonego modelu jako broni, pancerza, mikstury lub innego przedmiotu.
- malowanie w podglądzie 3D: pojedynczy voxel lub cała połączona ścianka; przeciągnięcie obraca bez malowania.
- narzędzie Kształty na siatce 2D: linie, prostokąty, kwadraty i koła z podglądem, usuwaniem PPM, undo oraz symetrią.
- publikowanie modeli jako ciało, twarz, fryzura albo kompletny model postaci bez tworzenia przypadkowego przedmiotu.
- biblioteka 220 lekkich slotów: 20 ciał, 100 twarzy i 100 fryzur dla pięciu ras.
- model JSON w wersji 5 zapisuje `voxel_scale`; Godot używa skali assetu, jeśli wywołanie nie poda jawnego nadpisania.

### Dane startera

- 5 ras;
- 6 rodzin klas;
- 12 specjalizacji;
- 14 małych drzewek;
- 29 traitów;
- 52 umiejętności;
- 21 przedmiotów, w tym dwie mikstury, bandaż, bronie obu klas i komplet pierwszych slotów wyposażenia;
- 3 stworzenia;
- 2 biomy;
- 3 loot tables;
- 9 receptur;
- 1 quest;
- 1 zestaw animacji.

### Godot bridge i pionowy wycinek

Wersja 0.15 zamyka pierwszą kompletną pętlę. `PurrianAvatarBuilder` tworzy 2 sylwetki, 20 twarzy, 20 fryzur i moduły wyposażenia. `WarriorAbilityController` obsługuje Potężne cięcie, Taniec ostrzy, Okrzyk bojowy oraz specjalizację `warrior_blademaster`. `PurrianMeadowBuilder`, `ForestSlimeVisual` i `QuestManager` tworzą biom, przeciwnika i zadanie 0/3 z zapisem. Szczegóły: `docs/VERTICAL_SLICE_015.md`.

`kostka_database.gd` potrafi:

- wczytać i zindeksować paczkę JSON;
- pobierać rekordy po typie i ID;
- parsować listy CSV;
- naliczać traity;
- obliczać XP;
- składać postać z rasy, płci, klasy, specjalizacji i poziomu;
- losować loot.
- naliczać postęp biegłości broni i profesji;
- sprawdzać oraz wykonywać receptury atomowo;
- losować warianty przedmiotów z kontrolowanych pul afiksów.
- budować voxelowy `ArrayMesh` i tworzyć model przedmiotu;
- rozwiązywać sloty wyglądu i składać `Node3D` postaci z ciała, twarzy i fryzury;
- zwracać parametry czasowego użycia mikstur, jedzenia i bandaży.
- łączyć sąsiadujące powierzchnie tego samego koloru przez greedy meshing.

Przedmioty losowe zawsze zachowują `base_item_id`. Afiksy muszą przejść filtry tagów i poziomu. Receptury odwołują się wyłącznie do istniejących rekordów `items`.

`godot/game` zawiera działającą arenę TPP z dwiema klasami. Warrior walczy mieczem i korzysta ze staminy, a Shaman używa kostura, Spiritu, leczenia i magii dystansowej. Obie klasy zachowują fizyczną staminę potrzebną do uniku. Kompletne opublikowane assety Purrian są automatycznie używane zamiast placeholdera.

Wersja 0.18 zamyka pierwszą użytkową pętlę rzemiosła w świecie. `alchemy_table`, `anvil_forge`, `first_aid_kit` i `campfire_workbench` otwierają menu ograniczone do receptur danego stanowiska. Lista pokazuje wymagania profesji, poziomu i składników, obsługuje liczbę wytwarzanych sztuk oraz działa myszą i klawiaturą. Dostępne przepływy to gałęzie → drewniany miecz, len → bandaż oraz zioła + fiolka → mikstura. Bandaż przywraca 35 HP; szybkie użycie preferuje leczenie przed wyposażeniem broni.

Stan punktów zbierania ma wersję 2 i zapisuje timestamp. Przy wczytaniu system nalicza maksymalnie 30 dni czasu offline. Cofnięty zegar daje 0 sekund postępu zamiast ujemnego lub zawyżonego respawnu.

Wersja 0.19 dodaje modal `C`, który pauzuje świat i pozwala wybrać Warriora albo Shamana wraz ze specjalizacją. Przywoływacz Duchów otrzymuje w trzecim slocie Echo przodków, a Tkacz Burz — Łańcuch błyskawic. Pocisk ducha, Totem odnowy, kostur i krótkotrwałe voxelowe VFX tworzą kompletny styl drugiej klasy. Receptura `kostur_z_galezi` łączy klasę z istniejącym zbieraniem i warsztatem.

Save v4 zapisuje prawidłową parę klasa–specjalizacja i migruje starsze zapisy. F9 przebudowuje kontroler, statystyki, zasób, HUD i wygląd klasy bez utraty questów, profesji, świata ani ekwipunku. Specjalizacje są w 0.19 celowo dostępne od poziomu 1 do testów porównawczych; docelowy próg pozostaje na poziomie 10.

Pełna weryfikacja 0.19 obejmuje 20 zielonych zestawów testów. Soak utrzymał 419 węzłów, a benchmark Intel UHD 620 osiągnął średnio 59,5 FPS i minimum 57 FPS przy 419 węzłach oraz 360 klatkach pomiaru. Gotowa aplikacja desktopowa przeszła 128/128 kontroli na 24 zakładkach bez błędów strony, konsoli, żądań ani odpowiedzi HTTP.

Wersja 0.20 buduje deterministyczny `zapomniany_gaj` jako lekki układ 17 węzłów: trzy grupy MultiMesh dla posadzki, ruin i mchu oraz osiem uproszczonych kształtów kolizji. Region dungeonu spłaszcza teren areny i wyklucza dekoracje chunków bez usuwania ich mesha ani kolizji. Boss nie istnieje przed odkryciem lokacji. Pierwsze wejście tworzy dokładnie jednego `pradawny_straznik`; ponowne wejścia nie duplikują instancji, a zwycięski zapis blokuje odrodzenie.

Pradawny Strażnik ma co najmniej 300 voxeli zgrupowanych w pięciu draw groups. W pierwszej fazie korzysta z zapowiadanego okręgu Runicznego uderzenia, a w drugiej naprzemiennie dodaje pas Promienia strażnika. Punkt leash odpowiada markerowi areny. HUD pokazuje się już przy telegraphie, aktualizuje zdrowie i fazę, a po zwycięstwie znika.

Save v5 przechowuje zbiór pokonanych bossów. `complete_unique_encounter()` w jednej operacji oznacza zwycięstwo i przyznaje `rdzen_straznika`, 360 XP oraz 40 złota; ponowne wywołanie nie emituje drugiego zdarzenia ani nie powiela nagród. F9 rekoncyliuje runtime z zapisem: przy zapisie sprzed zwycięstwa zastępuje żywą instancję świeżym bossem o pełnym zdrowiu w fazie 1, a przy zapisie po zwycięstwie usuwa go.

Weryfikacja Godota 0.20 obejmuje 23 zielone zestawy headless i 3 zielone zestawy wizualne. Nowy `dungeon_exclusion_test` przechodzi 5 kontroli wykluczenia dekoracji i spłaszczenia terenu. Soak utrzymał 440 węzłów wobec limitu 470. Benchmark bazowy i benchmark z aktywnym bossem osiągnęły średnio/minimum 60 FPS na Intel UHD 620 w OpenGL Compatibility przy odpowiednio 440 i 441 węzłach oraz 360 klatkach pomiaru. Desktop: HTTP 200, 128/128 kontroli, 24 zakładki i 0 błędów strony, konsoli, żądań lub odpowiedzi HTTP.

Wersja 0.21 zamyka pętlę wyposażenia. Czwarty quest Miry `mira_straznik_gaju` wymaga pokonania `pradawny_straznik`. Boss daje unikalny `rdzen_straznika`; oddanie zadania daje 220 XP, 55 monet, 2 `ruda_zlota` i 4 `material_lniany`. Razem z wcześniejszymi nagrodami łańcucha gracz ma 3 rudy oraz 6 lnu. Przy kowadle receptura poziomu 1 Kowalstwa zużywa ten komplet i atomowo tworzy `amulet_straznika_gaju`.

Quest save v2 migruje ukończony stary łańcuch trzech zadań do dostępnego czwartego zadania. Jeśli wczytany stan świata już zawiera zwycięstwo nad bossem, aktywny quest jest retroaktywnie oznaczany jako gotowy dokładnie raz. Oddanie korzysta z `apply_quest_reward()`, a stan questa, XP, monety i materiały trafiają do tego samego autosave.

Save v6 przechowuje sloty `weapon`, `off_hand`, `head`, `chest`, `hands`, `legs`, `feet`, `amulet`, `ring_1` i `ring_2`. Stare pole `armor` migruje do `chest`, a stary Shaman z posiadanym kosturem otrzymuje go jako aktywną broń. Nieprawidłowe zdublowanie jednego egzemplarza przedmiotu w wielu slotach nie może pomnożyć statystyk.

Pierwszy przedmiot pasujący do pustego slotu może założyć się automatycznie. `V` przełącza posiadane amulety. Amulet Strażnika ma proceduralny voxelowy wizual na piersi i wpływa na Staminę, Agility, klasowo ważoną moc, pancerz, Versatility oraz regenerację wynikającą ze Spiritu. HUD plecaka pokazuje broń, amulet, obrażenia, pancerz, ruch i moc klasy.

Benchmarki 0.21 na Intel UHD 620 w OpenGL Compatibility osiągają średnio/minimum 60 FPS przez 360 klatek: 447 węzłów w scenie bazowej i 448 z aktywnym bossem. Pełny rerun 26 testów headless i 4 testy wizualne są zielone. Gotowy EXE 0.21 przeszedł HTTP 200, 24/24 zakładki, kontrolę modelera i warstw oraz 0 błędów konsoli.

W 0.22 `EquipmentMenu` jest modalnym ekranem 1200×670 otwieranym i zamykanym przez `I`. Pokazuje dziesięć slotów, tylko posiadane przedmioty zgodne z aktywnym slotem i klasą, bezpośrednie różnice statystyk, snapshot statystyk runtime oraz osobny podgląd Purrianina 3D. `Tab` przenosi fokus, Enter aktywuje wybraną kontrolkę, Delete/Backspace zdejmuje aktywny przedmiot, a Esc zamyka ekran. Otwarcie pauzuje świat i uwalnia mysz; zamknięcie usuwa ciężkie drzewo UI, więc zamknięte menu nie zwiększa stałego budżetu sceny. Mutacje przechodzą przez `GameState` i wykonują autosave.

Nowa pula 0.22 to `totem_srebrnego_laka`, `kaptur_zwiadowcy_miry`, `pancerz_kamiennego_zuka`, `karwasze_runicznego_szlaku`, `buty_purrianskiego_tropiciela` i `pierscien_kamiennego_szlaku`. W 0.23 dołącza `nogawice_zielonego_szlaku`: skórzany wspólny przedmiot obu grywalnych klas, 1 armor, 2 Stamina i 4 Versatility rating, o wadze 5% w tabeli slime’a. Ma nakładkę proceduralną w grze i podglądzie 3D.

`MythboundsCombatBalance.resolve_enemy_stats()` ustala poziom stworzenia przez `clamp(player_level, level_min, level_max)`, a następnie potęgowo skaluje bazowe health, damage i XP współczynnikami z danych. Slime i Żuk używają wzrostu 18%/10%/12%, Strażnik 14%/8%/10%. Stworzenie nie rośnie poza autorskim maksimum.

Nowa instancja rozwiązuje skalowanie przy spawnie. Zwykły awans nie zmienia żyjącego przeciwnika, ale F9 jawnie wywołuje `refresh_scaled_stats(GameState.level)` dla wszystkich aktywnych wrogów i zachowuje ich bieżący procent HP. Fallbacki szarży, Runicznego uderzenia i Promienia są liczone od bazowego damage z danych i mnożone dokładnie raz, więc kolejne F9 nie kumulują skalowania.

Kontrakt TTK 0.23 mierzy pełne okno akcji `hits × attack_interval`, bez zdolności: slime 3–4,5 s, Żuk 6–10 s, Strażnik poziomu 5 40–60 s dla Warriora i Shamana, z maksymalnie 30% różnicy na bossie. To baza regresyjna, nie obietnica identycznego DPS specjalizacji.

Biegłość broni realnie mnoży obrażenia ataków podstawowych i zdolności. Miecze dają 0,05% obrażeń za punkt, kostury 0,04%, do 300 punktów; HUD i ekran wyposażenia pokazują efektywne obrażenia oraz bonus. `allowed_classes` ogranicza miecz, kostur i totem przed liczeniem statystyk i equipem. Zmiana klasy i import save sanitizują niezgodne aktywne sloty bez usuwania przedmiotów z `inventory`; `equip_first_weapon()` pomija niezgodne kandydatury, a `Player._current_weapon_skill()` odrzuca nawet surowy niezgodny wpis, więc nie daje on ataku, biegłości ani obrażeń.

Obie kopie loadera — `godot/addons/kostka_forge/kostka_database.gd` i `godot/game/addons/kostka_forge/kostka_database.gd` — muszą zachować parytet: obsługują `allowed_classes` i cache sparsowanych wpisów tabel lootu, czyszczony przy przebudowie indeksów.

Skrypty przechodzą parser i testy Godot 4.7. Test uruchamia się przez `--headless --path godot/game --script res://tests/smoke_test.gd`.

## System postaci

Postać = rasa + wariant male/female + body type 1/2 + twarz 1–20 + fryzura 1–20 + klasa + opcjonalna specjalizacja + poziom + sprzęt + traity.

Assety wyglądu są przechowywane jako modele w `assets.models`, natomiast `assets.character_parts` trzyma wyłącznie slot i `model_ref`. Gotowe kombinacje zapisuje `data.character_looks`. Nie twórz 200 kopii pełnej postaci.

Wszystkie moduły jednej postaci powinny korzystać z profilu **Postać HD**, wspólnego układu 32×32×64 i skali `0.04`. Większa przestrzeń jest limitem roboczym, nie nakazem wypełnienia każdego pola. Cel początkowy to około 2–8 tys. voxeli na złożoną postać; po pierwszym benchmarku należy rozważyć greedy meshing lub atlas kolorów.

Domyślny kierunek sylwetki to przyjazne, autorskie chibi voxelowe: głowa około 40–45% całej wysokości, krótki tułów i nogi, duże oczy z jasnymi refleksami, mały uśmiech, rumieńce i łagodne pastelowe palety. Kamera **Przód** patrzy na stronę `-Z`, zgodnie z kierunkiem forward w Godot.

Statystyki mają dwa poziomy: efekt uniwersalny dla każdej postaci oraz wagę zależną od profilu klasy. Nigdy nie zeruj Agility, Strength ani Intellect tylko dlatego, że nie są główną statystyką klasy. Szczegóły i wzory znajdują się w `docs/STATS_AND_ARMOR.md`.

Rasy:

- Purrianie — Koci instynkt; pierwsza autorska rasa i domyślny wybór startera;
- Człowiek — Adaptacja;
- Elf — Sokoli wzrok;
- Krasnolud — Kamienna skóra;
- Ork — Wojenny zapał.

Klasy:

- Shaman;
- Priest;
- Mage;
- Warrior;
- Berserker;
- Ninja;
- Hunter.

Każda klasa ma 2 specjalizacje. Specjalizacja odblokowuje się domyślnie na poziomie 10. Ma własną pasywkę, aktywną umiejętność i drzewko maksymalnie 5 punktów.

## Techniczne priorytety

1. Dodać trwałe różnice chunków i punkty zainteresowania ładowane razem z terenem.
2. Rozwinąć loot i finalne modele wyposażenia kolejnych ras bez mnożenia wyjątków w kodzie.
3. Przeprowadzić sesyjny balans zdolności, leczenia i przeżywalności ponad podstawowym kontraktem TTK.
4. Dopiero potem rozpocząć trzecią grywalną klasę.

## Czego nie robić teraz

- nie dodawać wszystkich 10–20 biomów przed ukończeniem pierwszej pełnej krainy;
- nie implementować siedmiu klas równolegle;
- nie kopiować 1:1 UI, nazw, assetów ani muzyki Cube World lub WoW;
- nie dodawać swobodnego kopania ani ścinania drzew;
- nie dodawać gemów przed stabilnym generatorem afiksów i migracją slotów;
- nie pozwalać klientowi co-op zatwierdzać obrażeń, lootu, XP, questów ani progresji biegłości;
- nie budować wielkiego drzewka z dziesiątkami premii `+1%`;
- zaawansowanych shaderów;
- lokalnego modelu AI;
- migracji do C#;
- publikacji repo bez zgody.

## Znane ryzyka

- Zintegrowana grafika ogranicza draw calle, cienie i zasięg widzenia.
- Naiwny voxel mesh może mieć zbyt wiele ścian i materiałów.
- OBJ z osobnym materiałem dla każdego koloru może wymagać optymalizacji.
- Proceduralny świat może blokować główny wątek.
- Specjalizacje mogą stać się wyłącznie modyfikatorami liczb zamiast zmieniać styl.
- Ręczne utrzymanie JSON i Excela może doprowadzić do rozjazdu danych.

## Najbliższe decyzje

- wynik 15-minutowego testu dwóch fizycznych komputerów oraz zakres poprawek transportu;
- dokładny format host-authoritative przeciwników, obrażeń i `personal_loot_claim`;
- wymiary standardowej i dużej krainy oraz ostateczny próg dystansu dwóch wiosek;
- progi kolorów zagrożenia i krzywa przełamywania `pressure_combo` dla różnych szybkości broni;
- tempo wzrostu i limit efektu Defense;
- ostateczna kara śmierci po testach 3% złota i 5% XP bieżącego poziomu;
- pierwszy kontrakt wspinania i stamina ruchowa;
- moduły oraz walidacja proceduralnego dungeonu Verdant Forest;
- reprezentacja terenu na minimapie 3D przy budżecie UHD 620;
- czy Excel pozostaje trackerem, czy powstaje synchronizator JSON ↔ XLSX.

## Definicja pionowego wycinka

Drużyna od 1 do 8 graczy wchodzi do Verdant Forest jako Purrianie, znajduje wioskę i waystone, rozpoznaje patrol, zbiera zasoby, rozwija profesję oraz biegłość, rozstawia obóz, pokonuje skalowane regionalne zagrożenie i główny dungeon, odbiera osobisty loot bossa i dostaje prowadzenie do kolejnej krainy. Śmierć nie obniża poziomu, save/reconnect zachowuje stan, klient utrzymuje co najmniej 30 FPS na Intel UHD 620, a host przechodzi stress test przy 2, 4 i 8 graczach.

## Living Regions 0.33

- `danger_regions` definiuje cztery pierścienie odległości i poziomów świata.
- `world_resources` definiuje rośliny, źródła i studnię; nie dodawaj wyjątków per zasób do `game.gd`.
- `CubeForgeStreamedWorldResources` reaguje na `chunk_detail_loaded/unloaded` i ma pozostać bez `_process`.
- wymagane pojemniki są kontraktem `required_items` + `consume_required_items` w `CubeForgeGatheringResourceNode`;
- save v10 przechowuje `world_state.regional_resources` związany z seedem świata;
- przeciwnik przecina poziom regionu z autorskim zakresem stworzenia, a korekta poziomu gracza jest ograniczona;
- następny pionowy wycinek: taktyka patroli, nie kolejny odizolowany system.

## Coordinated Patrols 0.34

- `MythboundsPatrolTacticsController` jest jedynym wspólnym decydentem trzyosobowej grupy i pracuje co 0,25 s;
- członkowie nadal odpowiadają lokalnie za ruch i atak, ale target oraz mode `engage/retreat` pochodzą z kontrolera;
- `rest_encounters.patrol_loadouts` ma format `class_id, tactical_role, ability|ability`;
- startowy skład to Warrior/Vanguard, Hunter/Skirmisher i Mage/Artillery;
- odwrót uruchamia średnie HP 28% lub pozostanie jednego członka, trwa najwyżej 8 s i nie daje nagrody za uciekinierów;
- role są kodowane małym voxelem nad głową w istniejącym szóstym MultiMesh group;
- etap 6A jest ukończony; następny wycinek ma łączyć istniejące systemy w quest chain First Hearth.

## First Hearth Quest Chain 0.35

- `quest_journal.gd` zastępuje w głównej scenie sztywny kontroler jednego NPC, zachowując import starszego save’u po ID;
- rozdział `first_hearth_preparations` prowadzi Mira → Sela → Nim → obóz → Mira;
- startowe 6 gold i nagrody rozdziału finansują Empty Flask oraz Travel Bedroll bez losowego dropu;
- każdy service NPC ma runtime marker `!` albo `?`, a interakcja questowa nie blokuje sklepu, jeśli cel nadal jest w toku;
- QA: 64/64 Full, 14/14 Visual, 7/7 Benchmark/Soak; integracja rozdziału 32/32;
- następny priorytet: natywny ekran Quest Journal w Adventure Menu z przypinaniem i czytelnym routingiem NPC.

## Pliki obowiązkowe przed zmianą

- `README.md` — szybki obraz całości;
- `AGENTS.md` — zasady pracy;
- `docs/INDEX.md` — routing dokumentacji;
- `docs/ROADMAP.md` — aktualny etap;
- `docs/DECISIONS.md` — ustalenia;
- właściwy dokument tematyczny.
