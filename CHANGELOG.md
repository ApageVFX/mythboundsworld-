# Changelog

## Unreleased — Lighting Pass

- Przebudowano dzienne światło: ACES, cieplejsze słońce, chłodniejsze światło otoczenia, niebieska dolna półkula nieba i mniej wybielająca mgła.
- Duże bryły wioski oraz główne sylwetki NPC rzucają cienie; drobne dekoracje i efekty pozostają poza shadow passem.
- Teren otrzymał subtelne, deterministyczne odcienie pojedynczych kratek bez dodatkowych draw calli i widocznych granic chunków.
- Horyzont rozszerzono do promienia 14 chunków (421 chunków / 224 m). Pełne detale i kolizje pozostają tylko w 13 bliskich chunkach, a dalszy teren tworzy tani pierścień wizualny wtapiający się w mgłę.
- Niebieska mgła dystansowa stopniowo odbiera kontrast środkowemu planowi i całkowicie ukrywa ostatni pierścień terenu bez widocznej granicy mapy.

## Unreleased — Content Pass 0.40b

- 18 autorskich drzew voxelowych (po 6 sylwetek na biom: Verdant/Gloamwood/Ashen) z pionowymi gradientami kolorów; generator `scripts/generate_tree_models.py`, assety w `04_Assets/trees` i w danych gry.
- `chunk_world` obsługuje warianty drzew (`tree_model_refs`): Purriańska Łąka losuje deterministycznie spośród 7 modeli; kolizje pni działają dla wszystkich wariantów.
- `AI_COLLABORATION.md`: obowiązkowe zasady pracy sesji AI (git jako źródło prawdy, zakaz kopiowania drzew plików, pliki krytyczne, parytet loaderów).
- D-053: zagadki świata — kryształy otwierające skarbce, przedmioty do mechanizmów, sekrety środowiskowe, skrzynia na końcu każdego dungeonu.
- D-054: szósta rodzina klas Vulpin (motyw lisa, walka dystansowa, zasób Cunning, spec Trickster/Longshot) — projekt zatwierdzony, wdrożenie po balansie Warrior/Shaman.
- Macierz Full 67/67 GREEN.


## Unreleased — Visual Pass 0.40

- Cieniowanie ścianek voxeli wg kierunku (góra 100%, boki 86/78%, spód 55%) + podbite nasycenie — czytelne krawędzie i żywsze kolory bez kosztu wydajności.
- Żywsza atmosfera: jaśniejsze niebo i słońce, zieleńsza paleta łąki, mgła odsunięta (gęstość dnia 0.012 → 0.006).
- Horyzont 80 → 128 m: promień terenu 5 → 8 chunków (61 → 145), kamera far 90 → 170.
- Drzewa ×2 (skala 2.7–3.4) z kolizjami pni przez PhysicsServer3D — zero dodatkowych węzłów sceny.
- Wioska First Hearth ×2 (BUILD_SCALE), NPC w naturalnej skali, zasięg kowadła skalowany z wioską, podwojony footprint.
- Losowa siła patroli: seedowana wariancja poziomu od -2 do +5, komunikowana kolorem zagrożenia.
- Zaktualizowane kontrakty: horyzont 145 chunków/128 m, budżet idle 1450 węzłów (zmierzone 1293), footprint 48 m; macierz Full 67/67 GREEN.


## Unreleased — Threat & Combo 0.39 (Faza B1+B2)

- Kolory zagrożenia zamiast liczby poziomu: szary/zielony/żółty/pomarańczowy/czerwony nad każdym przeciwnikiem (`ThreatMarker`), klasyfikacja w `MythboundsCombatBalance.threat_color`.
- Pressure combo: trafienia budują punkty, unik podtrzymuje, mocny otrzymany cios (≥18% HP) resetuje; okna 2,2/1,8/1,5 s zgodnie z wizją.
- Kary trudnych celów: pomarańczowy zaczyna od 55% obrażeń i wraca do 100% przy combo 30; czerwony zaczyna od 10% i dochodzi do pułapu 75% przy combo 60. Zielone/żółte cele bez zmian — kontrakt TTK nienaruszony.
- Cały tor obrażeń gracza (LMB, atak Shamana, zdolności obu klas) przechodzi przez `player.deal_damage_to`.
- HUD pokazuje licznik combo (od x2; kolor zmienia się przy 20 i 50).
- Nowy test `threat_combo_test.gd`: 41 kontroli klasyfikacji, kar, okien i modułu combo.


## Unreleased — Przejęcie i konsolidacja

- Przywrócono refaktor `game.gd` (moduły playground/rest/menu/service) na kodzie 0.38; plik ma 1707 linii i niezmienione API testów.
- Wprowadzono wspólną stałą `GAME_VERSION` (badge nie pokazuje już 0.35 przy kodzie 0.38).
- Ponownie przywrócono parytet obu kopii `kostka_database.gd` i nazwę węzła `QuestJournal`.
- D-052: profesje otrzymują Znajomość biomu (0–50 per profesja × typ biomu) obok trwałego globalnego poziomu 1–300; reset per kraina odrzucony.
- Zweryfikowano pełną macierz Full: 66/66 GREEN na Godot 4.7 headless (Linux).


## Unreleased — Main Menu 0.38

- Dodano angielskie menu główne Mythbounds z lekką sceną voxelową, osobnymi wejściami Continue, New Journey, Co-op, Testing Grounds, Playground, Settings i Quit.
- Continue rozpoznaje zapis, Co-op otwiera istniejące lobby, a tryby testowe zachowują izolowane uruchamianie. Dotychczasowe argumenty host/join/test/playground nadal omijają menu.
- Dodano trwałe ustawienia Master Volume, Windowed/Fullscreen i VSync oraz paczkę testową Windows 0.38.
- QA po zmianie: 66/66 Full, 12/12 dedykowanych kontroli menu i zaliczony zrzut 1280×720 na Intel UHD 620.

## Unreleased — Class Combat Canon

- Wdrożono pierwszy pełny pionowy kontrakt klasy: Warrior/Weapon Master buduje osobny Rage wyłącznie trafionym LMB, ładuje RMB wydające 25–100 Rage i ma cztery aktywne sloty `Charge/Whirlwind/Guard Break/Weapon Guard`.
- Fizyczna stamina Warriora służy wyłącznie do sprintu, uniku i wspinania. Weapon Guard redukuje obrażenia przez krótkie okno, a ładowany finisher skaluje koszt, zasięg i obrażenia.
- Dodano akcje `RMB class_power` i `4 ability_4`, dynamiczny HUD Rage oraz zgodność starych identyfikatorów `warrior_power_strike`/`warrior_battle_cry` z migracją runtime.
- Przepisano roster do 6 rodzin i 12 specjalizacji oraz zapisano pełne 72 zdolności w `docs/CLASS_COMBAT_DESIGN.md`, CubeForge i JSON-ie runtime.
- Dodano kontrakt LMB–zasób–RMB, cztery aktywne sloty, poziomy odblokowań oraz pola kosztu, zysku zasobu i ładunków w schema/loaderach.
- Przeniesiono unik/fikołek na `MMB`; `Ctrl` uruchamia wspinanie po pionowej ścianie i zużywa fizyczną staminę. Test ruchu przechodzi 25/25.
- Warrior ma kanoniczny kontroler, Shaman zachowuje starszy grywalny prototyp; pozostałe rodziny są zatwierdzonym projektem danych, nie gotową funkcją runtime.
- Modeler otrzymał edytor assetów budynkowych: profil 64×64×96, presety domu, ściany, dachu, drzwi, okna i lampy oraz publikację do `building_assets`.

