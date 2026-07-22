# Rejestr decyzji

## D-001 — Godot 4 i GDScript

Status: zaakceptowana.

Powód: mały rozmiar, dobra integracja, prostszy start i odpowiedni profil sprzętowy. C# nie jest potrzebny w MVP.

## D-002 — Compatibility renderer

Status: zaakceptowana.

Powód: Intel UHD 620 i potrzeba stabilności prostego 3D.

## D-003 — Narzędzia bez serwera

Status: zaakceptowana.

Centrum i modeler działają przez file://, bez Node/npm/CDN. Zmiana wymaga realnej korzyści i planu dystrybucji.

## D-004 — Data-driven gameplay

Status: zaakceptowana.

Rasy, klasy, umiejętności i content żyją w JSON-ie. Kod runtime interpretuje dane zamiast zawierać osobne stałe dla każdego rekordu.

## D-005 — Pięć ras i siedem klas jako docelowa baza

Status: zastąpiona przez D-050.

MVP implementuje jedną rasę i klasę, ale format obejmuje pełny katalog.

Pierwszą rasą MVP są **Purrianie**, a pierwszą klasą pozostaje Warrior do czasu osobnej decyzji o pionowym wycinku.

## D-006 — Male/female bez różnic mechanicznych

Status: zaakceptowana.

Różnica jest wizualna. Statystyki zależą od rasy i klasy.

## D-007 — Dwie specjalizacje i małe drzewka

Status: zaakceptowana.

Każda klasa ma dwie ścieżki. Drzewko ma kilka znaczących wyborów zamiast dziesiątek drobnych bonusów.

## D-008 — Excel jako tracker, JSON jako runtime source

Status: zaakceptowana.

Excel zarządza produkcją i balansem. Gra wczytuje JSON. Automatyczna synchronizacja jest odłożona.

## D-009 — Sztywne części modeli postaci

Status: proponowana.

Preferowane ze względu na voxelowy styl i wydajność. Do potwierdzenia po pierwszym modelu w Godot.

## D-010 — Chunki 16³ jako punkt startowy

Status: proponowana do benchmarku.

Może zostać zmieniona po pomiarze generowania, draw calli i pamięci.

## D-011 — Modułowe assety wyglądu postaci

Status: zaakceptowana.

Ciało, twarz i fryzura są osobnymi modelami współdzielącymi skalę, osie oraz pivot. Każda rasa ma 20 slotów twarzy, 20 slotów fryzur i dwa typy ciała dla male/female. `assets.character_parts` przechowuje tylko metadane i referencje, a gotowe kombinacje zapisuje `character_looks`.

Powód: umożliwia wiele kombinacji bez kopiowania pełnych modeli, ogranicza rozmiar projektu i pasuje do sztywnych części voxelowych. Decyzję należy ponownie sprawdzić po złożeniu pierwszej postaci i pomiarze draw calli w Godot.

## D-012 — Profil Postać HD 32×32×64

Status: zaakceptowana jako punkt startowy.

Ciała, twarze i fryzury powstają we wspólnej przestrzeni 32×32×64 ze skalą voxela `0.04`. Przestrzeń jest płótnem roboczym, a nie wymogiem jej pełnego wypełnienia. Przyjazny model referencyjny używa proporcji chibi i ma około 7,3 tys. voxeli oraz 7,7 tys. trójkątów po odrzuceniu wewnętrznych ścian.

Powód: większa liczba mniejszych voxeli pozwala tworzyć czytelne twarze, fryzury i detale stroju przy zachowaniu wysokości postaci około 1,8–2 m. Budżet należy ponownie sprawdzić po pierwszym teście w Godot na Intel UHD 620; w razie potrzeby zastosować greedy meshing, atlas lub vertex colors.

## D-013 — Purrianie jako pierwsza autorska rasa

Status: zaakceptowana.

Purrianie zastępują Lunari w bazowej piątce ras. Są kocimi humanoidami z granatowym futrem, uszami, ogonem i świetlistymi oczami. Starter wybiera ich domyślnie, a pasywka **Koci instynkt** zwiększa szybkość o 6%. Purrianie są rasą, nie klasą; mogą wybierać te same klasy co pozostali.

## D-014 — Płaskie twarze i zbroja jako warstwy

Status: częściowo zaakceptowana, runtime zbroi zaplanowany.

Rysy twarzy są zmianą koloru voxeli na powierzchni głowy i nie wystają przed nią. Bazowy model rasy nie zawiera pancerza. Hełm, tors, rękawice, buty i broń będą osobnymi modelami wyposażenia współdzielącymi przestrzeń, skalę i pivot z ciałem.

## D-015 — Asset Studio jako wspólna biblioteka modeli

Status: zaakceptowana.

Opublikowany model istnieje raz w `assets.models`, ma miniaturę i może być używany przez wiele rekordów. Asset Studio pokazuje użycia i otwiera ten sam model w Modelerze. Kategorie środowiska nie tworzą sztucznych przedmiotów.

