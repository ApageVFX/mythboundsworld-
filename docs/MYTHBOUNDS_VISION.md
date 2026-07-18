# Mythbounds — kanoniczna wizja gry

Status: **zaakceptowany kierunek produktu po wersji 0.36**.  
Ten dokument opisuje docelowe doświadczenie. Nie oznacza, że wszystkie wymienione systemy już działają. Stan implementacji pozostaje w `ROADMAP.md` oraz trackerze Excel.

## Jedno zdanie

Mythbounds jest kolorowym, zwinnym voxelowym action RPG o dalekiej podróży przez proceduralne krainy, z tempem i swobodą eksploracji inspirowanymi Cube World Alpha oraz progresją statystyk, profesji, wyposażenia i klas inspirowaną klasycznymi MMORPG.

## Inspiracja i własna tożsamość

Cube World Alpha jest referencją dla:

- rytmu biegania, wspinania, walki i odkrywania;
- dużej roli krajobrazu, odległych sylwetek i spontanicznych celów;
- lekkiego HUD-u, czytelnej minimapy i kolorów zagrożenia;
- małej liczby aktywnych zdolności oraz szybkiej reakcji postaci.

World of Warcraft jest referencją dla:

- podstawowych i dodatkowych statystyk;
- odmiennych wag statystyk dla klas;
- profesji, receptur i poziomów biegłości;
- slotów wyposażenia, afiksów i przyszłych gemów;
- klas, specjalizacji i niewielkich drzewek talentów.

Mythbounds nie kopiuje nazw, kodu, map, modeli, muzyki, tekstur, ikon ani dokładnego layoutu UI innych gier. Wszystkie assety, nazwy świata, układy dungeonów, fabuła i interfejs muszą pozostać autorskie.

## Filary

1. **Podróż przed checklistą** — gracz przede wszystkim biegnie, wspina się, obserwuje teren i wybiera własny kierunek.
2. **Zwinna walka** — celowanie, unik, pozycjonowanie, combo i krótki pasek umiejętności są ważniejsze niż długa rotacja.
3. **Świat z regionalnym charakterem** — każda kraina ma własny biom, zagrożenia, zasoby, muzykę, niebo i finał przygody.
4. **Wiele małych progresji** — poziom postaci, talenty, broń, Defense i profesje rozwijają się równolegle.
5. **Loot, który zmienia decyzje** — przedmiot ma bazę, statystyki, afiksy i później gemy; sam kolor rzadkości nie wystarcza.
6. **Co-op bez kradzieży nagród kluczowych** — zwykły loot jest wspólny i szybki, boss zapewnia osobisty przydział dla każdego gracza.

## Docelowy co-op: 1–8 graczy

- Mythbounds działa solo oraz jako hostowana sesja dla maksymalnie ośmiu graczy: host + do siedmiu gości.
- Limit host + jeden gość w wersji 0.36 jest wyłącznie ograniczeniem pierwszego prototypu sieciowego, a nie limitem projektu.
- Stabilizacja sieci przebiega etapami 2 → 4 → 8 graczy.
- Interest management replikuje klientowi tylko chunki, encje i zdarzenia w jego obszarze, dzięki czemu drużyna może rozdzielić się w krainie.
- Spotkania skalują się według aktywnych uczestników: najpierw składem, rolami i mechanikami, a dopiero później umiarkowanie HP.
- Boss może utworzyć do ośmiu niezależnych `personal_loot_claim`, po jednym dla każdego uprawnionego uczestnika.

## Hierarchia świata

```text
świat i seed
└─ krainy / regiony
   ├─ chunki streamowane wokół graczy
   ├─ 1 wioska; 2 tylko w dużej krainie
   ├─ 1 główny dungeon; szansa na drugi opcjonalny
   ├─ regionalny miniboss albo boss terenowy
   ├─ dzikie obozowiska, patrole i zasoby
   ├─ dzikie studnie, kapliczki, ruiny i wejścia do dungeonów
   └─ zadanie finałowe prowadzące do następnej krainy
```

Krainy są generowane deterministycznie z `world_seed`, `generator_version` i współrzędnych regionu. Zmiany graczy zapisujemy jako różnice, a nie jako pełną kopię świata.