## Unreleased — Sponsor GDD

- Dodano `docs/MYTHBOUNDS_GDD_SPONSOR.docx`: kompletny, ilustrowany GDD do rozmów ze sponsorem, obejmujący wizję gry, wszystkie zatwierdzone mechaniki, stan prototypu 0.36, plan produkcji, ryzyka i vertical slice.
- Dokument wyraźnie oddziela funkcje działające, prototypowe, zatwierdzone i późniejsze; zaktualizowany zakres obejmuje zatwierdzonego Mage'a z Phase Mage i Wizardem.
- Zmieniono docelowy zakres co-opu na 1–8 graczy (host + 7 gości). Host + 1 gość pozostaje wyłącznie ograniczeniem alpha 0.36; roadmapa wymaga testów 2 → 4 → 8 i interest management.

## Unreleased — Canonical Game Vision

- Ustalono główną pętlę Mythbounds: podróż przez proceduralne krainy, regionalne zadania, dungeon, finał i prowadzenie do kolejnej krainy.
- Standardowa kraina ma jedną wioskę; duża może mieć dwie przy zachowaniu co najmniej sześciu chunków dystansu. Główny dungeon jest gwarantowany, drugi pozostaje opcjonalnym wariantem.
- Zapisano trzy pierwsze docelowe biomy: Verdant Forest, Gloamwood i Ashen Caldera, wraz ze zmianą muzyki, skyboxu i atmosfery.
- HUD docelowo używa kolorów zagrożenia zamiast numeru poziomu; `pressure_combo` przełamuje część redukcji pomarańczowych i czerwonych celów.
- Rozszerzono progresję o punkt co poziom, Defense 1–300, karę śmierci bez utraty poziomu, cztery aktywne zdolności poza LMB/RMB oraz wspólne zdolności podróżne.
- Ustalono 11 slotów noszonych oraz `weapon/off_hand`, przyszłe gemy i sockety oraz migrację obecnego save v6.
- Co-op otrzymał projekt wspólnego zwykłego dropu first-pick i osobnych `personal_loot_claim` skrzyni bossa.
- Zablokowano swobodne kopanie i ścinanie drzew; materiały wybuchowe dotyczą wyłącznie autorskich blockerów jaskiń i sekretów.

## Unreleased — World Roads

- Ustalono deterministyczny graf dróg łączący wyłącznie wioski między krainami; kapliczki, studnie, ruiny i dungeony pozostają dzikimi POI.
- Zaprojektowano powierzchniowe szlaki, podejścia do osad, przełęcze i niebezpieczne odcinki jaskiń.
- Droga otrzyma subtelnie odmienną nawierzchnię, nieregularne szare obrzeża i proste latarnie emisyjne.
- Budżet UHD 620 ogranicza prawdziwe światła do 8 najbliższych latarni bez cieni; runtime pozostaje planowany.

## 0.36.0 — 2026-07-15

- Dodano pierwszy rzeczywisty co-op alpha: host + jeden gość przez ENet/UDP 7777 i bezpośrednie IPv4.
- Dodano wersjonowany handshake, walidację pakietów klienta oraz synchronizację pozycji, obrotu, nazw i obecności.
- Zdalny gracz używa lekkiego interpolowanego modelu Purrianina bez kolizji.
- Dodano angielski ekran Host/Join, launchery i przenośną paczkę Windows z własnym Godot Runtime.
- Klient ma jawnie zablokowane zmiany świata, zapis, walkę i ekwipunek do czasu wdrożenia pełnej autorytatywności hosta.
- Test jednostkowy: 11/11; dwuprocesowy loopback host/client: PASS.

## 0.35.0 — 2026-07-15

- Dodano ogólny `MythboundsQuestJournal` dla wielu rozdziałów, giverów i NPC oddania.
- Pierwszy rozdział First Hearth prowadzi przez zakup Empty Flask, studnię, Meadow Silverleaf, Travel Bedroll i obronę przed patrolem.
- Zakupy, regionalne zasoby, placement obozu oraz wynik spotkania wysyłają zdarzenia do dziennika.
- Dodano markery `!/?`, atomowe nagrody, zgodny save i odblokowanie późniejszego Scout’s Trail.
- CubeForge otrzymał pełny formularz, podsumowanie pięciu etapów, schemat i walidację grafu questów.
- QA: 64/64 Full, 14/14 Visual i 7/7 Benchmark/Soak.

## CubeForge Desktop 0.29.0 — 2026-07-15

- Dodano edycję `chain_id`, priorytetu, kolejności, giver/turn-in, dziewięciu zdarzeń, czterech dialogów i nagród.
- Walidator sprawdza referencje celów, korzeń łańcucha, cykle, kolejność i zgodność `next/prerequisite`.
- Zachowano przetestowany tryb **Zastąp w 3D** dla jednej kostki i połączonej ścianki.
- Przeglądarkowe QA: starter 234 rekordy, 10 questów, walidacja 0, konsola 0 błędów i 0 ostrzeżeń.

## 0.34.0 — 2026-07-15

- Dodano jeden lekki `MythboundsPatrolTacticsController` na trzyosobowy patrol.
- Warrior, Hunter i Mage otrzymali role Vanguard, Skirmisher oraz Artillery i data-driven loadouty.
- Dodano działające Shield Wall, Power Strike, Pinning Shot, Quick Volley, Arc Burst i Frost Nova.
- Patrol wybiera wspólny focus target i wycofuje grupę przy 28% średniego HP albo jednym ocalałym członku.
- CubeForge edytuje oraz waliduje profil, loadouty, zasięg celu i progi odwrotu.
- QA: 62/62 Full, 13/13 Visual i 7/7 Benchmark/Soak.
- Dedykowany benchmark osiągnął 144,8 FPS pętli przy 959 węzłach na Intel UHD Graphics 620.

## CubeForge Desktop 0.28.3 — 2026-07-15

- Dodano edycję i walidację profilu skoordynowanego patrolu, trzech ról, sześciu ability ID, zasięgu celu oraz warunków odwrotu.
- Zachowano tryb **Zastąp w 3D** z podświetleniem celu, współrzędnymi, undo i ochroną zablokowanych warstw.
- QA aplikacji: formularz przetrwał ponowne uruchomienie, walidator zgłosił 0 błędów, konsola 0 błędów i 0 ostrzeżeń.

## 0.33.0 — 2026-07-15

- Dodano cztery pierścienie zagrożenia, regionalne tiery ziół, naturalne źródła i studnię First Hearth.
- Empty Flask jest zużywany atomowo przy napełnianiu, a save v10 przechowuje stan zasobów regionalnych.
- QA: 61/61 headless, 12/12 visual oraz 6/6 benchmark/soak.

## CubeForge Desktop 0.28.1 — 2026-07-15

- Podgląd Modelera otrzymał czytelny tryb **Zastąp w 3D** z widocznym kolorem docelowym.
- Kliknięcie wskazanej kostki zmienia tylko jej kolor i pokazuje współrzędne `X/Y/Z`; geometria oraz warstwy pozostają bez zmian.
- Zakres można przełączyć z jednej kostki na całą połączoną, odsłoniętą ściankę.
- Wybranie narzędzia **Maluj** automatycznie włącza pracę bezpośrednio w podglądzie 3D.
- Operacja respektuje blokadę warstw i działa jako pojedynczy krok cofania.
- Ręczny test interfejsu zaliczył: jedna kostka, 144-voxelowa ścianka, undo i ochrona zablokowanej warstwy.