## D-016 — Bezpieczne scalanie i lokalna historia

Status: zaakceptowana dla MVP narzędzi.

Import zawsze pokazuje liczbę konfliktów i wymaga wyboru strategii. Program zachowuje do trzech pełnych lokalnych migawek. Historia nie zastępuje Git ani ręcznego eksportu JSON; ograniczenie chroni przestrzeń localStorage przy modelach z miniaturami.

## D-017 — Większe siatki są płótnem, nie budżetem

Status: zaakceptowana warunkowo.

Profile 48×48×96, 64×64×128 i 96×96×192 wyznaczają maksymalną przestrzeń współrzędnych. Nie oznaczają zgody na jej pełne wypełnienie. Produkcyjnym punktem startowym dla środowiska jest 48×48×96; profile większe pozostają eksperymentalne do benchmarku w Godot na Intel UHD 620. Modeler pokazuje ostrzeżenia od około 16 tys. voxeli lub 40 tys. trójkątów, a stan krytyczny od 40 tys. voxeli lub 90 tys. trójkątów.

## D-018 — Godot 4.7 portable i renderer Compatibility

Status: zaakceptowana.

Silnik jest przechowywany poza Git w folderze CubeForge na Pulpicie. Projekt używa GDScriptu i renderera Compatibility. Pozwala to testować na Intel UHD 620 bez dołączania 170 MB binarium do historii repozytorium.

## D-019 — Najpierw pionowy wycinek na placeholderach

Status: zaakceptowana.

Ruch, kamera, walka, loot i zapis są potwierdzane przed produkcją setek finalnych modeli. Placeholder Purrian jest oddzielony od mechaniki, a kompletne modele opublikowane z CubeForge mogą go automatycznie zastąpić.

## D-020 — Greedy meshing w runtime

Status: zaakceptowana.

Loader łączy przyległe, współpłaszczyznowe ściany tego samego koloru. Płyta 4×4 generuje sześć quadów zamiast osobnych ścian każdego voxela. Granice kolorów pozostają osobnymi powierzchniami.

## D-021 — Proceduralny Purrian jako pierwszy model produkcyjny

Status: zaakceptowana.

Pierwszy grywalny Purrian powstaje z nazwanych, sztywnych brył runtime. Zapewnia dwa typy sylwetki, 20 twarzy, 20 fryzur, moduły wyposażenia i proste animacje bez ciężkiego rigu. Opublikowany model z Asset Studio nadal może go zastąpić.

## D-022 — Umiejętności klasy są osobnym kontrolerem

Status: zaakceptowana.

`WarriorAbilityController` nie przechowuje staminy gracza. Przyjmuje kontekst i zwraca wynik, cooldown, koszt oraz trafione cele. Inne klasy mogą otrzymać własne kontrolery bez przepisywania ruchu i statystyk postaci.

## D-023 — Pierwszy biom i slime używają MultiMesh

Status: zaakceptowana.

Dekoracje Purriańskiej Łąki i voxele Leśnego Slime’a są grupowane według rodzaju lub koloru. Zmniejsza to liczbę węzłów i draw calli na Intel UHD 620.

## D-024 — Pierwszy quest jest zamkniętą pętlą testową

Status: zaakceptowana.

Zadanie 0/3 automatycznie przyznaje nagrodę po trzecim slime’ie. Jego stan jest zapisywany, a nagroda jednorazowa. Dialog NPC zostaje przesunięty do kolejnej iteracji świata.

## D-025 — MultiMesh jest dzielony przestrzennie per chunk

Status: zaakceptowana.

Każdy aktywny chunk ma własne grupy dekoracji MultiMesh. Pozwala to zwalniać i odcinać widoczność całych obszarów bez utrzymywania jednego globalnego MultiMesh, którego instancje byłyby zawsze renderowane razem.

## D-026 — Zadania NPC wymagają przyjęcia i oddania

Status: zaakceptowana; zastępuje automatyczny odbiór nagrody z D-024 dla nowego łańcucha.

Mira udostępnia zadanie przez interakcję `E`, a po wykonaniu celu gracz wraca po nagrodę. Stary `QuestManager` pozostaje testem zgodności, lecz bieżąca scena gry używa `PurrianScoutQuestChain`.

## D-027 — Godot MCP jest narzędziem deweloperskim, nie zależnością gry

Status: zaakceptowana.

Serwer MCP jest przypięty do konkretnego commita, działa lokalnie i nie jest pakowany do gry. Kod musi nadal przechodzić testy headless bez uruchomionego MCP.

## D-028 — Teren jest globalną siatką wysokości, nie zbiorem niezależnych chunków

Status: zaakceptowana.

