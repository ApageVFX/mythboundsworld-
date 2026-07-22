# CubeForge

**Mythbounds** jest voxelową grą action RPG 3D, a **CubeForge** to lokalny zestaw narzędzi używany do jej tworzenia. Gra ma oferować proceduralny świat, eksplorację, walkę, klasy, specjalizacje, rozwój postaci, przedmioty, crafting i questy. Projekt czerpie inspirację z dawnych voxelowych RPG, ale nie kopiuje ich nazw, kodu ani assetów.

Modeler CubeForge zawiera także edytor budynków: profil 64×64×96, presety domu/ściany/dachu/drzwi/okna/lampy oraz osobne kategorie modułów publikowanych do biblioteki świata. Instrukcja: `docs/BUILDING_EDITOR.md`.

Projekt jest przygotowany z myślą o laptopie:

- Intel Core i5-8365U;
- 16 GB RAM;
- Intel UHD Graphics 620;
- ekran 1366×768;
- około 60–67 GB wolnego miejsca.

> Chcesz poznać kierunek gry? Zacznij od [kanonicznej wizji Mythbounds](docs/MYTHBOUNDS_VISION.md). Do tworzenia modeli i danych użyj [README twórcy — START HERE](README_TWORCY.md), a następnie [pełnego workflow twórcy](docs/CREATOR_WORKFLOW.md).

## Aktualny stan

Gotowe i przetestowane:

- **Shaman Combat 0.39**: wspólna pętla trafiony LMB → Spirit → ładowany RMB, cztery aktywne sloty, 12 grywalnych zdolności dwóch specjalizacji, ograniczone totemy i reakcje żywiołów;
- **Main Menu 0.38**: angielskie menu startowe z lekkim tłem voxelowym, Continue/New Journey/Co-op/Testing Grounds/Playground, trwałymi ustawieniami audio i obrazu oraz bezpośrednimi skrótami CLI dla testerów;
- **Co-op Alpha 0.36**: przenośna paczka dla hosta i jednego gościa, bezpośrednie IP, ENet/UDP 7777, wersjonowany handshake oraz synchronizacja ruchu, obrotu, nazw i obecności; host zachowuje wyłączność na zapis i stan świata;
- QA 0.36: 65/65 Full, 14/14 Visual, 7/7 Benchmark/Soak oraz czysty dwuprocesowy test finalnej paczki host/client z 0 błędów skryptów; wariant Hamachi/VPN używa wirtualnego IPv4 hosta i nie używa `localhost` między komputerami;
- rozszerzenie **First Hearth Quest Chain 0.35**: pięć data-driven zadań wielu NPC łączących zakup Empty Flask, studnię, regionalne zioło, Travel Bedroll i obronę przed skoordynowanym patrolem;
- rozszerzenie **Coordinated Patrols 0.34**: wspólny cel, role Vanguard/Skirmisher/Artillery, data-driven abilities, Shield Wall, kontrola dystansu i grupowy odwrót jednego lekkiego patrolu;
- rozszerzenie **Living Regions 0.33**: cztery pierścienie zagrożenia, rośliny Herbalism 1/15/30/50, naturalne źródła i studnia First Hearth napełniające Empty Flask, regionalne skalowanie przeciwników, save v10 oraz edytowalne rekordy w CubeForge;