## Unreleased — CubeForge Animation Studio

- Dodano zintegrowane Animation Studio z wyborem modelu, profilami postaci/stworzenia/środowiska, podglądem części i przewijaną osią czasu.
- Dodano klatki kluczowe pozycji, obrotu i skali, interpolację smooth/linear/step, odtwarzanie, pętle oraz eksport pojedynczego zestawu JSON.
- Dodano presety `idle`, `walk`, `run`, `jump`, `roll`, `attack`, `hurt`, `death` i `tree_sway` oraz własne klipy i części.
- Rozszerzono `animation_sets` o `parts`, `clips`, `tracks` i `keyframes`, z automatyczną migracją starszych zestawów nazw klipów.
- Dodano lekki `CubeForgeAnimationPlayer` dla Godota i test interpolacji/pętli 6/6.
- Desktop CubeForge otrzymuje wersję 0.28.0; gameplay Mythbounds jest rozwijany niezależnie i otrzymuje poniżej wersję 0.32.

## 0.32.0 — 2026-07-14

- Odzyskano z autosave Modelera asset `drzewo_bazowe` użytkownika: 17 195 voxeli, cztery kolory i rozmiar bazowy 3,12 × 4,32 × 3,12 m.
- Purriańska Łąka używa teraz bezpośrednio `cubeforge://models/drzewo_bazowe` zamiast dwubryłowego placeholdera.
- Drzewa są instancjonowane przez MultiMesh w losowej skali 1,35–1,70, co daje około 5,8–7,3 m wysokości.
- Importer przygotowuje 2 347 połączonych quadów greedy meshing; wewnętrzne ściany są pomijane, a runtime tworzy 14 082 wierzchołki w czterech powierzchniach.
- Dodano cache meshy modeli oraz szybki prekompilowany format `bounds` + `greedy_quads`, dzięki czemu mesh drzewa powstaje w około 26–52 ms.
- Dodano `world_tree_asset_test.gd`: 11 kontroli assetu, biomu, łączenia powierzchni, wymiarów, instancjonowania i skali.
- QA: 58/58 headless, test wizualny horyzontu i 5/5 benchmark/soak. Intel UHD 620: świat 132,0 FPS, dungeon 133,3, Equipment Menu 134,7 i First Hearth 128,7 FPS.

## 0.31.0 — 2026-07-14

- Rozszerzono domyślny horyzont świata z 5 chunków łącznie do obszaru szerokiego na 10 chunków: promień 5 i 61 lekkich chunków terenu.
- Dodano dwupoziomowy streaming: pełne dekoracje i interaktywne luźne zasoby pozostają w 13 najbliższych chunkach, a dalsze chunki budują tani teren horyzontu.
- Kolejka generowania buduje chunki od środka na zewnątrz i przesuwa romb streamingu razem z graczem.
- Mgła dzienna została rozjaśniona i dopasowana do granicy horyzontu około 80 metrów; noc i dungeon nadal zagęszczają profil.
- HUD pokazuje postęp streamingu, liczbę szczegółowych chunków i odległość horyzontu.
- Dodano `world_horizon_test.gd`: 11 kontroli zasięgu, budżetu detali, przesuwania streamingu i zasobów.
- QA: 56/56 headless, 11/11 visual i 5/5 benchmark/soak. UHD 620: świat 133,8 FPS przy 873 węzłach, dungeon 134,1/876, Equipment Menu 128,6/815 i First Hearth 134,6/931.

## 0.30.0 — 2026-07-14

- Dodano skok pod `Space` z buforem wejścia i krótkim coyote time.
- Dodano sprint pod `Shift`: prędkość `×1,55`, koszt 14 staminy/s i automatyczna regeneracja po puszczeniu.
- Przeniesiono unik pod `Ctrl`; unik ma 0,38 s niewrażliwości i widoczny voxelowy fikołek.
- Dodano automatyczne wchodzenie na stopień do 0,6 jednostki, obejmujące jeden poziom schodkowego terenu.
- Zwiększono floor snap, aby schodzenie i lądowanie na voxelach było stabilniejsze.
- Dodano automatyczny test ruchu obejmujący mapowanie, sprint, skok, unik i wejście na stopień.

## 0.29.0 — 2026-07-14

- Dodano osobne, bezpieczne tryby **TEST** i **PLAYGROUND**, które nie nadpisują zwykłego zapisu gracza.
- Playground otrzymał natywny panel F1 z 20 akcjami: teleportami, czasem, mgłą, klasami, leczeniem, zestawem testowym, spawnerem, czyszczeniem i nieśmiertelnością.
- Dodano screenshoty F12, osobny zapis Playgroundu i czytelne komunikaty akcji.
- Dodano cztery launchery dla Windows oraz polską instrukcję ręcznego testowania.
- Dodano test funkcjonalny Playgroundu i test wizualny panelu przy 1280×720.
- Raport: `docs/RELEASE_029_REPORT.md`; instrukcja: `docs/PLAYGROUND_029.md`.

## 0.28.0 — 2026-07-14

- Dodano wspólny proceduralny skybox całego świata bez zewnętrznych tekstur i kosztownych cubemap.
- Paleta nieba, horyzontu, światła otoczenia i mgły reaguje na dzień, świt, zmierzch oraz noc.
- Dodano lekką mgłę dystansową ukrywającą granice aktywnych chunków i poprawiającą głębię obrazu.
- W promieniu Zapomnianego Gaju atmosfera płynnie przechodzi w gęstszy, ciemniejszy stalowy profil.
- Kamera TPP ma zasięg 90 metrów, dopasowany do mgły i budżetu streamowanego świata.
- Skybox używa radiance 128 i wyłączonych odbić środowiska, aby zachować budżet Intel UHD 620.
- Dodano `atmosphere_system_test.gd`: 10 kontroli nieba, mgły, pory dnia i profilu dungeonu.
- QA: 53/53 headless, 9/9 visual oraz 5/5 benchmark/soak.
- Intel UHD 620: świat 124,9 FPS, dungeon 124,9, Equipment Menu 126,8 i First Hearth 125,4; soak zakończony przy 526 węzłach.
- Raport i screeny: `docs/RELEASE_028_REPORT.md` oraz `docs/screenshots/0.28/`.

## 0.27.0 — 2026-07-14

- Dodano data-driven kolekcję `rest_encounters` z dwoma zdarzeniami Purriańskiej Łąki: zwierzęcym przebudzeniem i wędrującym patrolem klasowym.
- Sen wykonuje deterministyczną kontrolę co 90 minut czasu świata; namiot zmniejsza ryzyko względem śpiwora.
- Dodano lekki patrol dokładnie trzech przeciwników: Warrior, Hunter i Mage, z osobnymi profilami walki i ograniczonym budżetem MultiMesh.
- Przerwanie snu przywraca normalny czas i sterowanie. GameState save v9 zapisuje rozstrzygnięte wyniki i blokuje reroll albo duplikację po F9.
- CubeForge otrzymał edytor, walidację, schemat i eksport kolekcji spotkań podczas odpoczynku.
- Dodano `README_TWORCY.md`, pełny workflow modelu drzewa, eksportu, synchronizacji danych i wspólny runner testów `Quick/Full/Visual/Benchmark/All`.
- QA Godota: 52/52 headless, 9/9 visual i 5/5 benchmark/soak. Średnio: świat 132,6 FPS, dungeon 127,5, Equipment Menu 134,3 i First Hearth 124,8.
- QA desktopu: HTTP 200, 28/28 zakładek, 24 typy danych, modeler 52 warstw, kliknięcie i scroll bez duplikacji oraz 0 błędów lub ostrzeżeń konsoli.
- Naprawiono winding trójkątów schodkowego terenu: górne powierzchnie ziemi są ponownie widoczne zamiast odrzucane przez back-face culling; test regresji pilnuje kolejności zgodnej z Godotem.
- Desktop 0.27.0: 1 971 712 bajtów, SHA-256 `8378DC86AE90C7971090BA0CE8EEC399AD0BA90048228188549AC30D9A9F1BDB`.
- Raport i screenshot: `docs/RELEASE_027_REPORT.md` oraz `docs/screenshots/0.27/mythbounds_rest_encounter.png`.