FastNoiseLite jest próbkowany we współrzędnych świata na siatce 8×8 komórek na chunk. Dzięki temu oba chunki widzą tę samą wysokość na granicy. Każdy chunk buduje jeden `ArrayMesh` oraz jedną kolizję trimesh; nie powstaje osobny węzeł dla każdego voxela terenu.

## D-029 — Profesje są wspólne dla klas i mają własny stan wersjonowany

Status: zaakceptowana.

Sześć profesji jest dostępnych niezależnie od klasy postaci. `ProfessionSystem` przechowuje poziom, XP i odblokowania, lecz operuje na przekazanym ekwipunku. Save v3 zapisuje jego wersjonowany stan oraz różnice punktów zbierania, dzięki czemu system nie jest związany z konkretnym HUD-em ani recepturą.

## D-030 — Receptury są udostępniane przez stanowiska i jedno wspólne menu

Status: zaakceptowana.

Stanowisko 3D określa dozwolone profesje, tag stacji oraz opcjonalną listę receptur, ale nie wykonuje craftingu samodzielnie. Jedno wspólne menu zbiera zgodne receptury i pokazuje, czy gracz spełnia wymagania profesji, poziomu oraz składników dla wybranej ilości. Wykonanie nadal pozostaje transakcyjną odpowiedzialnością `ProfessionSystem`.

Powód: rozdzielenie wizualnego punktu interakcji, prezentacji i logiki ekonomii pozwala ponownie używać menu, testować receptury bez sceny świata i dodawać kolejne stanowiska bez duplikowania systemu. Menu musi zachować obsługę myszy i klawiatury oraz mieścić się w bazowej rozdzielczości gry.

## D-031 — Respawn offline korzysta z timestampu i ograniczonego czasu

Status: zaakceptowana.

Format stanu zasobów v2 zapisuje timestamp ostatniego zapisu. Przy imporcie dodatni czas, który upłynął poza grą, jest stosowany do pozostałych czasów respawnu, ale nie może przekroczyć 30 dni. Gdy zegar systemowy został cofnięty, czas offline wynosi 0 sekund.

Powód: zasoby powinny odradzać się podczas normalnej przerwy w grze, lecz zapis nie może generować ujemnych czasów ani wielkich skoków po błędzie, zmianie strefy lub manipulacji zegarem. Limit jest elementem walidacji danych, nie narzędziem do karania gracza.

## D-032 — Fizyczna stamina i zasób klasy są rozdzielone

Status: zaakceptowana dla prototypu 0.19.

Fizyczna stamina gracza pozostaje wspólnym zasobem ruchowym zużywanym przez unik. Klasy mogą równocześnie posiadać własny zasób bojowy; Shaman przechowuje i regeneruje Spirit niezależnie od staminy. HUD pokazuje oba paski, a użycie czaru nie może odbierać możliwości uniku ani odwrotnie.

Warrior nadal używa staminy również do swoich zdolności, natomiast Shaman wydaje Spirit na Pocisk ducha, Totem odnowy i zdolność specjalizacji. Kontroler Shamana jest właścicielem bieżącego Spiritu i emituje jego zmiany, podczas gdy Player pozostaje właścicielem fizycznej staminy.

Specjalizacje są w wersji 0.19 prototypowo dostępne od poziomu 1. Pozwala to testować oba style Shamana i porównywać je z Warriorem bez sztucznego podnoszenia poziomu. Docelowy próg wyboru i aktywacji specjalizacji pozostaje na poziomie 10; przed etapem balansu progresji wyjątek testowy musi zostać usunięty albo ograniczony do trybu deweloperskiego.

Powód: jeden wspólny zasób powodowałby, że magia Shamana blokowałaby podstawową mobilność, a unik odbierałby możliwość rzucania czarów. Rozdzielenie daje czytelniejszy styl klasy i pozwala balansować mobilność oraz rotację bojową osobno. Wcześniejsze odblokowanie specjalizacji jest narzędziem QA, nie docelową regułą progresji.

## D-033 — Unikalne zwycięstwo nad bossem jest atomową transakcją stanu

Status: zaakceptowana dla prototypu 0.20.

Trwały stan zwycięstwa, XP, złoto i łup unikalnego bossa są zatwierdzane przez jedną operację `complete_unique_encounter()`. Operacja najpierw sprawdza stabilne ID bossa, a następnie w tej samej zmianie stanu oznacza go jako pokonanego i przyznaje wszystkie nagrody. Powtórne wywołanie dla tego samego ID zwraca brak zmiany, nie emituje kolejnego zdarzenia i nie przyznaje niczego drugi raz.

Runtime dungeonu nie jest źródłem prawdy o ukończeniu. Po F9 gra rekoncyliuje instancję bossa ze stanem save v5: odkryty, lecz nieukończony dungeon otrzymuje świeżą instancję o pełnym zdrowiu w fazie 1, a ukończony nie ma żadnej. Boss jest tworzony leniwie dopiero po pierwszym wejściu, dzięki czemu nie obciąża normalnej eksploracji.