- centrum danych CubeForge działające jako samodzielna aplikacja Windows;
- kompletny pierwszy pionowy wycinek Godot: Purriańska Łąka, szczegółowy Purrian Warrior/Weapon Master, kamera TPP, LMB–Rage–ładowany RMB, cztery aktywne zdolności, przyjazny slime, quest, loot, XP, plecak i zapis;
- rozszerzenie **Otwarty Szlak 0.16**: 5 strumieniowanych chunków, Zwiadowczyni Mira, trzy zadania z dialogiem, Stare Sanktuarium i Kamienny Żuk z szarżą;
- rozszerzenie **Szlak Rzemieślników 0.17**: schodkowy teren FastNoiseLite, 6 profesji wspólnych dla klas oraz zbieralne złoże, zioło, drzewo i łowisko;
- rozszerzenie **Warsztat Polowy 0.18**: cztery voxelowe stanowiska 3D, menu receptur, wytwarzanie partii przedmiotów oraz respawn zasobów uwzględniający czas offline;
- rozszerzenie **Ścieżki Żywiołów 0.19**: drugi grywalny Shaman, modal wyboru klasy i specjalizacji pod `C`, osobny Spirit, kostur, lekkie VFX oraz zapis klasy w save v4;
- rozszerzenie **Zapomniany Gaj 0.20**: pierwszy proceduralny dungeon, budzący się dopiero po wejściu Pradawny Strażnik, dwufazowa walka z czytelnymi telegraphami, HUD bossa i jednorazowa nagroda w save v5;
- rozszerzenie **Dziedzictwo Strażnika 0.21**: czwarte zadanie Miry, pełna pętla rdzeń bossa → materiały → kowadło → Amulet Strażnika Gaju, dziesięć slotów wyposażenia, statystyki runtime i save v6;
- rozszerzenie **Szafa Wędrowca 0.22**: pełny modal wyposażenia z dziesięcioma slotami, porównaniem przedmiotów, zakładaniem i zdejmowaniem, podglądem postaci 3D oraz sześcioma nowymi elementami lootu;
- rozszerzenie **Równowaga Szlaku 0.23**: ograniczone poziomem stworzenia skalowanie zdrowia, obrażeń i XP, mierzalne okna TTK Warriora/Shamana, działający bonus biegłości broni, ograniczenia klasowe broni oraz pierwsze nogawice;
- rozszerzenie **Dziennik Wędrowca 0.24**: angielskie Adventure Menu pod `P`, strony Character/Equipment/Professions, sześć profesji 1–100 z First Aid oraz wspólny katalog nazw gameplayu;
- rozszerzenie **First Hearth 0.25**: pierwsza data-driven wioska Purrian w chunku `(-3, 2)`, czterech usługowych mieszkańców, fizyczne kowadło, trwałe receptury, save v7 i ProfessionSystem save v2;
- rozszerzenie **Camping & World Time 0.26**: strumieniowany kamień i drewno, Campfire/Travel Bedroll/Trail Tent, ustawianie 3D, save v8, zegar świata, sen `5×`, pięciu mieszkańców First Hearth i stabilne połączenia questów między NPC;
- rozszerzenie **Night Watch 0.27**: data-driven spotkania podczas snu, przebudzenie przez Kamiennego Żuka albo patrol Warrior/Hunter/Mage, deterministyczny wynik odporny na F9 i save v9;
- rozszerzenie **Distant Horizons 0.28**: proceduralny skybox dnia, zmierzchu i nocy, lekka mgła dystansowa, płynnie ciemniejszy profil Zapomnianego Gaju oraz naprawione widoczne powierzchnie schodkowego terenu;
- rozszerzenie **Testing Grounds 0.29**: osobne wersje TEST i PLAYGROUND, natywny panel F1 z 20 akcjami, screenshoty F12, izolowane save'y i pulpituowe launchery;
- rozszerzenie **Trail Movement**: skok `Space`, sprint `Shift`, fikołek `MMB`, wspinanie `Ctrl`, coyote time i automatyczne wchodzenie na jeden voxel;
- rozszerzenie **Horizon Streaming 0.31**: świat szeroki na 10 chunków, 61 lekkich chunków terenu, 13 chunków pełnych detali i mgła na granicy około 80 metrów;
- połączone **Asset Studio** z miniaturami, kategoriami, wyszukiwaniem i listą miejsc użycia modelu;
- zintegrowane **Animation Studio** z profilami postaci, stworzeń i drzew, klatkami kluczowymi, osią czasu, presetami ruchów oraz lekkim odtwarzaczem Godota;
- bezpieczny import z podglądem konfliktów, scalaniem danych oraz trzema lokalnymi migawkami historii;
- edytor modeli voxelowych z paletą, warstwami, symetrią, podglądem 3D i pędzlem malowania;
- profile rozdzielczości modeli, w tym **Postać HD 32×32×64** z dokładnym presetem humanoida;
- profile środowiska do 64×64×128 oraz eksperymentalne płótno 96×96×192 z licznikiem budżetu;
- kategorie drzew, skał, chmur, roślin, budynków, terenu i efektów oraz generatory podstawowych brył;
- malowanie bezpośrednio w 3D: pojedynczy voxel albo cała połączona ścianka, z obrotem podczas pracy;
- czytelny tryb **Zastąp w 3D** z podglądem koloru, współrzędnymi klikniętej kostki, pojedynczym krokiem cofania i ochroną zablokowanych warstw;
- rysowanie na siatce linii, prostokątów, kwadratów i kół — jako obrys lub wypełnienie;
- import i eksport modeli JSON oraz OBJ + MTL;
- publikowanie modelu voxelowego bezpośrednio jako broń, pancerz, miksturę lub inny przedmiot;
- publikowanie ciał, twarzy i fryzur do biblioteki części postaci;
- 20 slotów twarzy i 20 slotów fryzur na każdą rasę oraz body type 1/2 dla male/female;
- Purrianie jako pierwsza autorska rasa: 2 sylwetki, 20 twarzy, 20 fryzur, 5 palet, kocie uszy, segmentowy ogon, płaskie oczy i pasywka **Koci instynkt**;
- przełączalne moduły Purrianina: napierśnik, miecz i tarcza oraz proceduralne animacje idle, walk, attack, hurt i death;
- grywalny Warrior/Weapon Master z osobnym Rage, ładowanym Weapon Finisherem oraz `Charge`, `Whirlwind`, `Guard Break` i `Weapon Guard`;
- grywalny Shaman z kosturem, osobnym Spirit, ładowanym Totemic Burst oraz specjalizacjami **Spirit Shaman** i **Elementalist**; każda zna sześć zdolności i wystawia cztery na aktywny pasek;
- **Zapomniany Gaj** z deterministycznym układem 17 węzłów, trzema grupami MultiMesh i ośmioma uproszczonymi kształtami kolizji;
- spłaszczony teren areny i strefa wykluczenia dekoracji, dzięki którym drzewa oraz inne obiekty streamowanych chunków nie przecinają dungeonu;
- Pradawny Strażnik `pradawny_straznik`: szczegółowa sylwetka co najmniej 300 voxeli w pięciu grupach rysowania, dwie fazy, Runiczne uderzenie w kole oraz Promień strażnika w pasie;
- jednorazowe zwycięstwo nad bossem przyznające `rdzen_straznika`, 360 XP i 40 złota bez możliwości powielenia nagrody po zapisie lub F9;
- czwarte zadanie Miry **Serce Zapomnianego Gaju**, które prowadzi do Pradawnego Strażnika i po oddaniu daje 220 XP, 55 złota, 2 rudy złota oraz 4 materiały lniane;
- receptura `amulet_straznika_gaju_kowalstwo` na poziomie 1 Kowalstwa przy kowadle: 1 rdzeń, 3 rudy złota i 6 materiałów lnianych tworzą Amulet Strażnika Gaju;
- sloty `weapon`, `off_hand`, `head`, `chest`, `hands`, `legs`, `feet`, `amulet`, `ring_1` i `ring_2`, automatyczne wyposażenie pierwszego przedmiotu w pustym slocie oraz `V` do przełączania amuletów;
- widoczny voxelowy Amulet Strażnika Gaju oraz statystyki wyposażenia wpływające na zdrowie, ruch, moc klasy, pancerz, Versatility i regenerację zasobu;
- pełny ekran wyposażenia pod `I`: dziesięć slotów, lista zgodnych posiadanych przedmiotów, bezpośrednie różnice statystyk, aktywne statystyki runtime, equip/unequip i obracany podgląd 3D;
- sześć nowych elementów wyposażenia: kaptur Miry, pancerz Kamiennego Żuka, karwasze, buty tropiciela, totem i pierścień; wszystkie mają widoczne proceduralne nakładki na Purrianinie;
- trzy odnawialne receptury Kowalstwa poziomu 1 przy workbenchu, dwie rozszerzone nagrody Miry oraz 7% szansy na pancerz z Kamiennego Żuka;
- Leśny Slime skalujący się w zakresie poziomów 1–3, Kamienny Żuk 2–4 i Pradawny Strażnik 5–8; wartości bazowe oraz tempo wzrostu są danymi, a wynik jest ograniczony do zakresu danego stworzenia;
- kontrakt podstawowego TTK obu klas: slime 3–4,5 s, Żuk 6–10 s, a Strażnik na poziomie 5 bez zdolności 40–60 s;
- bonus obrażeń biegłości mieczy i kosturów stosowany do ataków podstawowych oraz zdolności i pokazywany w HUD-zie oraz ekranie wyposażenia;
- klasowe ograniczenia miecza, kostura i totemu oraz `nogawice_zielonego_szlaku` w slocie `legs`, z wagą 5% w tabeli slime’a i widoczną nakładką proceduralną;
- F9 przelicza aktywnych przeciwników dla wczytanego poziomu, zachowując ich procent zdrowia; ponowne przeliczenie nie kumuluje mnożnika ataków specjalnych;
- zmiana klasy i import save zdejmują niezgodną broń, ale zachowują ją w plecaku; auto-equip pomija niezgodne bronie, a Player ignoruje nawet surowy, nieprawidłowy wpis wyposażenia;
- zadanie **Pierwsze kroki: zielona plaga** z zapisem postępu i jednorazową nagrodą;
- benchmark 0.18 OpenGL Compatibility na Intel UHD 620: średnio 60,1 FPS, minimum 58,0 FPS przy 369 węzłach sceny i próbce 360 klatek;
- benchmark 0.19 OpenGL Compatibility na Intel UHD 620: średnio 59,5 FPS, minimum 57 FPS przy 419 węzłach sceny i próbce 360 klatek;
- benchmark 0.20 OpenGL Compatibility na Intel UHD 620: średnio/minimum 60 FPS przy 440 węzłach bez aktywnego bossa oraz 441 węzłach podczas walki, po 360 klatek pomiaru;
- 23 zestawy headless i 3 zestawy wizualne Godota dla wersji 0.20 — zaliczone; soak zakończony przy 440 węzłach wobec limitu 470;
- aplikacja desktopowa 0.20: HTTP 200, 128/128 kontroli na 24 zakładkach oraz 0 błędów strony, konsoli, żądań i odpowiedzi HTTP;
- benchmark 0.21 OpenGL Compatibility na Intel UHD 620: średnio/minimum 60 FPS przy 447 węzłach sceny bazowej i 448 węzłach z aktywnym bossem, po 360 klatek;
- 26 zestawów headless i 4 zestawy wizualne 0.21 — wszystkie zaliczone; dedykowany test wyposażenia: 23 kontrole;
- aplikacja desktopowa 0.21: HTTP 200, 24/24 zakładki, poprawny modeler i warstwy oraz 0 błędów konsoli;
- QA 0.22: pełna macierz 26/26 headless i 8/8 graficznych/wydajnościowych — zaliczona; ekran wyposażenia 23/23, zawartość 17/17 przy 1025 losowaniach i audyt 1280×720 są zielone. Desktop 0.22 przeszedł HTTP 200, 24/24 zakładki, generator postaci, regresję warstw i scrolla oraz 0 błędów/ostrzeżeń konsoli;
- QA 0.23: 27/27 zestawów headless i 8/8 graficznych/wydajnościowych — zaliczone; runtime wyposażenia 32/32 i klasy gracza 36/36. Intel UHD 620 utrzymuje średnio/minimum 60 FPS przy 449 węzłach bazowo, 450 z aktywnym bossem i 583 z ekranem wyposażenia. Desktop: 24/24 zakładki i 0 błędów, ostrzeżeń lub logów;
- QA 0.24: 28/28 zestawów headless i 10/10 graficznych/wydajnościowych — zaliczone; Adventure Menu 21/21, spójność sześciu profesji zaliczona, a Intel UHD 620 utrzymuje 60 FPS w scenie bazowej, z bossem i menu;
- QA 0.25: 39/39 zestawów headless i 11/11 graficznych/wydajnościowych — zaliczone; Intel UHD 620 utrzymuje 60/60 FPS przy 452 węzłach bazowo, 453 z dungeonem, 586 z Equipment Menu (podgląd 76) oraz 501 w First Hearth z czterema mieszkańcami;
- QA 0.26: 47/47 zestawów headless, 8/8 wizualnych i 5/5 benchmark/soak — zaliczone; pomiar lokalny średnio 133,8 FPS bazowo, 134,6 z dungeonem, 134,6 z Equipment Menu oraz 130,7 w First Hearth;
- QA 0.27: 52/52 zestawy headless, 9/9 wizualnych i 5/5 benchmark/soak — zaliczone; dodatkowo 28/28 zakładek CubeForge, wybór i scroll warstw bez duplikacji oraz 0 błędów lub ostrzeżeń konsoli;
- QA 0.28: 53/53 zestawy headless, 9/9 wizualnych i 5/5 benchmark/soak — zaliczone; Intel UHD 620: średnio 124,9 FPS w świecie i dungeonie, 126,8 z Equipment Menu oraz 125,4 w First Hearth;
- QA 0.29: 54/54 zestawy headless, 10/10 wizualnych i 5/5 benchmark/soak; automatyczny test wszystkich krytycznych akcji Playgroundu oraz audyt panelu przy 1280×720;
- QA 0.30: 55/55 headless, 10/10 wizualnych i 5/5 benchmark/soak; dedykowany kontrakt ruchu 15/15, średnio 133,9 FPS w świecie i 134,6 FPS w First Hearth;
- QA 0.31: 56/56 headless, 11/11 wizualnych i 5/5 benchmark/soak; świat 133,8 FPS przy 873 węzłach, dungeon 134,1/876, Equipment Menu 128,6/815 i First Hearth 134,6/931;
- QA 0.32: 58/58 headless, wizualne potwierdzenie drzewa i 5/5 benchmark/soak; autorski asset 17 195 voxeli jest łączony do 2 347 quadów i instancjonowany w świecie w skali 1,35–1,70;
- QA 0.33: 61/61 headless, 12/12 visual i 6/6 benchmark/soak; regionalne rośliny, źródła, studnia, save v10 oraz pierścienie zagrożenia działają na 13 szczegółowych chunkach;
- QA 0.35: 64/64 Full, 14/14 Visual i 7/7 Benchmark/Soak; pełny rozdział First Hearth ma 32/32 kontroli integracyjnych, a First Hearth utrzymuje średnio 124,9 FPS na Intel UHD 620;
- finalny CubeForge EXE 0.25.0 — 1 952 256 bajtów, SHA-256 `038860540AAD9AE21AA40D066362860AA75E676C8EA0788B95064271FF664744`;
- finalny CubeForge EXE 0.26.0 — 1 965 568 bajtów, SHA-256 `A5E4272AB10F868B8BF286668C70FC2B3E3B6AE01452CC25001D6F74F31318C3`;
- finalny CubeForge EXE 0.27.0 — 1 971 712 bajtów, SHA-256 `8378DC86AE90C7971090BA0CE8EEC399AD0BA90048228188549AC30D9A9F1BDB`;
- finalny CubeForge EXE 0.28.0 z Animation Studio — 2 000 896 bajtów, SHA-256 `02C60139592E7BF6185FCFE3C127654E5A26E26A946A85572D1196F742AB1785`;
- finalny CubeForge EXE 0.28.3 z wygodnym **Zastąp w 3D** oraz edycją taktyki patroli — 2 012 672 bajty, SHA-256 `8DA4FF68452A33870AE160E001103151A279D76895FF58C42B80FB8474745B08`;
- finalny CubeForge EXE 0.29.0 z pełnym kontraktem questów wielu NPC — 2 021 888 bajtów, SHA-256 `A8F38458BAF16A4760C07FFCF175F5EDE90CD6A893BA20C285BC1A3B09F28B0F`;
- aplikacja desktopowa 0.19 zweryfikowana w 128/128 kontrolach na wszystkich 24 zakładkach, bez błędów strony, konsoli i sieci;
- składanie i zapisywanie gotowego wyglądu w Generatorze postaci;
- mikstury z czasem użycia, ruchem podczas picia, czasem efektu i cooldownem;
- 5 przykładowych ras z wariantami male/female i pasywkami;
- 6 rodzin klas i 12 specjalizacji: Warrior, Shaman, Priest, Mage, Ninja oraz Wanderer;
- 14 małych drzewek talentów;
- traity, umiejętności, przedmioty, stworzenia, biomy, loot, crafting i questy;
- generator postaci pokazujący statystyki, XP i aktywne zdolności;
- walidacja ID i powiązań;
- addon/loader danych dla Godota;
- generator `ArrayMesh` z osadzonych modeli voxelowych dla Godota;
- tracker Excel z dashboardem i roadmapą;
- lokalne repozytorium Git.