## 0.26.0 — 2026-07-14

- Dodano strumieniowane luźne zasoby: kamień i drewno z deterministycznym ID, podnoszeniem, stanem wyczerpania i zapisem.
- Dodano Campfire, Travel Bedroll i Trail Tent: menu pod `B`, podgląd 3D, walidację terenu, ustawianie, spakowanie i save/load.
- Dodano zegar świata z fazami doby oraz odpoczynek `5×` do 06:00.
- Adventure Menu otrzymało zwarty, angielski widok wszystkich sześciu profesji, w tym First Aid.
- CubeForge otrzymał kolekcję `camping_items`, trzy przedmioty, trzy receptury oraz pola stabilnych połączeń quest giver/turn-in/prerequisite/next.
- First Hearth ma pięciu mieszkańców; Mira jest jawnym giverem i odbiorcą czterech angielskich etapów questa.
- GameState podniesiono do save v8 z `world_time` i `placed_camps`.
- QA: 47/47 headless, 8/8 visual oraz 5/5 benchmark/soak. Średnio: świat 133,8 FPS, dungeon 134,6, Equipment Menu 134,6, First Hearth 130,7.
- Dodano 14 zrzutów ważnych elementów i raport `docs/RELEASE_026_REPORT.md`.
- Desktop 0.26.0: 1 965 568 bajtów, SHA-256 `A5E4272AB10F868B8BF286668C70FC2B3E3B6AE01452CC25001D6F74F31318C3`; centrum i modeler zwracają HTTP 200.

## 0.25.0 — 2026-07-14

- Dodano data-driven wioskę Purrian **First Hearth** jako trwałe POI w chunku `(-3, 2)`.
- Statyczna wioska używa 5 grup MultiMesh i 6 zgrubnych kolizji.
- Dodano czterech usługowych mieszkańców: Trainer, Recipe Merchant, Blacksmith i General Merchant.
- Trainer bezpiecznie zmienia specjalizację w obrębie bieżącej klasy; nie udaje jeszcze resetu punktów talentów.
- Recipe Merchant sprzedaje trwałe odblokowanie receptury, a General Merchant atomowo dodaje kupione zapasy do inventory.
- Blacksmith prowadzi do fizycznego kowadła, które otwiera istniejący crafting Blacksmithing.
- GameState używa save v7 z trwałymi instancjami POI; migracja v6 zachowuje wcześniejszy postęp.
- ProfessionSystem używa save v2 i zapisuje `known_recipes`; migracja v1 zachowuje poziom i XP.
- Runtime UI pozostaje angielski, a Adventure Menu pod `P` pokazuje poznane receptury profesji.
- QA jest zielone: 39/39 headless i 11/11 graficznych/wydajnościowych.
- Intel UHD 620: baza 60/60 FPS przy 452 węzłach, dungeon 60/60 przy 453, Equipment Menu 60/60 przy 586 (podgląd 76), First Hearth 60/60 przy 501 i 4 mieszkańcach.
- Desktop 0.25.0: 1 952 256 bajtów, SHA-256 `038860540AAD9AE21AA40D066362860AA75E676C8EA0788B95064271FF664744`.

## 0.24.0 — 2026-07-14

- Dodano angielskie Adventure Menu pod `P` z autorskimi stronami Character i Professions oraz przejściem do pełnego Equipment.
- Menu pokazuje sześć profesji dostępnych każdej klasie: Mining, Herbalism, Fishing, First Aid, Alchemy i Blacksmithing.
- Dodano rangi Apprentice/Journeyman/Expert/Artisan/Master, postęp 1–100, znane akcje, zweryfikowane receptury i najbliższe odblokowania.
- Dodano angielski katalog stabilnych kluczy UI, profesji, akcji, receptur, przedmiotów i stworzeń; gameplay UI został przełączony na English.
- Ujednolicono dane CubeForge i Godota: kategorie, typ aktywności, kolejność, limit 100 oraz migracja historycznego Tailoring.
- Edytor profesji CubeForge otrzymał pola typu aktywności i kolejności UI.
- Tracker Excel otrzymał arkusz Profesje oraz zadania T-096–T-098.
- QA: 28/28 headless i 10/10 graficznych/wydajnościowych; Adventure Menu 21/21; Intel UHD 620 utrzymał 60 FPS w trzech benchmarkach.
- Desktop 0.24.0: 1 934 848 bajtów, SHA-256 `CAC69F7D86390575271E3192FCC4C34CADDF6AD3E062E53893A55B0C8EAC0480`.

## 0.23.0 — 2026-07-14

- Dodano wspólny, data-driven `MythboundsCombatBalance` dla Leśnego Slime’a, Kamiennego Żuka i Pradawnego Strażnika.
- Poziom przeciwnika odpowiada poziomowi gracza, ale jest ograniczony przez `level_min` i `level_max` stworzenia; health, damage i XP rosną potęgowo według współczynników w danych.
- Bazowe zakresy to slime 1–3, Żuk 2–4 i Strażnik 5–8. Skalowanie nie wykracza ponad autorski maksymalny poziom.
- Ustalono i przetestowano podstawowe okna TTK obu klas: slime 3–4,5 s, Żuk 6–10 s, Strażnik poziomu 5 bez zdolności 40–60 s; różnica bossowa pozostaje nie większa niż 30%.
- Bonus biegłości mieczy i kosturów realnie mnoży obrażenia ataków podstawowych oraz zdolności. HUD i ekran wyposażenia pokazują efektywne obrażenia, poziom biegłości i procent premii.
- Dodano `allowed_classes`; miecz odrzuca Shamana, kostur odrzuca Warriora, a Totem Srebrnej Łąki pozostaje wyłącznie dla Shamana.
- F9 odświeża skalowanie aktywnych przeciwników dla wczytanego poziomu, zachowując ich procent HP; fallback obrażeń specjalnych pozostaje idempotentny i nie skaluje się ponownie od wcześniej przeliczonej wartości.
- Zmiana klasy oraz import save zdejmują niezgodną broń bez usuwania jej z plecaka. `equip_first_weapon()` pomija niezgodne bronie, a Player ignoruje surowy niezgodny wpis wyposażenia.
- Ujednolicono obie kopie loadera dodatku: obie walidują `allowed_classes` i cache'ują sparsowane wpisy tabel lootu do czasu przebudowy indeksów.
- Dodano `nogawice_zielonego_szlaku`: skórzany przedmiot poziomu 3 dla slotu `legs`, z 1 pancerza, 2 Stamina, 4 Versatility rating i proceduralną nakładką.
- Tabela slime’a ma wagi 90 gałąź / 5 miecz / 5 nogawice. Seedowany test 2000 losowań pilnuje częstości nogawic 3–7%; pełny test zawartości wykonuje 3025 losowań.
- Save pozostaje w wersji 6, ponieważ slot `legs` istniał już w trwałym schemacie.
- Pełna macierz QA jest zielona: 27/27 zestawów headless i 8/8 graficznych/wydajnościowych; runtime wyposażenia 32/32 i klasy gracza 36/36.
- Intel UHD 620, OpenGL Compatibility, 360 klatek: baza 60/60 FPS przy 449 węzłach, aktywny boss 60/60 przy 450, ekran wyposażenia 60/60 przy 583.
- Desktop przeszedł 24/24 zakładki i zakończył się przy 0 błędów, ostrzeżeń lub logów.
- Finalny CubeForge EXE 0.23.0 ma 1 932 800 bajtów i SHA-256 `A7F07325AF230C4AB24F86E6E2C75C416ED2FF8CC2F782F12C83AD9EE8D9D1A8`.