Powód: osobne zapisanie flagi, XP i łupu tworzyłoby okno na duplikację albo utratę nagrody podczas szybkiego zapisu, wczytania lub podwójnego sygnału śmierci. Jedna idempotentna ścieżka upraszcza migracje, testy i przyszłe unikalne spotkania. Ponowne farmienie dungeonu musi użyć osobnej nagrody powtarzalnej, a nie kasować flagę unikalnego zwycięstwa.

## D-034 — Wyposażenie jest slotowe, a statystyki liczy wspólny pipeline danych

Status: zaakceptowana dla prototypu 0.21.

Źródłem prawdy o aktywnym wyposażeniu jest słownik save v6 z dziesięcioma stabilnymi slotami: `weapon`, `off_hand`, `head`, `chest`, `hands`, `legs`, `feet`, `amulet`, `ring_1` i `ring_2`. Przedmiot może wpływać na runtime tylko wtedy, gdy gracz posiada odpowiednią liczbę egzemplarzy, rekord pasuje do slotu i klasa może go założyć. Jednego egzemplarza nie wolno liczyć wielokrotnie przez błędne referencje kilku slotów.

`KostkaDB.calculate_class_stats()` łączy bazę rasy i klasy z wyposażeniem. Player stosuje wynik do zdrowia, ruchu, klasowo ważonej mocy, pancerza, Versatility i regeneracji; HUD jedynie prezentuje snapshot runtime. Kod konkretnego amuletu nie może ręcznie dodawać osobnych bonusów poza uniwersalnym pipeline statystyk.

Pierwszy zgodny przedmiot może automatycznie wypełnić pusty slot, ale zajęty slot nie jest nadpisywany bez decyzji gracza. Skrót `V` jest tymczasowym, lekkim sposobem przełączania amuletów do czasu powstania pełnego ekranu wyposażenia. Save sprzed v6 migruje `armor` do `chest` i dobiera klasową broń; Shaman posiadający kostur nie może zostać po migracji z mieczem wybranym przez stary format.

Powód: wspólne sloty i jeden kalkulator zapobiegają rozjazdowi HUD-u, walki, zapisu oraz przyszłego lootu. Migracja zachowuje istniejące postacie, a tymczasowy auto-equip pozwala przetestować pętlę bez budowania przedwcześnie rozbudowanego ekranu ekwipunku.

## D-035 — Mythbounds jest nazwą gry, a CubeForge nazwą narzędzi

Status: zaakceptowana.

Widoczna nazwa projektu Godot, świata gry i przyszłych buildów dla gracza to `Mythbounds`. Nazwa `CubeForge` pozostaje przy centrum danych, modelerze, formacie `kostka-forge-project`, URI `cubeforge://`, trackerze i pomocniczym EXE. Wewnętrznych identyfikatorów technicznych nie zmieniamy tylko dla kosmetycznego rebrandingu.

Godot zachowuje dotychczasowy katalog użytkownika `CubeForge — Vertical Slice` przez `application/config/custom_user_dir_name`. Zapobiega to pozornej utracie save v6 po zmianie `application/config/name`. Ewentualna przyszła zmiana katalogu na Mythbounds wymaga jawnej migracji plików i osobnego testu kompatybilności.

Powód: użytkownik powinien widzieć spójną, autorską nazwę gry, a jednocześnie narzędzia produkcyjne potrzebują stabilnej marki i identyfikatorów. Rozdzielenie nazw zapobiega myleniu gry z edytorem bez ryzykownego przepisywania działającego pipeline.

## D-036 — Ekran wyposażenia jest leniwą projekcją GameState

Status: zaakceptowana dla prototypu 0.22.

`GameState` pozostaje jedynym źródłem prawdy o ekwipunku, zgodności slotów i zapisie. `EquipmentMenu` prezentuje stan, filtruje zgodne posiadane przedmioty i emituje żądania założenia lub zdjęcia, ale nie modyfikuje słownika wyposażenia samodzielnie. Dzięki temu ten sam pipeline obsługuje HUD, walkę, save v6, menu i testy.

Ciężkie drzewo ekranu, w tym `SubViewport` z kopią wizualną postaci, powstaje dopiero podczas otwarcia i jest zwalniane po zamknięciu. Menu pauzuje świat, zwalnia mysz i jest wzajemnie wykluczające się z menu klasy i craftingu. Podgląd kopiuje warstwy wizualne, nie komponenty gameplayowe.

Porównanie pokazuje bezpośrednie różnice pól przedmiotu względem zawartości wybranego slotu, a osobny panel pokazuje aktywny snapshot runtime. Nie jest to symulacja wszystkich pochodnych statystyk kandydata. Save pozostaje w wersji 6, ponieważ ekran nie zmienia trwałego schematu danych.