## Rozmiar i wioski krainy

- Kraina standardowa ma dokładnie jedną wioskę.
- Kraina oznaczona jako duża może mieć dwie wioski.
- Druga wioska powstaje tylko wtedy, gdy generator znajdzie dwa poprawne miejsca oddalone co najmniej o sześć chunków i nie bliżej niż trzy chunki od granicy regionu.
- Gdy warunki nie są spełnione, region pozostaje z jedną wioską zamiast ściskać dwie osady.
- Pozycje wiosek są losowane z seedu, ale wykluczają lawę, strome zbocza, arenę bossa, dungeon i nieprzekraczalne przeszkody.
- Drogi łączą wyłącznie wioski. Kapliczki, studnie, ruiny, dungeony i inne POI pozostają dzikimi odkryciami.

Wioska może być rasowa albo mieszana. Zapewnia co najmniej punkt odrodzenia, kupca ogólnego i jedną usługę zależną od regionu. Większe osady mogą mieć trainera, recipe merchanta, blacksmitha przy kowadle i dodatkowych NPC questowych.

## Pętla krainy

1. Gracz przekracza granicę regionu; pojawia się duża, krótka nazwa krainy, zmieniają się muzyka, atmosfera, skybox i paleta mgły.
2. Odczytuje krajobraz, odkrywa wioskę, patrol, drogę albo dziki POI.
3. Otwiera regionalny rozdział zadań przez NPC, patrol lub odkrycie charakterystycznego miejsca.
4. Zbiera zasoby, rozwija profesje, znajduje przepisy i ulepsza wyposażenie.
5. Rozwiązuje dwa lub trzy regionalne problemy: obozowisko wroga, miniboss, ratunek, wydarzenie środowiskowe albo eksploracja.
6. Pokonuje co najmniej jeden główny dungeon. Drugi dungeon, jeżeli został wygenerowany, jest opcjonalnym wyzwaniem z dodatkową pulą nagród.
7. Wykonuje finał regionu: boss terenowy, boss dungeonu albo powiązany zestaw obu celów, zależnie od szablonu krainy.
8. Otrzymuje wskazówkę lub quest prowadzący do sąsiedniej krainy. Gracz nadal może pozostać i kończyć poboczne odkrycia.

Regionalny quest nie odsłania wszystkich ikon od razu. Ma dawać kierunek i kontekst, nie zamieniać eksploracji w listę punktów GPS.

## Pierwsze trzy biomy

### Verdant Forest

- jasny zwykły las, zielone polany, łagodne góry i rzeki;
- startowe zioła, kamień, drewno opałowe i rudy niskiego tieru;
- leśne zwierzęta, bandyci, slime’y i terenowe obozowiska;
- pierwszy czytelny, klasyczny dungeon z wysokim dachem i zejściem pod ziemię.

### Gloamwood

- mroczny las, chłodniejsza paleta, gęstsza mgła i światło przesączające się między koronami;
- przeklęte rośliny, grzyby, duchy i bardziej agresywne patrole;
- dungeon ruin, katakumb albo zarośniętej świątyni;
- muzyka spokojna podczas podróży i gęstsza przy zagrożeniach.

### Ashen Caldera

- kraina lawy, skał wulkanicznych, popiołu i gorących jaskiń;
- rzeki lawy można przeskakiwać albo szybko przekraczać, ale kontakt zadaje host-authoritative obrażenia na sekundę;
- ogniste stworzenia, rudy wysokiej temperatury i zioła odporne na popiół;
- dungeon może być kuźnią, cytadelą albo siecią tuneli wulkanicznych.

Docelowo powstanie 10–20 biomów, ale każdy nowy biom musi otrzymać własne zasoby, populację, atmosferę i przynajmniej jeden wariant dungeonu. Nie dodajemy biomu będącego tylko zmianą koloru trawy.

## Podróż i zdolności wspólne

Każda klasa używa wspólnego zestawu zdolności podróżnych:

- sprint;
- skok i automatyczne wejście na pojedynczy voxel;
- unik/fikołek;
- wspinanie po drzewach, skałach i przygotowanych ścianach;
- skradanie;
- pływanie i później prowadzenie łodzi;
- później lotnia.