Nie jest jeszcze finalne:

- zapis trwałych różnic chunków i punkty zainteresowania ładowane razem z terenem;
- finalne modele pozostałych czterech ras oraz ich warianty twarzy i fryzur;
- docelowe klipy animacji dla pozostałych ras i klas;
- finalne modele wyposażenia dla wszystkich slotów i ras poza obecnymi proceduralnymi nakładkami Purrianina;
- finalny balans i zawartość pięciu kolejnych klas; pierwsza para Warrior/Shaman ma już kontrakt podstawowego TTK;
- rozwinięty loot, finalne ikony przedmiotów oraz wygodniejsze operacje masowe, na przykład przeciąganie;

## Uruchomienie narzędzi

### Aplikacja Windows

Najprościej uruchomić gotowy `CubeForge.exe` znajdujący się obok katalogu repozytorium w folderze `outputs`. Jest to pojedynczy, przenośny plik około 2 MB. Otwiera własne okno aplikacji i korzysta z zainstalowanego Microsoft Edge WebView2; nie otwiera karty zwykłej przeglądarki.

Program nie jest podpisany certyfikatem wydawcy, więc Windows SmartScreen może przy pierwszym uruchomieniu pokazać ostrzeżenie. Plik został zbudowany lokalnie z tego repozytorium.