Powód: modal z podglądem jest kosztowniejszy niż zwykły HUD, ale nie powinien obciążać eksploracji, gdy pozostaje zamknięty. Rozdzielenie widoku od stanu zapobiega duplikacji logiki, a jawna różnica między statystykami bezpośrednimi i runtime ogranicza mylące porównania.

## D-037 — Skalowanie przeciwników jest data-driven i ograniczone zakresem stworzenia

Status: zaakceptowana dla prototypu 0.23.

Poziom nowo tworzonego przeciwnika jest równy poziomowi gracza ograniczonemu przez jego `level_min` i `level_max`. Bazowe health, damage i XP pochodzą z rekordu `creatures`, a kolejne poziomy używają potęgowych współczynników `health_growth`, `damage_growth` i `xp_growth`. `MythboundsCombatBalance` jest jedyną implementacją tego przeliczenia dla slime’a, Żuka i Strażnika.

Stworzenie nie skaluje się poza autorski zakres. Slime pozostaje przeciwnikiem 1–3, Żuk 2–4, a Strażnik 5–8. Wartości są ustalane przy tworzeniu instancji i nie zmieniają się automatycznie w środku walki. Jawne F9 odświeża jednak wszystkie aktywne instancje dla poziomu z wczytanego zapisu, zachowując ich procent HP. Fallbacki ataków specjalnych są zawsze liczone od bazowego damage i mnożone raz, więc odświeżenie nie kumuluje wzrostu. Dzięki temu system reaguje na progresję, ale nie tworzy nieskończonego rubber-bandingu ani niestabilnego zdrowia celu.

Powód: nieograniczone dopasowanie do gracza usuwałoby poczucie wzrostu siły, a osobne formuły w trzech kontrolerach szybko by się rozeszły. Zakres i współczynniki w danych pozwalają stroić każdy archetyp bez zmiany kodu i zachowują deterministyczne testy TTK.

## D-038 — Podstawowy TTK jest kontraktem regresyjnym, a mastery częścią obrażeń runtime

Status: zaakceptowana dla prototypu 0.23.

Podstawowy TTK mierzymy jako pełne okno akcji `liczba trafień × odstęp ataku`, bez zdolności, krytyków i czasu dojścia. Obie klasy muszą mieścić się w oknach: slime 3–4,5 s, Kamienny Żuk 6–10 s, Pradawny Strażnik poziomu 5 40–60 s. Dla bossa różnica bazowego tempa Warriora i Shamana nie może przekroczyć 30%. Nie oznacza to wymogu identycznego DPS specjalizacji; leczenie, dystans, kontrola i przeżywalność nadal są osobnymi osiami balansu.

Bonus biegłości broni jest obliczany przez `KostkaDB.weapon_skill_bonuses()` i mnoży obrażenia podstawowe oraz zdolności. Rekord przedmiotu może zawierać `allowed_classes`; ograniczenie jest sprawdzane przed equipem i przed uwzględnieniem statystyk. Zmiana klasy i import save zdejmują niezgodny przedmiot, zachowując go w inventory; auto-equip pomija go, a Player odrzuca także surowy niezgodny wpis. Obie kopie loadera muszą utrzymywać tę samą walidację oraz cache parsowania tabel lootu. Dane, Player, HUD i menu nie mogą używać różnych definicji bonusu ani zgodności klasy.

Powód: stałe okna dają szybki, automatyczny alarm regresji, natomiast wspólny bonus mastery sprawia, że ćwiczenie broni ma realną wartość. Ograniczenia klasowe zapobiegają fałszywym wynikom TTK z mieczem Shamana lub totemem Warriora.

## D-039 — Horyzont terenu i pełne detale mają osobne promienie streamingu

Status: zaakceptowana dla prototypu 0.31.

Domyślny otwarty świat utrzymuje romb terenu o promieniu 5 chunków, czyli 61 chunków i około 10 chunków szerokości. Pełne dekoracje MultiMesh oraz interaktywne luźne zasoby istnieją tylko w rombie o promieniu 2, czyli w 13 najbliższych chunkach. Kolejka buduje teren od środka na zewnątrz, a mgła i zasięg kamery zasłaniają granicę około 80 metrów.

Powód: literalne 10 chunków w każdą stronę oznaczałoby 441 aktywnych chunków i niepotrzebnie obciążyłoby Intel UHD 620. Oddzielenie taniego horyzontu od kosztownych detali daje czytelniejszy świat, stały budżet zasobów interaktywnych i możliwość późniejszego zwiększania zasięgu bez mnożenia obiektów gameplayowych. Promienie muszą być ponownie zmierzone po dodaniu docelowych drzew, skał i roślin z CubeForge.

## D-040 — Animation Studio animuje nazwane części sztywne

Status: zaakceptowana.