## 0.22.0 — 2026-07-14

- Dodano pełny modal wyposażenia 1200×670 otwierany i zamykany przez `I` albo zamykany przez `Esc`; `Tab` przechodzi między kontrolkami.
- Ekran pokazuje dziesięć slotów, zgodne posiadane przedmioty, porównanie bezpośrednich statystyk, aktywne statystyki runtime oraz obracany podgląd postaci 3D.
- Enter zakłada wybrany przedmiot, Delete/Backspace zdejmuje sprzęt; obie operacje przechodzą przez `GameState` i wykonują autosave.
- Ciężkie drzewo UI i podgląd są tworzone dopiero przy otwarciu i zwalniane po zamknięciu.
- Dodano sześć przedmiotów: Totem Srebrnej Łąki, Kaptur zwiadowczyni Miry, Pancerz Kamiennego Żuka, Karwasze Runicznego Szlaku, Buty Purriańskiego Tropiciela i Pierścień Kamiennego Szlaku.
- Dodano trzy receptury Kowalstwa poziomu 1 przy workbenchu na totem, karwasze i pierścień.
- Rozszerzono dwie nagrody Miry o kaptur i buty; Kamienny Żuk ma 7% wagi na rzadki pancerz torsu.
- Wszystkie sześć nowych pozycji ma lekką proceduralną nakładkę widoczną na Purrianinie i w podglądzie menu.
- Format zapisu pozostaje w wersji 6; UI nie dodaje nowych trwałych pól.
- Pełna macierz QA jest zielona: 26/26 testów headless i 8/8 graficznych/wydajnościowych. Menu ma 23/23, zawartość 17/17 przy 1025 losowaniach, a audyt wizualny działa w 1280×720.
- Benchmarki po 360 klatek: baza 60/60 FPS przy 449 węzłach, aktywny boss 60/60 przy 450 oraz menu 60/60 przy 587, w tym 78 węzłach podglądu.
- Desktop 0.22 przeszedł HTTP 200, 24/24 zakładki, generator postaci, wybór i scroll wyłącznie po istniejących warstwach oraz 0 błędów/ostrzeżeń konsoli. Finalny EXE ma 1 930 240 bajtów i SHA-256 `5A90A27576EA3F23AE5D9876F848FD0A420EED7277E43EE65C56854204772416`.

## 0.21.0 — 2026-07-14

- Właściwa gra otrzymała nazwę **Mythbounds**; CubeForge pozostaje nazwą studia narzędziowego, modelera i formatu danych. Zachowano stary katalog `user://`, więc zmiana tytułu nie odcina istniejących save’ów.

- Dodano czwarte zadanie Miry `mira_straznik_gaju`, które prowadzi do pokonania Pradawnego Strażnika.
- Nagroda zadania obejmuje 220 XP, 55 monet, 2 rudy złota i 4 materiały lniane; razem z poprzednimi zadaniami daje 3 rudy i 6 lnu.
- Dodano recepturę poziomu 1 Kowalstwa przy kowadle: rdzeń bossa, 3 rudy złota i 6 lnu tworzą `amulet_straznika_gaju`.
- Pakiet danych obejmuje teraz 14 przedmiotów i 6 receptur.
- Dodano dziesięć slotów: broń, druga ręka, głowa, tors, dłonie, nogi, stopy, amulet i dwa pierścienie.
- Pierwszy zdobyty przedmiot automatycznie wypełnia pusty zgodny slot; `V` przełącza posiadane amulety.
- Dodano widoczny proceduralny voxelowy Amulet Strażnika Gaju.
- Wyposażenie zmienia runtime: Stamina zwiększa zdrowie, Agility ruch i klasowo ważoną moc, pancerz oraz Versatility redukują obrażenia, a Spirit zwiększa regenerację.
- HUD plecaka pokazuje aktywną broń, amulet, obrażenia, pancerz, ruch i moc klasy.
- Save v6 migruje stare wyposażenie do nowych slotów i przywraca kostur starszym zapisom Shamana.
- Quest save v2 odblokowuje czwarte zadanie w ukończonym starym łańcuchu; historia pokonanego bossa retroaktywnie uzupełnia aktywny cel.
- Oddanie zadania zapisuje atomowo jego ukończenie oraz XP, monety i materiały; powtórne oddanie nie duplikuje nagrody.
- Pełny przebieg 26 zestawów headless i 4 zestawów wizualnych jest zielony; equipment runtime przechodzi 23 kontrole, w tym oba sloty pierścieni.
- Benchmark Intel UHD 620, OpenGL Compatibility: średnio/minimum 60 FPS, 447 węzłów bazowo i 448 z aktywnym bossem, po 360 klatek.
- Desktop 0.21: HTTP 200, 24/24 zakładki, stabilny modeler i warstwy, 0 błędów konsoli; finalny EXE ma 1 926 656 bajtów.

## 0.20.0 — 2026-07-14

- Dodano pierwszy proceduralny dungeon `zapomniany_gaj`: deterministyczny korytarz i arena w budżecie 17 węzłów, 3 grup MultiMesh i 8 uproszczonych kształtów kolizji.
- Dodano leniwe budzenie bossa po odkryciu lokacji; przed wejściem Pradawny Strażnik nie zajmuje runtime ani budżetu sceny.
- Dodano `pradawny_straznik` z dwiema fazami, zapowiadanym Runicznym uderzeniem w kole i Promieniem strażnika w pasie.
- Voxelowy boss ma co najmniej 300 voxeli połączonych w 5 grup rysowania oraz osobne wskazówki fazy i telegraphów.
- Dodano HUD bossa z nazwą, fazą i aktualizowanym paskiem zdrowia; panel pokazuje się już przy rozpoczęciu telegraphu.
- Save v5 zapisuje pokonanych bossów i migruje starsze stany bez utraty dotychczasowego postępu.
- Zwycięstwo jest atomowe i idempotentne: dokładnie raz przyznaje `rdzen_straznika`, 360 XP i 40 złota, a ponowne zdarzenie nie duplikuje łupu.
- F9 rekoncyliuje dungeon z zapisem: odświeża żywego bossa do pełnego zdrowia i fazy 1 przed zwycięstwem albo usuwa go po zapisanym zwycięstwie.
- Dodano strefę wykluczenia dekoracji i spłaszczenie terenu areny bez usuwania streamowanego mesha oraz kolizji; leash bossa jest zgodny z markerem areny.
- Dane startowe obejmują 5 ras, 7 klas, 52 zdolności, 13 przedmiotów, 3 stworzenia, 3 tabele łupu i 5 receptur.
- Wszystkie 23 zestawy headless i 3 zestawy wizualne Godota przeszły; `dungeon_exclusion_test` zaliczył 5 kontroli, a soak zakończył się przy 440 węzłach wobec limitu 470.
- Benchmark bazowy Intel UHD 620 w OpenGL Compatibility: średnio/minimum 60 FPS, 440 węzłów, 360 klatek.
- Benchmark z aktywnym bossem: średnio/minimum 60 FPS, 441 węzłów, 360 klatek.
- Gotowa aplikacja desktopowa: HTTP 200, 128/128 kontroli na 24 zakładkach, 0 błędów strony, konsoli, żądań i odpowiedzi HTTP.