Zdolności podróżne nie zajmują klasowego paska ośmiu umiejętności. Mogą rozwijać własną biegłość lub być ulepszane punktami przygody, ale nie mogą blokować podstawowego ukończenia pierwszej krainy.

Świat nie jest survivalem z pełną destrukcją:

- drzew nie można ścinać;
- ziemi i skał nie można dowolnie kopać;
- materiały podnosi się z luźnych kamieni, martwego drewna, roślin, żył i interaktywnych złóż;
- materiały wybuchowe mogą usuwać wyłącznie oznaczone blokady przy jaskiniach i sekretach;
- eksplozja nie modyfikuje dowolnego chunka i nie tworzy trwałych dziur poza autorskim punktem destrukcji.

## Obozowanie

Gracz zbiera luźny kamień i drewno opałowe, a następnie może postawić:

- ognisko — światło, podstawowy crafting i punkt odpoczynku;
- sleeping bag — słabszy sen i większa szansa przerwania;
- namiot — lepszy odpoczynek i mniejsze ryzyko spotkania.

Podczas leżenia noc płynie `5×`. Odpoczynek może przerwać zwierzę, wrogi patrol albo inne spotkanie biomu. W co-opie przyspieszenie czasu wymaga zgody wszystkich żywych graczy albo przebywania pozostałych w bezpiecznym stanie odpoczynku.

## Walka i pasek umiejętności

- Walka jest celowana i odbywa się w czasie rzeczywistym.
- Gracz zaczyna z trzema prostymi zdolnościami klasowymi.
- Pełna klasa wraz ze specjalizacją ma docelowo osiem aktywnych zdolności do wyboru.
- Pasek ma osiem przypisywalnych slotów; podstawowy atak może pozostać pod LPM niezależnie od paska.
- Każda klasa NPC korzysta z tych samych rekordów zdolności, kosztów, cooldownów i telegraphów co gracz.
- Animacja, hitbox, dźwięk i efekt trafienia muszą być krótkie oraz czytelne przy wielu celach.

## Kolor zagrożenia zamiast poziomu przeciwnika

Poziom i budżet statystyk przeciwnika nadal istnieją wewnętrznie, ale normalny HUD nie pokazuje liczby poziomu. Nazwa, obrys i marker używają klasyfikacji względem aktualnej postaci:

| Kolor | Znaczenie |
|---|---|
| Szary | trywialny przeciwnik lub małe zwierzę; mała albo zerowa nagroda |
| Zielony | łatwy |
| Żółty | równorzędny |
| Pomarańczowy | trudny |
| Czerwony | skrajnie trudny; wymaga przygotowania, grupy albo bardzo dobrej gry |
| Niebieski | rozpoznany przyjazny NPC |

Nierozpoznany patrol z dystansu nie dostaje od razu niebieskiej lub wrogiej etykiety. Pokazuje neutralny znak obserwacji; dopiero podejście, zachowanie albo rozpoczęcie ataku ujawnia nastawienie. Dzięki temu gracz decyduje, czy strzela z daleka, czy ryzykuje kontakt.

## Combo i przełamywanie silnego celu

Silniejszy cel może początkowo niemal całkowicie odbijać surowe obrażenia. Kolejne poprawne trafienia bez przerwania budują `pressure_combo`, które przełamuje część regionalnej odporności:

```text
effective_damage = normal_damage × threat_penalty × combo_break_multiplier
```

Zasady:

- zielony i żółty przeciwnik nie blokują normalnych obrażeń przez combo;
- pomarańczowy pozwala stopniowo odzyskać pełne normalne obrażenia;
- czerwony zaczyna od obrażeń śladowych, a wysokie combo pozwala dojść do użytecznego, lecz nadal niższego pułapu;
- boss może mieć własne progi faz, ale nie może wymagać jednej konkretnej szybkości broni;
- trafienie, unik lub umiejętność podtrzymują combo; otrzymanie silnego ciosu albo długa przerwa je resetują;
- okno podtrzymania skraca się łagodnie przy wysokich wartościach, lecz zawsze pozostawia co najmniej jedno pełne okno ataku najwolniejszej dozwolonej broni;
- combo nie omija immunitetu mechanicznego, niewrażliwej fazy ani brakującego wymaganego narzędzia.