CubeForge zapisuje klipy jako ścieżki nazwanych części `Node3D`, zawierające klatki pozycji, obrotu i skali. Profile `humanoid`, `creature` i `environment` dostarczają wspólnych nazw startowych, a `custom` pozwala rozszerzać rig. Podgląd narzędzia jest schematem, natomiast Godot stosuje animację do prawdziwych pivotów modelu przez `CubeForgeAnimationPlayer`.

Powód: sztywne części zachowują voxelowy styl, są tanie na Intel UHD 620 i pozwalają użytkownikowi tworzyć ruch bez ciężkiego systemu deformacji kości. Stabilne nazwy umożliwiają współdzielenie klipów przez modele o tej samej strukturze. Pełny skeletal rig można rozważyć dopiero wtedy, gdy sztywne części nie wystarczą konkretnemu, przetestowanemu assetowi.

## D-041 — Duże modele voxelowe używają prekompilowanego greedy meshingu i MultiMesh

Status: zaakceptowana dla prototypu 0.32.

Źródłowe voxele pozostają w `assets.models`, aby model nadal dało się edytować. Podczas integracji importer może jednak dopisać granice oraz `greedy_quads`, które łączą sąsiednie widoczne powierzchnie tego samego koloru. Godot używa prekompilowanych quadów, cache’uje wynikowy `ArrayMesh` i instancjonuje powtarzające się drzewa przez MultiMesh. Wewnętrzne ściany nie trafiają do geometrii. Jeżeli prekompilowane dane nie istnieją, pozostaje zgodny fallback budujący mesh ze źródłowych voxeli.

Powód: `drzewo_bazowe` ma 17 195 voxeli. Osobny sześcian dla każdego z nich byłby zbyt kosztowny, a przeliczanie pełnego greedy meshingu w GDScript przy każdym uruchomieniu powodowałoby widoczne przycięcie. Prekompilacja daje 2 347 quadów, zachowuje dokładny voxelowy kształt i pozwala współdzielić jeden mesh między wszystkimi drzewami.

## D-042 — Co-op jest host-authoritative i rozwijany warstwami

Status: zaakceptowana dla alpha 0.36.

Pierwsza sesja obsługuje hosta i jednego gościa przez ENet/UDP 7777. Obie kopie generują deterministyczny świat, ale host jest jedynym właścicielem trwałego stanu. 0.36 replikuje wyłącznie obecność, nazwę, pozycję i obrót graczy. Klient ma zablokowane zapis, interakcje, walkę, zdolności i ekwipunek do czasu wdrożenia odpowiednich żądań walidowanych przez hosta.

Powód: częściowo współdzielony świat z niezależnym lootem, questami i przeciwnikami szybko rozszedłby się na dwa sprzeczne stany i mógłby uszkodzić zapis. Warstwowa kolejność — połączenie, czas, przeciwnicy, walka, loot, interakcje, questy, reconnect — pozwala testować każdy kontrakt osobno. Klient nigdy nie może przyznawać sobie wyniku, nagrody ani postępu.

## D-043 — Wioski należą do spójnego grafu dróg

Status: zaakceptowana jako kierunek świata po 0.36.

Każda wioska zostaje połączona z innymi wioskami trwałym, deterministycznym grafem. Kapliczki, studnie, ruiny, dungeony i pozostałe POI są celowo wykluczone i pozostają dzikimi odkryciami. Krawędź składa się z powierzchniowych szlaków, podejść do osad, przełęczy albo odcinków jaskiń. Droga ma subtelnie odmienną nawierzchnię, nieregularne szare obrzeże i rzadkie latarnie. Droga ułatwia orientację, lecz nie jest bezpieczną strefą i może prowadzić przez regionalne zagrożenia.

Latarnie używają widocznej emisji, a dynamiczne światło bez cieni dostaje wyłącznie maksymalnie 8 najbliższych instancji. Geometrię odtwarza seed, natomiast host zapisuje i replikuje spotkania oraz zmiany. Powód: sieć tras nadaje światu czytelny kierunek i łączy osady bez ręcznego stawiania każdej kostki, a twardy budżet oświetlenia chroni Intel UHD 620.

## D-044 — Podstawową jednostką przygody jest proceduralna kraina

Status: zaakceptowana jako kierunek produktu po 0.36.

Standardowa kraina ma jedną wioskę, jeden główny dungeon, regionalne zagrożenie i rozdział zadań prowadzący do sąsiedniej krainy. Duży region może mieć dwie wioski i drugi opcjonalny dungeon, jeżeli generator zachowa co najmniej sześć chunków między osadami. Pozycje są deterministyczne dla seedu. Quest daje kierunek, ale nie odsłania automatycznie wszystkich dzikich POI.

Pierwsze trzy docelowe biomy to Verdant Forest, Gloamwood i Ashen Caldera. Wejście do krainy zmienia muzykę, skybox, mgłę i populację oraz pokazuje krótki napis regionu. Pełny kontrakt znajduje się w `MYTHBOUNDS_VISION.md`.