Źródła i instrukcja ponownego builda znajdują się w `desktop/` oraz `scripts/build_desktop.ps1`.

### Centrum danych

Otwórz `index.html` w Edge albo Chrome. Nie trzeba uruchamiać serwera.

Ta metoda pozostaje awaryjną wersją developerską. Do codziennego użycia wybierz EXE.

1. Kliknij **Projekt przykładowy**.
2. Przejdź do wybranej kategorii w menu bocznym.
3. Edytuj dane; zapisują się automatycznie w pamięci przeglądarki.
4. Otwórz **Walidacja** i usuń wszystkie błędy.
5. Kliknij **Eksport do Godota**.

### Pierwsza grywalna arena

W folderze `C:\Users\Lenovo\Desktop\CubeForge` znajdują się skróty gry, testów i narzędzi:

- `Uruchom gre Mythbounds.cmd` — uruchamia grę Mythbounds;
- `Otworz CubeForge w Godot.cmd` — otwiera projekt do dalszej pracy;
- `Wczytaj dane do gry CubeForge.cmd` — wybiera nowy eksport JSON i bezpiecznie podmienia dane gry.
- `Uruchom Mythbounds TEST.cmd` — uruchamia osobny, bezpieczny save testowy;
- `Uruchom Mythbounds PLAYGROUND.cmd` — uruchamia panel F1 z teleportami, czasem i spawnerem;
- `Testy Mythbounds QUICK.cmd` — wykonuje krótką regresję;
- `Testy Mythbounds ALL.cmd` — wykonuje całą macierz QA.