Pierwsze wartości testowe: 2,2 s do 19 combo, 1,8 s przy 20–49 i 1,5 s od 50; muszą zostać skalowane przez tempo broni i zweryfikowane na Warriorze, Shamanie oraz Hunterze.

## Progresja postaci

### Poziom i punkty

- Maksymalny poziom pozostaje początkowo 50.
- Każdy nowy poziom daje jeden `character_point`.
- Punkty można wydawać w krótkim drzewku klasy, specjalizacji albo przygody.
- Drzewka pozostają małe dzięki węzłom o kilku rangach i znaczącym rozwidleniom zamiast dziesiątek bonusów `+1%`.
- Reset jest usługą trainera w wiosce i kosztuje złoto; koszt rośnie do miękkiego limitu, a po dłuższym czasie maleje.

### Rasa, klasa i specjalizacja

- Rasa daje co najmniej jedną pasywkę oraz tożsamość wizualną.
- Racial active może być dodany później, ale nie powinien być obowiązkowym źródłem DPS.
- Klasa określa zasób, podstawowe zdolności i preferowane statystyki.
- Specjalizacja odblokowuje się docelowo na poziomie 10 i wyraźnie zmienia styl.
- Płeć i body type są wyłącznie kosmetyczne.

### Biegłość broni

- Udane trafienia właściwym typem broni zwiększają jego biegłość.
- Trening ma malejącą szansę postępu przy przeciwniku szarym i nie rośnie przez uderzanie obiektu bez zagrożenia.
- Biegłość zwiększa skuteczność broni w małym, kontrolowanym zakresie; nie zastępuje poziomu, statystyk ani jakości przedmiotu.
- Limit startowy to 300, zachowując istniejący kontrakt mieczy i kosturów.

### Defense

- `Defense` jest wspólną biegłością 1–300.
- Rośnie po otrzymaniu albo poprawnym zablokowaniu niezerowych obrażeń od zielonego lub silniejszego przeciwnika.
- Obrażenia środowiskowe, samookaleczenie, sojusznik oraz wielokrotne ticki tego samego efektu nie mogą jej bez końca trenować.
- Defense daje mały bonus do redukcji fizycznej, bloku i odporności na stagger, z twardym limitem zapobiegającym nieśmiertelności.

### Profesje

Wszystkie klasy mogą rozwijać początkowe sześć profesji:

- Mining;
- Herbalism;
- Fishing;
- First Aid;
- Alchemy;
- Blacksmithing.

Profesja rośnie przy poprawnym zbieraniu lub wytwarzaniu. Receptury mają `profession_id`, `required_skill`, składniki, stację i wynik. Mogą być:

- znane od początku;
- kupione u recipe merchanta;
- odblokowane automatycznie na progu profesji;
- zdobyte z zadania;
- wylosowane z potwora lub bossa.

### Znajomość biomu

Aby profesje nie kończyły progresji po jednorazowym wbiciu limitu,
obok globalnego poziomu istnieje **Znajomość biomu**:

- globalny poziom profesji (1–300) nigdy nie spada i pozostaje wspólny
  dla całej gry — filar trwałego postępu obowiązuje;
- każda para profesja × TYP biomu ma osobną Znajomość 0–50
  (np. Herbalism: Las 50, Mroczny Las 12, Lawa 0); druga kraina tego
  samego typu korzysta z tej samej Znajomości;
- zasoby wspólne (podstawowy kamień, drewno opałowe, zwykłe zioła)
  działają wyłącznie na poziomie globalnym — wejście do nowego biomu
  niczego nie odbiera;
- zasoby unikalne biomu mają progi Znajomości: tier podstawowy od 0
  (dłuższe zbieranie, mniejszy uzysk), kolejne tiery od 10/25/40;
- Znajomość rośnie tylko przy poprawnym zbieraniu lub przetwarzaniu
  zasobów danego typu biomu; wyższe tiery dają więcej punktów;
- tempo nauki Znajomości skaluje się z globalnym poziomem profesji
  (orientacyjnie do +50% przy 300), więc mistrz poznaje nowy teren
  szybciej niż nowicjusz;