## 0.19.0 — 2026-07-14

- Dodano drugą w pełni grywalną klasę: Shaman z osobnym zasobem Spirit oraz fizyczną staminą zachowaną dla uniku.
- Dodano Pocisk ducha, Totem odnowy i dynamiczny trzeci slot zależny od specjalizacji.
- Przywoływacz Duchów używa Echa przodków, a Tkacz Burz Łańcucha błyskawic przeskakującego między celami.
- Dodano modal `C` do wyboru Warrior/Shaman i jednej z dwóch specjalizacji; modal działa myszą i klawiaturą, pauzuje świat i nie koliduje z craftingiem.
- Dodano klasowy kostur proceduralny, podstawowy dystansowy atak Shamana oraz rozwój biegłości kosturów.
- Dodano przedmiot `kostur_poczatkujacego` i recepturę `kostur_z_galezi` dostępną przy stole roboczym.
- HUD pokazuje aktualną klasę, specjalizację, Staminę i Spirit oraz dynamiczne nazwy trzech zdolności.
- Dodano lekkie voxelowe VFX Pocisku ducha, Totemu, Echa przodków i Łańcucha błyskawic.
- Save v4 zapisuje i waliduje parę klasa–specjalizacja, migruje starsze zapisy i poprawnie przebudowuje klasę po F9.
- Specjalizacje są w prototypie odblokowane od poziomu 1, aby można było porównywać style; docelowy próg pozostaje na poziomie 10.
- Wszystkie 20 zestawów testów Godota przeszło; soak utrzymał 419 węzłów.
- Benchmark Intel UHD 620 w OpenGL Compatibility: średnio 59,5 FPS, minimum 57 FPS przy 419 węzłach i 360 klatkach pomiaru.
- Gotowa aplikacja desktopowa przeszła 128/128 kontroli na 24 zakładkach bez błędów strony, konsoli, żądań ani odpowiedzi HTTP.

## 0.18.0 — 2026-07-14

- Dodano cztery stanowiska rzemieślnicze 3D: stół alchemiczny, kowadło z kuźnią, zestaw pierwszej pomocy oraz ognisko ze stołem roboczym.
- Dodano menu receptur filtrowane według stanowiska, profesji, poziomu i posiadanych składników.
- Menu obsługuje wybór ilości oraz pełny przepływ myszą i klawiaturą.
- Zamknięto trzy pętle produkcyjne: gałęzie → drewniany miecz, len → bandaż oraz zioła z fiolką → mikstura leczenia.
- Bandaż leczy 35 HP, a szybkie użycie przedmiotu najpierw wybiera leczenie, dopiero potem wyposażenie broni.
- Format stanu zasobów v2 zapisuje znacznik czasu potrzebny do obliczania respawnu offline.
- Czas offline jest ograniczony do 30 dni, a cofnięcie zegara systemowego nie tworzy ujemnego ani sztucznie wydłużonego postępu.
- Wszystkie 13 zestawów testów przeszły; weryfikacja centrum zakończyła się wynikiem 128/128.
- Testy szczegółowe: teren 33 307 kontroli, zasoby 51, stanowiska i crafting 49, respawn offline 14; soak utrzymał 369 węzłów przez 450 klatek.
- Benchmark Intel UHD 620 w OpenGL Compatibility: średnio 60,1 FPS, minimum 58,0 FPS przy 369 węzłach i 360 klatkach pomiaru.
- Panel craftingu ma 1080×620 px i mieści się w bazowym oknie 1280×720.

## 0.17.0 — 2026-07-14

- Zastąpiono płaskie płyty chunków ciągłym, schodkowym terenem FastNoiseLite o zakresie od -0,5 do 1,0 m.
- Każdy chunk nadal używa jednego mesha terenu i jednej kolizji, a dekoracje dopasowują się do wysokości.
- Dodano sześć profesji dostępnych dla wszystkich klas: Górnictwo, Zielarstwo, Wędkarstwo, Pierwsza pomoc, Alchemia i Kowalstwo.
- Dodano XP i poziomy profesji, progi odblokowań, skill checki, receptury i transakcyjny crafting.
- Dodano cztery zasoby świata: żyłę złota, zioło, młode drzewo i łowisko.
- Interakcja `E` obsługuje czas zbierania, przerwanie po odejściu, łup, XP profesji, wyczerpanie i respawn.
- Zapis gry v3 przechowuje pełny stan profesji oraz każdego punktu zbierania.
- Rozszerzono HUD o poziomy wszystkich profesji i sterowanie zbieraniem.
- Benchmark Intel UHD 620: średnio i minimum 60 FPS przy 310 węzłach oraz 360 klatkach pomiaru.
- Testy: teren 33 307 kontroli, profesje 34, zasoby 51, pełny smoke i soak — zaliczone.

## 0.16.0 — 2026-07-14

- Potwierdzono wydajność na Intel UHD 620: średnio 57,2 FPS, minimum 43 FPS przy 289 węzłach i 360 klatkach pomiaru.

- Dodano strumieniowany świat: 5 aktywnych chunków 16×16, deterministyczny seed i etapową budowę po 2 chunki na klatkę.
- Dodano Zwiadowczynię Mirę, proceduralny model NPC oraz znaczniki dostępnego i gotowego zadania.
- Dodano trzy zadania z przyjmowaniem, postępem i oddawaniem: walka, zbieranie i eksploracja.
- Dodano Kamiennego Żuka z telegraphem szarży, własnym modelem voxelowym, XP i łupem rudy.
- Dodano bibliotekę proceduralnych materiałów 8/16 px z filtrem nearest.
- Rozszerzono zapis o odkryte lokacje oraz pełny stan łańcucha zadań.
- Rozszerzono HUD o dialog, aktualny cel oraz diagnostykę streamingu świata.
- Dodano dane Kamiennego Żuka i jego tabelę łupów do startera oraz eksportu runtime.
- Zainstalowano i zweryfikowano przypięty Godot MCP jako lokalne narzędzie automatyzacji Codexa.
- Test integracyjny przechodzi 41 kontroli, test soak utrzymuje 289 węzłów, a moduły chunków/NPC/Żuka mają osobne testy.

## 0.15.0 — 2026-07-14