Pełna instrukcja wersji testowej znajduje się w `docs/PLAYGROUND_029.md`.

Sterowanie: WASD — ruch, mysz — kamera, `Shift` — sprint zużywający fizyczną staminę, `Space` — skok, `MMB` — unik/fikołek, `Ctrl` + kierunek ku ścianie — wspinanie, LPM — podstawowy atak aktualnej klasy, `1/2/3` — zdolności działających kontrolerów klasy, `P` — angielskie Adventure Menu z profesjami i First Aid, `B` — menu obozu, `V` — szybki cykl amuletów, E — interakcja, `I` — wyposażenie, Esc — anulowanie lub zamknięcie menu, F5 — zapis, F9 — wczytanie. Docelowo LMB buduje zasób, RMB zużywa 25–100, a cztery aktywne zdolności są przypisywane osobno. Zmiana specjalizacji jest usługą trainera w First Hearth.

Projekt gry znajduje się w `godot/game`. Godot 4.7 jest przenośny i leży na Pulpicie poza repozytorium, dlatego nie zwiększa historii Git o duży plik wykonywalny.

### Edytor modeli

Otwórz `tools/model-editor/index.html` albo kliknij **Edytor modeli** w centrum.

Podstawowe skróty:

- `1` — dodawanie voxeli;
- `2` — usuwanie;
- `3` — pobranie koloru;
- `4` — malowanie istniejących voxeli;
- `5` — wypełnienie warstwy;
- `6` — rysowanie kształtów;
- `7` — prostokątne zaznaczenie;
- `Ctrl+C` / `Ctrl+V` — kopiowanie zaznaczonego fragmentu między warstwami;
- `Ctrl+Z` — cofnięcie;
- `Ctrl+Y` — ponowienie;
- kółko nad siatką — zmiana warstwy;
- `Page Up` / `Page Down` — warstwa wyżej / niżej;
- przeciąganie podglądu — pełny obrót modelu w dwóch osiach;
- `Shift` + przeciąganie podglądu — przesuwanie kamery;
- kółko nad podglądem — zoom.