- Znajomość odblokowuje: wyższe tiery zasobów biomu, większy uzysk,
  szansę na rzadki dodatkowy materiał, krótszy czas zbierania oraz
  opcjonalnie 1–2 receptury biomowe u lokalnego recipe merchanta;
- Znajomość zapisuje się per postać i nie resetuje się nigdy;
  pełny reset profesji per kraina (wzorzec Cube World 2019) pozostaje
  zakazany.

## Statystyki

Każda dozwolona statystyka działa na każdą klasę, ale profil klasy określa jej ofensywną wagę.

Podstawowe:

- Strength — moc fizyczna i udźwig;
- Agility — ruch, unik i moc klas zwinnościowych;
- Intellect — mana i moc magiczna;
- Stamina — zdrowie;
- Spirit — regeneracja zdrowia oraz zasobu.

Dodatkowe:

- Critical Strike;
- Haste;
- Mastery;
- Versatility;
- Armor;
- Dodge, Block i Parry tylko tam, gdzie wynikają z wyposażenia lub mechaniki klasy.

Agility na Magu nadal delikatnie zwiększa ruch i unik. Nie jest jednak tak skuteczna ofensywnie jak Intellect. Interfejs musi pokazywać efekt uniwersalny oraz wkład do `class_power`, aby gracz rozumiał różnicę.

## Wyposażenie i generator przedmiotów

Docelowe sloty noszone:

1. `head` — hełm;
2. `back` — szal albo peleryna;
3. `neck` — wisiorek;
4. `chest`;
5. `waist` — pasek;
6. `legs` — spodnie;
7. `hands` — rękawiczki;
8. `feet` — buty;
9. `ring_1`;
10. `ring_2`;
11. `trinket_1`.

Osobno istnieją `weapon` i `off_hand`. Pierwszy trinket wystarcza do pionowego wycinka; drugi może zostać dodany dopiero po testach ekranu i balansu.

Generator przedmiotu składa wynik z:

```text
baza przedmiotu
+ poziom budżetu krainy
+ rzadkość
+ pula afiksów właściwa typowi i biomowi
+ opcjonalna unikalna reguła
+ przyszłe sockety
```

Przedmiot proceduralny zapisuje seed albo ostateczne wylosowane pola, aby host i klient widzieli identyczny wynik. Gemy są etapem późniejszym: przedmiot może mieć 0–2 sockety zależnie od tieru, a gem dodaje jedną czytelną statystykę lub niewielki efekt. Socketów nie implementujemy przed stabilnym generatorem afiksów i ekranem porównania.

## Loot i co-op

### Zwykli przeciwnicy

- Host losuje jeden wspólny drop widoczny dla wszystkich.
- Kto pierwszy poprawnie podniesie przedmiot, zostaje właścicielem.
- Host atomowo oznacza drop jako odebrany; dwa jednoczesne żądania nie mogą go zduplikować.
- Materiały pospolite mogą później używać automatycznego podziału, ale nie jest to wymagane dla pierwszego co-opu.

### Boss i regionalny finał

- Boss tworzy jedną skrzynię spotkania.
- Każdy uprawniony uczestnik ma osobny, host-authoritative `personal_loot_claim`.
- Gracze mogą otwierać tę samą skrzynię po kolei, lecz cudze otwarcie nie zużywa nagrody innej osoby.
- Claim jest zapisany przed pokazaniem wyniku i przetrwa krótkie rozłączenie.
- Udział wymaga obecności w spotkaniu i minimalnego wkładu w walkę, leczenie albo wsparcie; samo wejście po śmierci bossa nie tworzy nagrody.

Drop może zawierać złoto, przedmiot, materiał bossa lub recepturę. Unikalne zwycięstwo i nagroda są jedną atomową transakcją.

## Śmierć i odrodzenie

- Gracz odradza się przy najbliższej wcześniej aktywowanej stacji/waystone; jeżeli żadnej nie ma, używa wioski regionu albo punktu startowego.
- Traci część niesionego złota i część XP bieżącego poziomu.
- Nigdy nie spada poniżej początku aktualnego poziomu i nie traci odblokowanych talentów, profesji ani biegłości.
- Pierwszy parametr do testów: 3% niesionego złota oraz 5% XP wymaganego na aktualny poziom, z możliwością korekty po testach.
- W co-opie host zatwierdza śmierć, karę i miejsce odrodzenia.