- Zastąpiono placeholder gracza proceduralnym, przyjaznym modelem Purrianina: 2 sylwetki, 20 twarzy, 20 fryzur, 5 palet, płaskie oczy, uszy i segmentowy ogon.
- Dodano przełączalne moduły wyposażenia: napierśnik, miecz i tarcza.
- Dodano proceduralne animacje idle, chodu, ataku, trafienia, śmierci i obrotu podczas ataku obszarowego.
- Dodano trzy grywalne zdolności Warriora: Potężne cięcie, Taniec ostrzy i Okrzyk bojowy.
- Aktywowano specjalizację Mistrz Ostrza, która zmienia koszt, cooldown, obrażenia i zasięg Wiru stali.
- Dodano biom Purriańska Łąka generowany deterministycznie i zoptymalizowany przez MultiMesh.
- Dodano przyjazny model Leśnego Slime’a z ponad 100 voxelami pogrupowanymi w maksymalnie 6 wywołań renderowania.
- Dodano zadanie „Pierwsze kroki: zielona plaga” z postępem 0/3, zapisem oraz jednorazową nagrodą.
- Rozszerzono HUD o zdolności, cooldowny, specjalizację i aktualny cel zadania.
- Rozszerzono zapis o specjalizację i stan questów.
- Benchmark na Intel UHD 620 osiągnął średnio i minimalnie 60 FPS przy 168 węzłach w próbce 360 klatek.
- Zaktualizowano dane startowe, dokumentację, testy i tracker produkcji.

## 0.14.0 — 2026-07-14

- Dodano pierwszy grywalny projekt Godot 4.7 z rendererem Compatibility, areną voxelową i kamerą TPP.
- Purrian Warrior porusza się, atakuje mieczem, wykonuje unik, otrzymuje obrażenia, używa mikstur i odradza się po pokonaniu.
- Trzy leśne slime’y ścigają gracza, atakują, otrzymują obrażenia, dają XP i tworzą loot po śmierci.
- Dodano HUD zdrowia, staminy, XP, poziomu, biegłości miecza, komunikatów i plecaka.
- Dodano zapis/wczytanie przez F5/F9, autosave po zebraniu przedmiotu oraz podstawowe wyposażanie broni.
- Loader danych przeszedł testy w Godot 4.7; poprawiono zgodność z nowym słowem zastrzeżonym `trait`.
- Generator meshy stosuje greedy meshing: jednokolorowa płyta 4×4 jest redukowana do sześciu quadów.
- Podłoże areny używa MultiMesh zamiast dziesiątek osobnych obiektów.
- Modeler otrzymał prostokątne zaznaczenie oraz kopiowanie fragmentów między warstwami z undo/redo.
- Gra automatycznie użyje kompletnego modelu Purrianina opublikowanego w danych CubeForge, gdy taki asset będzie dostępny.
- Dodano skróty do uruchamiania gry, otwierania projektu w Godot i podmieniania eksportu danych.

## 0.13.0 — 2026-07-13

- Dodano **Asset Studio** z miniaturami modeli, filtrowaniem kategorii, licznikiem użyć i przejściem z assetu z powrotem do Modelera.
- Formularze pokazują bezpośrednie i odwrotne powiązania danych; zmiana ID aktualizuje również wieloelementowe referencje `refs:`.
- Import projektu otrzymał podgląd konfliktów oraz tryby: zastąpienie, tylko modele, scalanie z zachowaniem bieżących danych i scalanie z nadpisaniem konfliktów.
- Dodano trzy lokalne migawki historii, ręczne punkty przywracania i ostrzeżenia przed usunięciem rekordu używanego przez inne dane.
- Modeler obsługuje kategorie środowiska: drzewa, skały, chmury, rośliny, budynki, teren i efekty.
- Dodano presety drzewa, skały i chmury, generator pudełka, pustego pudełka, kuli, elipsoidy, walca i stożka.
- Dodano profile środowiska 48×48×96, środowiska HD 64×64×128 i eksperymentalny 96×96×192 oraz czytelny licznik budżetu voxeli i trójkątów.
- Warstwy można grupować, izolować, obracać o 90°, przesuwać i wyciągać; wszystkie te operacje współpracują z undo/redo.
- Publikowane modele zapisują miniaturę WebP. Assety środowiska trafiają do biblioteki modeli bez tworzenia sztucznego przedmiotu.
- Dodano osadzone favicony, dzięki czemu aplikacja nie generuje już błędu żądania `favicon.ico`.

## 0.12.0 — 2026-07-13

- Purrianie zastąpili Lunari jako pierwsza autorska rasa i domyślny wybór startera.
- Dodano pasywkę **Koci instynkt** (+6% szybkości), paletę granatowego futra oraz 220 slotów wyglądu przeliczone dla nowej piątki ras.
- Modeler otrzymał preset **Purrianin HD** z kocimi uszami, segmentowym ogonem, szalikiem i płaskimi świetlistymi oczami.
- Rysy zwykłej postaci są teraz kolorami na powierzchni twarzy, bez wystających oczu, ust ani rumieńców.
- Zaplanowano widoczną zbroję jako osobne warstwy hełmu, torsu, rękawic, butów i broni nakładane na bazowe ciało.

## 0.11.2 — 2026-07-13

- Zmieniono Postać chibi HD z bojowego, kontrastowego wyglądu na przyjaznego bohatera.
- Dodano większe niebieskie oczy z refleksami, mały uśmiech, rumieńce i miękką brązową fryzurę.
- Czarne rękawice zastąpiono jasnymi dłońmi i niebieskimi rękawami; strój otrzymał łagodniejszą pastelową paletę.
- Preset ma 7347 voxeli, 17 kolorów i około 7744 trójkątów po odrzuceniu wewnętrznych ścian.

## 0.11.1 — 2026-07-13

- Przebudowano preset na **Postać chibi HD** bliższą docelowemu stylowi kolorowego voxelowego RPG.
- Głowa zajmuje około 44% wysokości, a krótkie nogi, duże buty, rękawice i naramienniki wzmacniają czytelną sylwetkę.
- Nowy model referencyjny ma 7717 voxeli, 16 kolorów i około 8056 trójkątów po odrzuceniu wewnętrznych ścian.
- Poprawiono rzut **Przód** i domyślną izometrię, aby zamiast tyłu od razu pokazywały twarz modelu.

## 0.11.0 — 2026-07-13

- Dodano profile rozdzielczości Modelera: mały asset, postać i **Postać HD 32×32×64**.
- Rozszerzono własne przestrzenie robocze do 48×48 i 96 poziomów wysokości.
- Nowy preset Postać HD ma 5688 voxeli oraz osobne detale twarzy, włosów, stroju, pasa, dłoni i butów.
- Format modelu v5 zapisuje `voxel_scale`; autozapis oraz undo/redo zachowują również wymiary przestrzeni.
- Godot odczytuje skalę bezpośrednio z assetu, jeśli wywołanie nie podaje jawnego nadpisania.
- Tracker Excel otrzymał kolumny profilu, siatki i skali voxela oraz zadanie T-027.

## 0.10.0 — 2026-07-13

- Dodano kategorię Modelera **Postać / element wyglądu** z wyborem rasy, ciała, twarzy, fryzury, male/female, body type 1/2 i wariantu 1–20.
- Biblioteka rezerwuje 220 lekkich slotów: 20 ciał, 100 twarzy i 100 fryzur dla pięciu ras.
- Generator postaci pozwala wybrać części i zapisać ich kombinację jako gotowy rekord `character_looks`.
- Publikowanie elementu postaci nie tworzy już przypadkowego wpisu w przedmiotach.
- Addon Godota potrafi znaleźć część wyglądu i złożyć ciało, twarz oraz fryzurę w jeden `Node3D`.
- Tracker Excel otrzymał arkusz **Wyglądy** i zadania produkcyjne dla całej biblioteki.

## 0.9.1 — 2026-07-13

- Kółko myszy nad siatką przeskakuje teraz wyłącznie między istniejącymi warstwami.
- Przyciski Wyżej/Niżej oraz PageUp/PageDown korzystają z tej samej nawigacji i pomijają puste wysokości.
- Nawigacja nie tworzy nowych warstw; pustą wysokość można nadal świadomie wybrać suwakiem.