Panel pokazuje warstwy jako stos miniatur, dzięki czemu od razu widać zawartość każdego poziomu Y. Pozwala nazywać, grupować, izolować, ukrywać, blokować, wstawiać nad aktywną, duplikować, obracać, przesuwać, wyciągać i usuwać poziomy. Podgląd 3D oferuje rzuty izometryczny, z góry, z przodu i z boku, siatkę podłoża oraz tryb wyraźnych krawędzi.

Do tworzenia ciał, twarzy i fryzur wybierz profil **Postać HD**. Ustawia siatkę 32×32, 64 poziomy oraz skalę voxela `0.04`, dzięki czemu postać ma około 1,8–2 m wysokości mimo większej liczby detali. Przycisk **Postać chibi HD** wczytuje przyjazny model referencyjny z dużą głową, płaskimi rysami i czytelną sylwetką.

Detale twarzy są płaskimi kolorami na powierzchni głowy — nie wystają przed model. Przycisk **Purrianin HD** tworzy edytowalny szkic, a gra korzysta z dokładniejszego proceduralnego modelu z dwoma sylwetkami, 20 twarzami, 20 fryzurami oraz osobnymi modułami napierśnika, miecza i tarczy.

Zapis JSON zachowuje edytowalny model. Eksport OBJ + MTL służy do przeniesienia modelu do Godota.