Powód: podróż ma być główną treścią, a nie pustą przestrzenią między niezależnymi systemami. Regionalna struktura daje proceduralnemu światu kierunek bez zamiany eksploracji w liniową listę ikon.

## D-045 — HUD pokazuje kolor zagrożenia, a silny cel można przełamywać combo

Status: zaakceptowana jako kierunek walki.

Poziom przeciwnika pozostaje wewnętrzną daną generatora i balansu. Gracz widzi szary, zielony, żółty, pomarańczowy lub czerwony poziom zagrożenia względem swojej postaci; niebieski oznacza rozpoznanego przyjaznego NPC. Nierozpoznany patrol nie ujawnia nastawienia z dużego dystansu.

Pomarańczowe i czerwone cele mogą początkowo silnie redukować obrażenia. Ciąg poprawnych trafień buduje `pressure_combo`, które łagodnie przełamuje karę. Czerwony cel pozostaje trudny nawet przy wysokim combo, a system nie omija immunitetów, faz bossa ani wymagań narzędzia. Okno combo skaluje się z szybkością legalnej broni.

Powód: kolor pozwala ocenić ryzyko bez czytania liczb, a combo nagradza zręczność i wytrwałość bez całkowitego zamykania trudnego spotkania sztuczną ścianą poziomu.

## D-046 — Poziom, weapon skill, Defense i profesje rozwijają się równolegle

Status: zaakceptowana jako kierunek progresji.

Każdy poziom daje jeden `character_point` do małych drzewek klasy, specjalizacji albo przygody. Weapon skill 1–300 rośnie przez poprawne użycie broni, Defense 1–300 przez otrzymanie lub zablokowanie istotnych obrażeń, a każda profesja przez właściwe zbieranie lub crafting. Szare cele, samookaleczenie, środowisko i bezczynne powtarzanie nie mogą służyć do nieskończonego treningu.

Po śmierci postać traci część niesionego złota i XP bieżącego poziomu, ale nigdy nie traci poziomu, punktów, receptur, biegłości ani profesji. Odradza się przy najbliższym aktywowanym waystone, następnie w wiosce regionu albo na starcie.

Powód: wiele małych osi progresji nagradza samą podróż i korzystanie z systemów, a zabezpieczenie poziomu ogranicza frustrację po śmierci.

## D-047 — Docelowy ekwipunek ma 11 slotów noszonych oraz dwa bojowe

Status: zaakceptowana jako rozszerzenie po obecnym save v6.

Docelowe sloty to `head`, `back`, `neck`, `chest`, `waist`, `legs`, `hands`, `feet`, `ring_1`, `ring_2`, `trinket_1`, `weapon` i `off_hand`. Obecny słownik dziesięciu slotów pozostaje źródłem prawdy dla działającej wersji 0.36 do czasu jawnej migracji. Migracja zmieni `amulet` na `neck`, doda puste sloty i nie usunie żadnego przedmiotu z inventory.

Gemy oraz 0–2 sockety są etapem po generatorze afiksów i nie należą do pierwszej pełnej krainy. Ekran porównania, statystyki runtime i widoczne nakładki nadal używają jednego pipeline danych.

Powód: pełniejszy zestaw slotów wspiera długoterminowy loot, ale wdrożenie bez migracji uszkodziłoby istniejące zapisy oraz ekran wyposażenia.

## D-048 — Zwykły loot jest wspólny, a boss używa personal loot claim

Status: zaakceptowana dla przyszłego host-authoritative co-opu.

Zwykły przeciwnik tworzy jeden wspólny drop; pierwsze poprawne żądanie podniesienia zatwierdzone przez hosta staje się właścicielem, a kolejne są odrzucane idempotentnie. Boss tworzy jedną skrzynię, lecz każdy uprawniony uczestnik ma własny `personal_loot_claim`. Otwarcie skrzyni przez jedną osobę nie zużywa nagrody drugiej, a claim jest zapisany przed pokazaniem wyniku i przetrwa reconnect.

Powód: spontaniczny loot zachowuje szybkie tempo wyprawy, natomiast kluczowa nagroda bossa nie wywołuje wyścigu ani konfliktu między graczami.

## D-049 — Teren świata nie podlega swobodnej destrukcji

Status: zaakceptowana.

Gracz nie ścina drzew i nie kopie dowolnie ziemi. Zbiera luźny kamień, martwe drewno, rośliny, żyły i przygotowane złoża. Materiał wybuchowy może otworzyć wyłącznie oznaczony blocker przy jaskini lub sekrecie; nie zapisuje dowolnej deformacji chunka.

Powód: eksploracja i czytelne szlaki są ważniejsze niż sandbox budowlany, a ograniczenie znacząco upraszcza streaming, nawigację AI, zapis i synchronizację co-op.

## D-050 — Sześć rodzin klas i dwanaście specjalizacji