## 0.9.0 — 2026-07-13

- Dodano narzędzie Kształty dostępne także skrótem `6`.
- Dostępne są linia, obrys i wypełnienie prostokąta, obrys i wypełnienie kwadratu oraz obrys i wypełnienie koła.
- Podczas przeciągania siatka pokazuje półprzezroczysty podgląd kształtu przed zapisaniem.
- Lewy przycisk dodaje kształt, a prawy usuwa go z warstwy.
- Cały kształt jest pojedynczą operacją undo/redo i respektuje symetrię X/Z.

## 0.8.0 — 2026-07-13

- Przewijanie wysokości nie dodaje nawet tymczasowego wiersza do listy warstw.
- Pusta wysokość jest oznaczona jako podgląd i staje się warstwą dopiero po narysowaniu voxela.
- Dodano malowanie bezpośrednio w podglądzie 3D z dokładnym wybieraniem widocznej powierzchni.
- Tryb `Jedna kostka` maluje jeden wskazany voxel.
- Tryb `Cała połączona ścianka` maluje ciągłą, odsłoniętą powierzchnię modelu.
- W trybie malowania kliknięcie maluje, przeciągnięcie obraca, Shift+przeciągnięcie przesuwa, a kółko przybliża.

## 0.7.1 — 2026-07-13

- Naprawiono tworzenie pustej warstwy podczas zwykłego wybierania warstwy z listy.
- Odczyt widoczności, blokady i podglądu niższej warstwy nie modyfikuje już modelu.
- Nowa warstwa jest zapisywana dopiero po dodaniu, duplikowaniu, zmianie jej ustawień albo narysowaniu voxela.

## 0.7.0 — 2026-07-13

- Modeler publikuje gotowy model bezpośrednio jako broń, pancerz, miksturę, materiał, narzędzie lub zwykły przedmiot.
- Modele voxelowe mogą być osadzone w danych projektu pod odwołaniem `cubeforge://models/<id>`.
- Godot potrafi zbudować `ArrayMesh` z osadzonych voxeli i utworzyć `MeshInstance3D` dla przedmiotu.
- Przedmioty użytkowe otrzymały czas użycia, ruch podczas używania, przerwanie obrażeniem, czas efektu, cooldown i opis efektu.
- Projekt przykładowy zawiera miksturę leczenia oraz godzinny eliksir pośpiechu.

## 0.6.0 — 2026-07-13

- Dodano definicje uniwersalnych efektów statystyk oraz edytowalne profile wag dla każdej klasy.
- Strength, Agility, Intellect, Stamina i Spirit działają na wszystkie klasy, niezależnie od głównej statystyki.
- Dodano arkusz statystyk postaci z wyborem klasy, poziomu, wyposażenia i ręczną symulacją wartości.
- Agility zwiększa ruch i unik również magowi; profil klasy steruje wyłącznie wkładem do Mocy klasy.
- Dodano Critical Strike, Haste, Mastery i Versatility jako ratingi zależne od poziomu.
- Dodano typy pancerza cloth, leather, mail i plate oraz listę dozwolonych pancerzy dla klas.
- Przedmioty przechowują komplet statystyk podstawowych i dodatkowych.
- Runtime Godota oblicza statystyki klasy i odrzuca wyposażenie niedozwolonego typu.
- Tracker Excel otrzymał arkusze Statystyki i Profile statystyk oraz rozszerzoną tabelę przedmiotów.

## 0.5.0 — 2026-07-13

- Dodano kreator biegłości rodzajów broni rosnących przez poprawne używanie.
- Dodano profesje dostępne dla wszystkich: górnictwo, wędkarstwo, pierwszą pomoc, alchemię, kowalstwo i krawiectwo.
- Kreator receptur ma wizualne wiersze „przedmiot + ilość” korzystające ze wspólnej bazy przedmiotów.
- Rozbudowano kreator przedmiotów o sloty, stosy, poziomy, biegłość broni i tryb losowych afiksów.
- Dodano kreatory afiksów oraz pul losowych cech z filtrami tagów, poziomu i wagami.
- Dodano podgląd losowania wariantu przedmiotu.
- Runtime Godota potrafi naliczać biegłości, wykonywać crafting atomowo i losować warianty przedmiotów.
- Tracker Excel zawiera nowe arkusze Biegłości, Profesje i Afiksy oraz rozbudowane Przedmioty i Receptury.

## 0.4.3 — 2026-07-13

- Uodporniono wybór warstwy na przebudowy miniatur i różne miejsca kliknięcia w karcie.
- Kliknięcie miniatury, nazwy lub tła karty korzysta teraz z jednego stałego mechanizmu wyboru.
- Aktywna karta ma dodatkową etykietę „AKTYWNA”.
- Karty warstw można wybierać klawiszami `Enter` i `Spacja`.

## 0.4.2 — 2026-07-13

- Naprawiono samoczynne wydłużanie strony i przesuwanie edytora w dół.
- Obszar roboczy jest teraz ograniczony do wysokości okna, a panel warstw przewija się niezależnie.
- Lista i miniatury warstw nie są już przebudowywane przy każdej klatce rysowania i zmianie rozmiaru.
- Poprawiono zachowanie układu w mniejszych oknach.

## 0.4.1 — 2026-07-12

- Warstwy są teraz pokazane jako wizualny stos z miniaturami zawartości.
- Nad siatką dodano duże przełączniki „Niżej” i „Wyżej” oraz nazwę aktywnego plastra.
- „Dodaj nad” wstawia warstwę bezpośrednio nad aktywną; zajęte wyższe warstwy są bezpiecznie przesuwane.
- `Page Up` i `Page Down` przełączają wysokość bez odrywania ręki od narzędzi.

## 0.4.0 — 2026-07-12

- Rozbudowany podgląd 3D: pełna orbita kamery, przesuwanie, zoom i siatka podłoża.
- Dodane rzuty izometryczny, z góry, z przodu i z boku.
- Dodany tryb wyraźnych krawędzi oraz wskaźnik osi XYZ.
- Dodany edytor warstw z nazwami, widocznością, blokadą, duplikowaniem i usuwaniem.
- Format modelu v2 zapisuje metadane warstw i zachowuje zgodność z wcześniejszymi plikami.

## Unreleased

- Rebranding całej warstwy użytkowej z dawnej nazwy na `CubeForge` i `CubeForge Modeler`.
- Nowe nazwy artefaktów: `CubeForge.exe`, `CubeForge_Tracker.xlsx`, `cubeforge_game_data.json` i `model.cubeforge.json`.
- Lekka aplikacja Windows `CubeForge.exe` oparta o Neutralinojs/WebView2.
- Pojedynczy plik wykonywalny z osadzonym centrum i modelerem.
- Pełna dokumentacja projektu i instrukcje dla agentów AI.
- Tracker Excel z dashboardem, roadmapą i tabelami systemów.

## 0.2.0 — Character systems

- 5 ras z wariantami male/female.
- 7 klas.
- 14 specjalizacji.
- 14 małych drzewek talentów.
- Generator postaci i progresja XP.
- Pędzel malowania istniejących voxeli.
- Rozszerzony loader Godota.

## 0.1.0 — Toolkit foundation

- Centrum danych.
- Modeler voxelowy.
- Walidacja i eksport.
- Schemat JSON.
- Pierwsza wersja addonu Godota.