Do obiektów świata wybierz profil **Środowisko 48×48×96** i kategorię Drzewo, Skała, Chmura, Roślina, Budynek, Teren albo Efekt. Profil 64×64×128 służy do ważniejszych obiektów, a 96×96×192 jest eksperymentalny i może być powolny na Intel UHD 620. Kolorowy wskaźnik budżetu ostrzega przy ciężkich modelach.

Asset Studio otwiera wszystkie opublikowane modele w jednym miejscu. Kliknięcie karty pokazuje podgląd i miejsca użycia, a **Edytuj w Modelerze** ładuje właściwy asset bez ręcznego przenoszenia JSON-u.

## Struktura repozytorium

```text
CubeForge/
├─ index.html                         centrum danych
├─ README.md                          szybki start
├─ AGENTS.md                          trwałe zasady dla agentów AI
├─ AI_CONTEXT.md                      kompletne przekazanie kontekstu
├─ CONTRIBUTING.md                    zasady zmian i commitów
├─ CHANGELOG.md                       historia wersji
├─ desktop/                           konfiguracja i ikona aplikacji Windows
├─ docs/
│  ├─ INDEX.md                        indeks dokumentacji
│  ├─ GAME_DESIGN.md                  wizja i pętla gry
│  ├─ CHARACTERS_AND_PROGRESSION.md   rasy, klasy i rozwój
│  ├─ TOOLS_AND_CONTENT.md            instrukcja narzędzi i pipeline
│  ├─ DATA_DICTIONARY.md              format i relacje danych
│  ├─ TECHNICAL_ARCHITECTURE.md       architektura techniczna
│  ├─ GODOT_IMPLEMENTATION.md         plan implementacji Godot
│  ├─ TESTING_AND_RELEASE.md          QA, wydajność i wydania
│  ├─ ROADMAP.md                      etapy projektu
│  ├─ DECISIONS.md                    rejestr decyzji
│  ├─ DUNGEON_LOOP_020.md             Zapomniany Gaj, boss i save v5
│  ├─ RELEASE_020_REPORT.md            raport oraz bramka wydania 0.20
│  ├─ EQUIPMENT_LOOP_021.md            quest, amulet, sloty i statystyki 0.21
│  ├─ RELEASE_021_REPORT.md             raport oraz otwarte bramki 0.21
│  ├─ EQUIPMENT_SCREEN_022.md          pełny ekran wyposażenia i zawartość 0.22
│  ├─ RELEASE_022_REPORT.md            finalny raport funkcji i bramek 0.22
│  ├─ COMBAT_BALANCE_023.md            skalowanie, TTK, mastery i loot 0.23
│  ├─ RELEASE_023_REPORT.md            finalny raport QA i wydajności 0.23
│  ├─ ADVENTURE_MENU_024.md            angielski dziennik i profesje 0.24
│  ├─ RELEASE_024_REPORT.md            raport Adventure Menu 0.24
│  ├─ FIRST_HEARTH_025.md              pierwsza wioska i usługi 0.25
│  ├─ RELEASE_025_REPORT.md            raport QA First Hearth 0.25
│  ├─ CAMPING_AND_WORLD_TIME_026.md    instrukcja obozu, czasu i zapisu 0.26
│  ├─ QUEST_CHAIN_MANAGER.md           kontrakt stabilnych łańcuchów questów
│  ├─ RELEASE_026_REPORT.md            raport QA i galeria 14 zrzutów 0.26
│  └─ GLOSSARY.md                     słownik pojęć
├─ godot/addons/kostka_forge/         plugin i runtime loader
├─ schemas/project.schema.json        schemat projektu
├─ scripts/
│  ├─ build_tracker.mjs               generator trackera Excel
│  └─ build_desktop.ps1               generator aplikacji Windows
├─ tracking/CubeForge_Tracker.xlsx  bieżący tracker
└─ tools/model-editor/index.html      edytor modeli
```