Status: zaakceptowana, 2026-07-16.

Bazowy roster to Warrior (Weapon Master/Berserker), Shaman (Spirit Shaman/Elementalist), Priest (Priest of Light/Cult Priest), Mage (Phase Mage/Wizard), Ninja (Shinobi/Samurai) oraz Wanderer (Hunter/Bard). Necromancer i Druid pozostają późniejszym rozszerzeniem. Techniczne ID istniejących specjalizacji Warrior/Shaman pozostają stabilne do jawnej migracji save.

Każda specjalizacja ma sześć zdolności, cztery sloty aktywne i małe drzewko odblokowań. Kanoniczny opis znajduje się w `CLASS_COMBAT_DESIGN.md`.

## D-051 — Prosta pętla LMB–zasób–RMB i sterowanie ruchem

Status: zaakceptowana, 2026-07-16.

LMB jest podstawową akcją broni i generuje zasób wyłącznie po zatwierdzonym trafieniu. Ładowany RMB oraz cztery aktywne zdolności wydają tę samą pulę klasy. Fizyczna stamina jest oddzielna: `Shift` sprint, `MMB` unik/fikołek, `Ctrl` wspinanie, `Space` skok. RMB nie jest blokiem globalnym; wariant z tarczą może zmienić jego zachowanie dla Warriora.

Powód: jedna czytelna pętla zachowuje prostotę walki, ogranicza liczbę przycisków i jest łatwa do zreplikowania przez host-authoritative AI oraz co-op.

## D-052 — Profesje: globalny poziom plus Znajomość biomu

Status: zaakceptowane (właściciel projektu, 2026-07-17).

Globalny poziom profesji 1–300 pozostaje trwały i wspólny dla całej gry.
Progresję w nowych terenach zapewnia osobna Znajomość biomu 0–50 dla
każdej pary profesja × typ biomu. Znajomość odblokowuje unikalne zasoby
i bonusy biomu, uczy się szybciej przy wysokim poziomie globalnym i nigdy
się nie resetuje. Szczegóły: `MYTHBOUNDS_VISION.md`, sekcja "Znajomość biomu".

Powód: po jednorazowym wbiciu limitu profesje traciły sens na resztę gry;
pełny reset per kraina odrzucono jako sprzeczny z filarem trwałego
postępu i główną wadę Cube World 2019.

Konsekwencje: rekordy zasobów biomowych wymagają pól progu Znajomości;
save postaci przechowuje mapę znajomości; UI profesji pokazuje dwa paski.

Ponowne rozważenie: jeśli 0–50 okaże się zbyt krótkie przy 10–20 biomach.

## D-053 — Zagadki świata, kryształy skarbców i skrzynia dungeonu

Status: zaakceptowane (właściciel projektu, 2026-07-17).

Każda kraina otrzymuje opcjonalne zagadki RPG: kryształy aktywacyjne
otwierające skarbiec, przedmioty do przyniesienia do mechanizmów oraz
sekrety środowiskowe. Każdy dungeon kończy się fizyczną skrzynią
(personal claim w co-opie). Zagadki nigdy nie blokują ukończenia krainy.
Szczegóły: `MYTHBOUNDS_VISION.md`, sekcja "Zagadki świata i skarbce".

## D-054 — Szósta rodzina klas: Vulpin (lis, dystans)

Status: zaakceptowane kierunkowo (właściciel projektu, 2026-07-17).

Nowa rodzina klas o motywie lisa i walce dystansowej: zasób Cunning,
łuk/miotane ostrza, triki (dash, rykoszet, pułapka, wabik), specjalizacje
Trickster i Longshot. Wdrożenie dopiero po zamknięciu balansu
Warrior/Shaman zgodnie z roadmapą (kolejne klasy pojedynczo).

## D-055 — Wygląd klas: rasa daje ciało, ekwipunek sugeruje klasę

Status: zaakceptowane (właściciel projektu, 2026-07-20).

Nie tworzymy osobnych modeli postaci per klasa (macierz 5 ras × 7 klas
byłaby nieutrzymywalna). Wzorzec Cube World: ciało pochodzi z rasy,
a klasę komunikują broń sygnaturowa i zestawy pancerza. Dozwolone są
drobne akcenty klasowe — np. Vulpin ma odmienny, lisi ogon (wariant
części postaci), a jego ogon w runtime unosi się z poziomem Cunning.

Konsekwencje: każda rodzina klas otrzymuje voxelową broń sygnaturową
(assets `weapon_*`, generator `scripts/generate_weapon_models.py`);
bronie startowe używają refów `cubeforge://models/...`; zestawy pancerza
per klasa wchodzą etapami razem z kolejnymi klasami.

## Jak dodać decyzję

Dodaj numer, status, datę opcjonalną, treść, powód, konsekwencje i warunek ponownego rozważenia. Nie usuwaj starych decyzji; oznacz je jako zastąpione.