Waystone jest dzikim POI i nie staje się przez to węzłem sieci dróg.

## Bossowie, obozowiska i patrole

- Boss terenowy ma własny ograniczony obszar: szczyt, dolinę, jezioro lawy, ruiny albo arenę; nie wędruje przez całą krainę.
- Boss dungeonu kończy instancję lub wnętrze budynku.
- Dzikie obozowisko może być celem questa, źródłem skrzyni albo siedzibą patrolu.
- Patrole używają klas i potrafią rzucać właściwe czary.
- Patrol może być przyjazny, neutralny, rekrutowalny na czas krainy albo agresywny.
- Przyjazny patrol może dać quest, wskazówkę, tymczasowego towarzysza lub ostrzeżenie o zagrożeniu.

## Dungeony

- Dungeon jest fizycznym budynkiem albo czytelnym wejściem w świecie, a nie pozycją w menu.
- Szablon biomu wybiera bryłę, materiały, moduły pomieszczeń, przeciwników, pułapki i bossa.
- Standardowy dungeon może mieć wysoki dach, piętra oraz zejście pod ziemię.
- Pustynny wariant może być gigantyczną piramidą z tunelami i labiryntem.
- Wulkaniczny wariant może prowadzić przez kuźnię i tunele lawowe.
- Generator składa przygotowane moduły z gwarancją ścieżki wejście → cele → boss → wyjście; proceduralność nie może tworzyć nierozwiązywalnego labiryntu.
- Region ma jeden dungeon główny i konfigurowalną szansę na drugi opcjonalny.

## Zagadki świata i skarbce

Kraina ma oprócz walki także odkrycia w stylu klasycznych RPG:

- **kryształy aktywacyjne**: 2–4 kryształy ukryte w terenie krainy;
  aktywowanie wszystkich otwiera skarbiec (vault) z gwarantowaną skrzynią;
- **zagadki przyniesienia**: znaleziony przedmiot (relikt, klucz, totem)
  pasuje do mechanizmu w innym miejscu krainy — posąg, brama, ołtarz;
- **sekrety środowiskowe**: przejście za wodospadem, pęknięta ściana pod
  ładunek wybuchowy, platforma dostępna tylko wspinaczką lub lotnią;
- **skrzynia na końcu każdego dungeonu**: obok osobistego lootu bossa
  dungeon zawsze kończy się fizyczną skrzynią do otwarcia (w co-opie
  po kolei, personal claim);
- zagadki są opcjonalne: nagradzają eksplorację, nigdy nie blokują
  ukończenia krainy; generator gwarantuje rozwiązywalność (kryształy
  osiągalne bez przedmiotów z innych krain).

## Rodzina klas Vulpin (motyw lisa, walka dystansowa)

Pełny kanoniczny projekt: `CLASS_COMBAT_DESIGN.md`, sekcja 9b.

Kierunek zaakceptowany; wdrożenie po ustabilizowaniu pary Warrior/Shaman.

- **Fantazja**: zwinny lisi wędrowiec — chytrość, finта i dystans zamiast
  pancerza; sylwetka z lisimi uszami i ogonem, paleta rudo-kremowa.
- **Zasób**: Cunning (Przebiegłość) — buduje się trafieniami z dystansu
  i unikami, wydawany na triki.
- **Broń**: łuk lub miotane ostrza; LMB = strzał budujący zasób po
  trafieniu (kanon LMB–zasób–RMB), ładowany RMB = precyzyjny strzał.
- **Sloty startowe (4)**: Fox Step (dash z krótką niewidzialnością śladu),
  Trick Shot (rykoszet do drugiego celu), Snare Wire (pułapka spowalniająca),
  Den Decoy (wabik-lisek przejmujący aggro na kilka sekund).
- **Specjalizacje**: Trickster (pułapki, wabiki, kontrola) i Longshot
  (daleki zasięg, obrażenia krytyczne, egzekucje słabych celów).
- **Statystyki**: Agility jako główna ofensywna, Spirit wtórna.
- Patrol NPC klasy Vulpin strzela z dystansu i utrzymuje odstęp
  (rola Skirmisher/Artillery w istniejącym kontrolerze taktycznym).