## Integracja z Godot 4

Gotowy projekt znajduje się w `godot/game`, używa renderera **Compatibility** i ma aktywny **CubeForge Data Bridge**. Eksport centrum należy zapisać jako `godot/game/data/cubeforge_game_data.json` albo wskazać przez skrót **Wczytaj dane do gry CubeForge**.

Loader buduje `ArrayMesh` z osadzonych modeli i łączy przyległe powierzchnie tego samego koloru przez greedy meshing. Nie tworzy osobnego `MeshInstance3D` dla każdego voxela.

Przykłady:

```gdscript
var race := KostkaDB.get_entry("races", "elf")
var mage := KostkaDB.get_entry("classes", "mage")
var character := KostkaDB.build_character(
    "elf",
    "female",
    "mage",
    "mage_pyromancer",
    20
)
```

## Tracker Excel

`tracking/CubeForge_Tracker.xlsx` zawiera:

- dashboard projektu;
- roadmapę z priorytetem, statusem, właścicielem i zależnościami;
- macierz 5 ras × 6 rodzin klas;
- listy modeli i statusów animacji;
- pełne tabele wszystkich danych startowych;
- krainy, regionalną pętlę przygody, progresje użycia, docelowe sloty i kontrakty lootu co-op;
- edytowalną krzywą XP;
- walidacje i formatowanie warunkowe.

Statusy są ręcznie edytowalne. Dashboard i procent roadmapy wynikają z formuł. Na razie nie ma automatycznej synchronizacji Excel ↔ przeglądarka; JSON pozostaje źródłem danych dla gry, a Excel źródłem planowania i kontroli produkcji.

## Zasady projektu

- Najpierw pionowy wycinek, potem skala.
- Gameplay ma działać na Intel UHD 620.
- Każdy system musi dać się testować osobno.
- Dane gry mają być niezależne od kodu.
- Rasa, klasa i specjalizacja powinny zmieniać styl, nie tylko liczby.
- Drzewka pozostają małe i czytelne.
- Co-op jest aktywnym etapem alpha; host pozostaje jedynym źródłem prawdy o świecie i nagrodach.
- Nie kopiujemy cudzych assetów, nazw ani kodu.

## Zalecany następny etap

Mythbounds 0.36 ma działający lokalny transport co-op host + jeden gość. Jest to wyłącznie limit pierwszej alphy; docelowo sesja obsługuje do 8 graczy (host + 7 gości). Kolejny priorytet to 15-minutowy test dwóch fizycznych komputerów, następnie host-authoritative czas, przeciwnicy, walka i loot, a później skalowanie i testy 2 → 4 → 8 z interest management. Po stabilizacji sieci powstaje pierwsza pełna kraina Verdant Forest według `docs/MYTHBOUNDS_VISION.md`.

Pełny plan znajduje się w `docs/ROADMAP.md`.