## HUD i mapa

HUD jest lekki, kolorowy i autorski:

- dół ekranu: zdrowie, zasób klasy, stamina ruchowa i combo, gdy jest aktywne;
- pasek maksymalnie ośmiu umiejętności;
- minimapa 3D pokazująca ukształtowanie terenu, duże sylwetki i odkryte miejsca;
- pełna mapa pod `M`;
- regionalna nazwa pojawia się dużym napisem przy przekroczeniu granicy;
- HUD przeciwnika pokazuje kolor zagrożenia zamiast numeru poziomu;
- menu postaci obejmuje Character, Equipment, Talents, Professions, Weapon Skills, Defense, Quest Journal i Map.

Czytelność może być bardzo bliska odczuciu voxelowego action RPG, lecz ramki, ikony, font, układ, paleta i animacje pozostają własnym językiem Mythbounds.

## Muzyka i atmosfera

- Każdy biom ma spokojną warstwę podróży oraz wariant zagrożenia.
- Zmiana krainy uruchamia łagodny crossfade muzyki, blend skyboxu, mgły i koloru światła.
- Duży napis regionu nie zatrzymuje sterowania.
- Noc, obóz, wioska, dungeon i boss mogą dodawać warstwę sytuacyjną zamiast natychmiast ucinać utwór.
- Wszystkie utwory i efekty muszą być autorskie albo mieć licencję zgodną z dystrybucją gry.

## Kolejność wdrożenia

### Faza A — stabilny co-op fundamentu

1. Test na dwóch fizycznych komputerach.
2. Host-authoritative czas i przeciwnicy.
3. Walka, zwykły loot, boss chest i trwałe claimy.
4. Interakcje, crafting, questy i reconnect.

### Faza B — walka i progresja docelowa

1. Kolory zagrożenia bez poziomu w HUD.
2. Pressure combo dla pomarańczowych i czerwonych celów.
3. Defense 1–300 i zabezpieczenie przed treningiem na trivialnych źródłach.
4. Osiem slotów umiejętności oraz małe drzewka z punktem co poziom.
5. Migracja do pełnych slotów wyposażenia.

### Faza C — pierwsza pełna kraina

1. Verdant Forest z jedną wioską.
2. Regionalny rozdział zadań, dziki obóz i miniboss.
3. Jeden pełny proceduralny dungeon.
4. Waystone, kara śmierci i finał prowadzący do sąsiedniej krainy.
5. Minimap 3D, mapa `M`, muzyka i przejście atmosfery.

### Faza D — trzy biomy

1. Gloamwood.
2. Ashen Caldera z lawą i obrażeniami na sekundę.
3. Biomowe zasoby, patrole, bossowie i moduły dungeonów.
4. Duży region z dwiema odległymi wioskami.

### Faza E — rozszerzanie zawartości

- kolejne klasy i rasy pojedynczo;
- łódź, lotnia i rozwinięte wspinanie;
- gemy i sockety;
- biomy 4–10, a następnie 11–20;
- drugi trinket tylko po potwierdzeniu czytelności buildu;
- dłuższe łańcuchy regionów i rzadkie warianty dungeonów.

## Definition of Done dla pełnej pierwszej krainy

Pierwsza kraina jest gotowa dopiero wtedy, gdy drużyna od jednego do ośmiu graczy może przez 30–45 minut:

1. wejść do Verdant Forest bez przycięcia streamingu;
2. znaleźć wioskę, aktywować waystone i przyjąć regionalny quest;
3. zebrać zasoby oraz zwiększyć co najmniej jedną profesję i jedną biegłość;
4. postawić obóz i przespać część nocy;
5. rozpoznać przyjazny lub wrogi patrol;
6. pokonać obozowisko albo minibossa;
7. ukończyć dungeon i odebrać osobisty loot z bossa;
8. umrzeć i poprawnie odrodzić się bez utraty poziomu;
9. dostać prowadzenie do następnej krainy;
10. zachować stan po zapisie, rozłączeniu i ponownym dołączeniu;
11. utrzymać co najmniej 30 FPS klienta na Intel UHD 620 oraz przejść osobny stress test hosta przy 2, 4 i 8 graczach.
