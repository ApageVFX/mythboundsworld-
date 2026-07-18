# Mythbounds — kanoniczny projekt klas i walki

Status: zatwierdzony kierunek projektowy. Warrior/Weapon Master ma już kanoniczny runtime LMB–Rage–RMB i cztery aktywne sloty. Shaman nadal używa starszego kontrolera wymagającego migracji. Pozostałe zestawy są zatwierdzonym projektem danych i nie mogą być opisywane jako grywalne przed implementacją oraz testami.

## 1. Prosty kontrakt sterowania

Mythbounds używa jednej czytelnej pętli walki, wspólnej dla wszystkich klas:

1. `LMB` wykonuje podstawowy atak bronią.
2. Poprawne trafienie buduje zasób klasy. Pudło, obiekt świata i niewrażliwy cel nie dają zasobu.
3. `RMB` uruchamia mocny atak broni lub czar i zużywa 25–100 punktów zasobu zależnie od czasu ładowania.
4. Cztery przypisane zdolności konkurują o ten sam zasób. Gracz wybiera między mocnym RMB a umiejętnością.
5. Ultimate zwykle wymaga pełnego paska i nie powinien dodatkowo mieć bardzo długiego cooldownu.

Postać może znać 6 zdolności specjalizacji, ale na pasku umieszcza najwyżej 4. LMB i RMB są stałymi akcjami broni, a ruch pozostaje poza paskiem:

- `MMB` — unik / przewrót;
- `Ctrl` — wspinanie;
- `Shift` — sprint;
- `Space` — skok.

Fizyczna stamina ruchu jest oddzielona od zasobu klasy. Sprint, unik i wspinanie nigdy nie zużywają many, Spiritu, Rage ani Focus.

## 2. Kontrakt implementacyjny

Pierwsza implementacja każdej zdolności powinna składać się z istniejących, tanich elementów:

- pocisk liniowy lub samonaprowadzany;
- `Area3D` w kole, stożku albo linii;
- krótki dash;
- status: slow, root, stun, sleep, concealment, damage over time;
- obiekt czasowy z limitem instancji;
- prosty licznik ładunków lub znaczników.

Efekt ma być czytelny dzięki kolorowi, smudze, pierścieniowi, decalowi i krótkiej animacji sztywnych części. Nie budujemy symulacji płynów, prawdziwego zatrzymania czasu, fizycznych łańcuchów ani armii osobnych summonów. Host zatwierdza trafienie, koszt, ładunek i wynik statusu.

## 3. Roster podstawowy

| Rodzina klasy | Specjalizacja A | Specjalizacja B | Główna fantazja |
|---|---|---|---|
| Warrior | Weapon Master | Berserker | style broni, blok, agresja wręcz |
| Shaman | Spirit Shaman | Elementalist | duchy, totemy i żywioły |
| Priest | Priest of Light | Cult Priest | ratunek światłem kontra klątwy i void |
| Mage | Phase Mage | Wizard | przestrzeń i czas kontra różnorodna magia |
| Ninja | Shinobi | Samurai | skradanie kontra precyzja i parowanie |
| Wanderer | Hunter | Bard | polowanie dystansowe kontra ofensywne wsparcie |

To 6 klas i 12 specjalizacji. Necromancer oraz Druid pozostają rozszerzeniem po podstawowym rosterze.

# 4. Warrior

## Broń i zasób

- dwie bronie jednoręczne;
- broń jednoręczna i tarcza;
- broń dwuręczna;
- zasób: `Rage`, budowany trafieniami LMB i poprawnym blokiem.

`LMB — Weapon Combo` wykonuje serię zależną od broni. `RMB — Weapon Finisher` zużywa 25–100 Rage. Tarcza zmienia przytrzymanie RMB w blok, a puszczenie po poprawnym bloku uruchamia Shield Counter.

## Weapon Master

Pasywka `Adaptive Arsenal`: ten sam skill otrzymuje prosty wariant zależny od stylu broni. Tarcza zwiększa kontrolę, dwie bronie liczbę trafień, a broń dwuręczna zasięg i stagger.

1. `Charge` — krótki doskok w linii i jedno trafienie. Area3D na końcu ruchu.
2. `Whirlwind` — obrót i jeden obszar trafienia dookoła; dwie bronie dodają drugi słabszy impuls.
3. `Guard Break` — pionowy cios osłabiający pancerz; broń dwuręczna ma większy stożek.
4. `Weapon Guard` — krótka aktywna obrona. Tarcza daje blok, pozostałe style redukcję i odporność na stagger.
5. `Rallying Cry` — krótki buff obrażeń i stabilności dla siebie; talent rozszerza go na drużynę.
6. `Steel Tempest` — ultimate: trzy czytelne fale cięć wokół gracza, każda większa od poprzedniej.

## Berserker

Pasywka `Bloodfueled`: ataki niektórych zdolności kosztują zdrowie, lecz nie mogą zabić użytkownika. Bezpośrednie trafienia odzyskują około 1% maksymalnego HP z krótkim limitem częstotliwości.

1. `Savage Leap` — skok do wskazanego punktu i małe uderzenie obszarowe.
2. `Blood Spin` — szybki obrót; dodatkowe trafienie kosztuje niewielką część HP.
3. `Headlong Rush` — bieg w przód odporny na słaby stagger, zakończony uderzeniem.
4. `Blood Price` — następna zdolność zadaje więcej obrażeń kosztem zdrowia; nie może obniżyć HP poniżej 1.
5. `Frenzy` — krótki wzrost szybkości LMB, ale słabszy pancerz podczas działania.
6. `Rampage` — ultimate: przez kilka sekund Rage nie spada poniżej kosztu jednego finishera, a trafienia leczą pasywką częściej.

# 5. Shaman

## Broń, Spirit i totemy

- kostur;
- pazury, współdzielone z Shinobi;
- broń jednoręczna + totem;
- tarcza + totem jako wariant bardziej kontrolny;
- zasób: `Spirit`.

`LMB — Spirit Strike` jest pociskiem dla kostura/totemu albo serią pazurów. `RMB — Totemic Burst` uderza totemem lub wypuszcza falę ducha.

Totemy używają ładunków. Pierwsze odblokowanie daje 1 aktywny totem, rozwinięcie 2, a głęboki talent maksymalnie 3–4. Ten sam totem wymaga osobnego talentu. Każdy kolejny identyczny totem trwa krócej. Leczenie identycznych totemów nie stackuje się; tarcze mogą się sumować do limitu. Wszystkie instancje mają twardy budżet runtime.

## Spirit Shaman

Pasywka `Ancestral Current`: trafienie LMB skraca oczekiwanie na następny puls najstarszego totemu. Spirit Shaman pozostaje zdolny do samodzielnej ofensywy.

1. `Spirit Bolt` — prosty pocisk ducha, który generuje dodatkowy Spirit na trafieniu.
2. `Renewal Totem` — po 3 sekundach wykonuje duży pierwszy heal, potem słabsze pulsy. Duży puls może podnieść Downed.
3. `Ancestral Wave` — fala w stożku: rani wrogów i lekko leczy sojuszników.
4. `Wolf Claws` — czasowo wzmacnia pazury albo tworzy dwa krótkie cięcia ducha przy innej broni.
5. `Spirit Link` — łączy Shamana z jednym sojusznikiem; część leczenia przechodzi na drugi cel, bez dzielenia obrażeń.
6. `Ancestor Stampede` — ultimate: trzy widmowe fale biegną w linii, ranią wrogów i zostawiają krótką ścieżkę regeneracji.

Talent `Ancestral Recall` pozwala wskrzesić Dead po długiej, przerywalnej inkantacji. Bez talentu duże leczenie podnosi jedynie Downed.

## Elementalist

Pasywka `Elemental Residue`: ogień, woda, ziemia i błyskawica nakładają proste znaczniki reakcji. Mokry cel otrzymuje 1,25× obrażeń elektrycznych; ogień podpala; ziemia zwiększa stagger.

1. `Fire Totem` — okresowo strzela małym ognistym pociskiem w najbliższy cel.
2. `Chain Lightning` — pocisk przeskakuje między maksymalnie czterema celami.
3. `Tidal Wave` — szeroka fala w linii, nakłada Wet i odpycha lekkich przeciwników.
4. `Stone Spikes` — po krótkim telegraphie linia kolców zadaje damage i stagger.
5. `Storm Step` — krótki doskok zostawiający jedno elektryczne wyładowanie.
6. `Elemental Convergence` — ultimate: trzy kolejne impulsy ognia, wody i błyskawicy uruchamiają reakcje na obszarze.

# 6. Priest

## Broń i mana

- staff;
- wand + book;
- wand + orb;
- zasób: `Mana`.

`LMB — Sacred Bolt` strzela światłem lub voidem zależnie od specjalizacji. `RMB — Focused Prayer` jest ładowanym promieniem: światło rani wroga albo leczy sojusznika, void zadaje obrażenia.

## Priest of Light

Pasywka `Grace`: co trzecie poprawne LMB zmniejsza koszt następnego leczenia. Licznik nie rośnie na obiektach świata.

1. `Light Lance` — szybki, prosty promień światła z lekkim przebiciem.
2. `Greater Heal` — castowane, duże leczenie mogące podnieść Downed.
3. `Radiant Shield` — krótka tarcza jednego celu; nie stackuje się z samą sobą.
4. `Dawn Pulse` — fala wokół Priesta, która leczy drużynę i rani pobliskich wrogów.
5. `Beacon of Hope` — oznacza sojusznika; część leczenia innych celów trafia również do Beacon.
6. `Fountain of Dawn` — ultimate: przez 7 sekund magazynuje heale skierowane w fontannę. Na końcu leczy wszystkich w obszarze, a nadleczenie zamienia w powoli zanikającą tarczę.

Talent `Resurrection` pozwala wskrzesić Dead po długiej inkantacji. Bez niego Priest podnosi tylko Downed dużym leczeniem.

## Cult Priest

Pasywka `Whispering Growth`: śmierć przeklętego celu może stworzyć czasową mackę strzelającą do najbliższego wroga. Rozwój zwiększa czas i tempo macek, ale liczba renderowanych instancji ma limit; nadmiar wzmacnia istniejące macki.

1. `Void Bolt` — szybki pocisk budujący zasób i znacznik klątwy.
2. `Blood Curse` — obrażenia okresowe; część kosztu jest pobierana z HP, ale nie może zabić Priesta.
3. `Siphon Life` — krótki promień, który zadaje damage i leczy użytkownika.
4. `Grasping Tentacle` — pojedyncza macka zatrzymuje zwykły cel; boss otrzymuje slow.
5. `Blood Nova` — wybuch wokół przeklętego celu; koszt zdrowia rośnie z liczbą trafionych, ale ma limit.
6. `Abyssal Bloom` — ultimate: w obszarze pojawiają się lekkie, współdzielone wizualnie macki i kolejne impulsy void.

# 7. Mage

## Broń, mana i lewitacja

- staff;
- wand + orb;
- wand + book;
- zasób: `Mana`.

Staff jest wolniejszy i wzmacnia obszar, orb tempo i mobilność, a book kontrolę oraz cooldowny. `LMB — Arcane Bolt` buduje Mana. `RMB — Arcane Burst` ładuje większy pocisk.

Lewitacja jest wspólną zdolnością podróżną Maga i nie zajmuje klasowego paska. Działa wolno, zużywa fizyczną staminę lub oddzielny limit podróżny, ma ograniczoną wysokość i może zostać przerwana silnym trafieniem. Nie zastępuje Blinka ani szybowca.

## Phase Mage

Pasywka `Phase Momentum`: trafienie z innego kierunku niż poprzednie albo po Blinku wzmacnia następny znacznik Fractured.

1. `Spatial Fracture` — prosta linia na ziemi; po krótkim telegraphie zadaje damage i nakłada Fractured.
2. `Phase Lance` — szybki, przebijający pocisk; zużywa Fractured dla dodatkowego pęknięcia.
3. `Frost Nova` — jeden lodowy pierścień wokół Maga; slow, a bardzo bliskie cele otrzymują krótki root.
4. `Temporal Anchor` — zapisuje pozycję i bieżący limit HP/Mana; ponowne użycie wraca do miejsca bez wskrzeszania i bez przekroczenia zapisanego stanu.
5. `Blink` — krótki teleport w kierunku ruchu z testem wolnej przestrzeni.
6. `Rift Trail` — zdolność ma odnawiane ładunki. Mag ręcznie stawia szczeliny, a każda aktywna szczelina strzela małym pociskiem w kierunku kursora przy LMB lub czarze. Odblokowanie daje 1, rozwój 2, a talent maksymalnie 3–4 szczeliny.

## Wizard

Pasywka `Spellcraft`: użycie trzech różnych zdolności przygotowuje wzmocniony czar. Powtarzanie jednej zdolności nie rozwija licznika.

1. `Prismatic Volley` — wachlarz ognia, lodu i błyskawicy; każdy pocisk ma jeden prosty status.
2. `Frozen Time Chains` — pojedynczy cel otrzymuje 2 sekundy stun z lodowym efektem; boss 0,5 sekundy i późniejszy slow.
3. `Magic Missiles` — trzy lekkie pociski szukające jednego celu, bez fizycznej symulacji omijania przeszkód.
4. `Arcane Sweep` — szeroki stożek odpychający lekkich wrogów i czyszczący przestrzeń.
5. `Spellstep` — krótki ruch w bok; następny czar ma szybszą inkantację.
6. `Prismatic Storm` — ultimate: wybrany obszar otrzymuje kolejne impulsy ognia, lodu i błyskawicy z jednym wspólnym Area3D.

# 8. Ninja

## Broń i Focus

Shinobi używa dwóch sztyletów albo pazurów. Nie używa katany. Samurai używa jednej katany trzymanej oburącz i żadnego przedmiotu w drugiej ręce. Zasób klasy to `Focus`.

`LMB — Swift Combo` buduje Focus. `RMB — Focused Cut` jest mocnym atakiem zależnym od specjalizacji.

## Shinobi

Pasywka `Openings`: atak od tyłu albo krótko po Shadow Step/uniku daje dodatkowe combo i zwraca Focus.

1. `Shuriken` — pocisk z ładunkami, oznaczający cel dla następnego ataku melee.
2. `Shadow Step` — krótki dash przez oznaczony cel, kończący się za nim.
3. `Smoke Bomb` — obszar concealment, niższej celności i slow. Talent `Toxic Smoke` dodaje prosty damage over time.
4. `Backstab` — mocny atak; działa również od przodu, lecz premia pozycyjna jest mniejsza.
5. `Vanish` — czasowe ukrycie; atak i bezpośrednie obrażenia kończą efekt.
6. `Marked for Death` — cel zbiera maksymalnie pięć pieczęci; ponowne użycie wykonuje kończący dash i zużywa pieczęcie.

## Samurai

Pasywka `Composure`: po krótkiej przerwie w atakowaniu następne cięcie ma większy stagger. Perfect Parry natychmiast przygotowuje Composure.

1. `Iai Strike` — ładowane cięcie z krótkim doskokiem; idealne okno jest premią, nie wymogiem.
2. `Guard Stance` — blok z przodu zużywający Focus; aktywacja tuż przed trafieniem daje Perfect Parry.
3. `Countercut` — zawsze dostępne lekkie cięcie, darmowe i mocniejsze po Perfect Parry.
4. `Crescent Slash` — szeroki stożek; zewnętrzna krawędź ma większy stagger.
5. `Sky Splitter` — ładowane pionowe cięcie osłabiające pancerz.
6. `One Moment, One Cut` — ultimate: krótka pozycja celowania, liniowy dash i opóźniony wspólny efekt przecięcia.

# 9. Wanderer

## Hunter

Hunter używa łuku albo kuszy. Łuk jest szybszy i mobilniejszy, kusza wolniejsza, mocniej przebija pancerz i zachwiewa. Zwykła amunicja jest nieskończona. Stały pet nie należy do pierwszej implementacji.

`LMB — Ranged Shot` buduje Focus. `RMB — Power Shot` zużywa 25–100 Focus; łuk ładuje szybciej, kusza ma mocniejszy stagger.

Pasywka `Keen Pursuit`: trafienia oznaczonego celu generują dodatkowe combo, zwracają trochę Focus i spowalniają zanik combo.

1. `Marked Shot` — pocisk oznacza jeden cel i pokazuje go Hunterowi.
2. `Ricochet Shot` — odbija się do dwóch kolejnych, jeszcze nietrafionych celów.
3. `Snare Trap` — Area3D uruchamiane przez pierwszego wroga; root, potem slow. Talenty: Poison albo Burning.
4. `Evasive Shot` — odskok do tyłu i jeden strzał w kierunku kursora; nie zastępuje MMB dodge.
5. `Piercing Volley` — trzy pociski w wąskim wachlarzu; kusza przebija, łuk szybciej wystrzeliwuje serię.
6. `Rain of Arrows` — ultimate: jeden okrągły obszar wykonuje kilka fal damage; spadające strzały są głównie VFX.

## Bard

Bard używa jednej kategorii `Instrument`. Gitara, lutnia i ukulele początkowo różnią się modelem oraz dźwiękiem, nie statystykami. Jego Focus jest prezentowany jako `Rhythm`.

`LMB — Sound Note` buduje Rhythm. `RMB — Power Chord` tworzy coraz większą falę stożkową i zużywa 25–100 Rhythm.

Pasywka `Refrain`: gdy Bard zastępuje aktywną pieśń inną, poprzednia działa jeszcze 3 sekundy z około 35% siły. Jednocześnie istnieje jeden Refrain; identyczne pieśni kilku Bardów nie stackują się.

1. `Battle Anthem` — czasowa aura szybkości ataków/castów i lekkiego ruchu.
2. `Mending Melody` — mały pierwszy heal oraz słaba regeneracja; nie podnosi Downed.
3. `Lullaby` — obszarowy sleep przerywany obrażeniami; boss otrzymuje slow.
4. `Crescendo` — kilka coraz większych fal damage podczas wolnego ruchu Barda.
5. `Dissonant Note` — pojedynczy pocisk osłabiający damage celu i powodujący stagger.
6. `Grand Finale` — ultimate: jedna duża fala rani i zachwiewa wrogów, lekko leczy sojuszników oraz daje krótki bonus ruchu. Nie wskrzesza.

# 9b. Vulpin (rozszerzenie rosteru — decyzja D-054)

Ósma rodzina: lisi wędrowiec walczący wyłącznie z dystansu. Wdrożenie po
zamknięciu balansu Warrior/Shaman, ale projekt jest kanoniczny.

## Broń i Cunning

- łuk krótki albo miotane ostrza; później kusza jednoręczna;
- zasób: `Cunning` 0–100, budowany trafionym LMB z dystansu co najmniej
  6 m oraz udanym unikiem; poza walką szybko wygasa;
- `LMB — Quick Shot`: szybki strzał, buduje Cunning tylko z dystansu —
  strzał w zwarciu trafia, ale nie generuje zasobu (kara za tank-sniping);
- `RMB — Charged Shot`: ładowany strzał wydający 25–100 Cunning; pełne
  naładowanie przebija pierwszy cel i zwiększa zasięg;
- niższe HP i pancerz niż Warrior: szklane działko z narzędziami ucieczki.

## Trickster (kontrola, pułapki, wabiki)

Pasywka `Sly Momentum`: udany unik daje 2 s +15% prędkości ruchu, a
następny Quick Shot jest darmowy energetycznie.

1. `Fox Step` — dash 6 m zostawiający iluzoryczny „ślad"; wrogowie
   atakują ślad przez 1,5 s.
2. `Snare Wire` — rozpięta linka: pierwszy wróg zostaje spowolniony
   i przewrócony; czytelny telegraph nitki.
3. `Den Decoy` — wabik-lisek na 6 s przejmujący aggro w promieniu 10 m;
   fundament dla ultimate.
4. `Trick Shot` — rykoszet do dwóch dodatkowych celów, −30% obrażeń na
   każdy przeskok.
5. `Smoke Tail` — obłok 4 m: wrogowie gubią cel, sojusznicy w środku
   dostają premię uniku.
6. `Kitsune Gambit` — ultimate: natychmiastowa zamiana miejsc z aktywnym
   wabikiem i wybuch dezorientacji wokół punktu startowego.

## Longshot (daleki zasięg i egzekucja)

Pasywka `Deadeye`: cele w odległości co najmniej 14 m otrzymują +10%
obrażeń i +5% szansy krytycznej.

1. `Piercing Bolt` — przebijający strzał w linii przez wszystkie cele.
2. `Volley` — trzy strzały w wachlarzu; blisko siebie stojący wrogowie
   mogą zebrać dwa.
3. `Hunter's Mark` — znacznik 8 s: cel widoczny przez przeszkody
   i otrzymuje zwiększone obrażenia od Vulpina.
4. `Steady Aim` — krótkie kanałowanie: następny strzał to gwarantowany
   krytyk; przerwane obrażeniem.
5. `Fox Hole` — odskok w tył z natychmiastowym strzałem bez przerywania
   biegu zasobu.
6. `Skyfall Arrow` — ultimate: strzała orbitalna spadająca po 1,5 s na
   obszar z wyraźnym okręgiem telegraphu.

## Statystyki, TTK i AI

- Agility jest główną wagą ofensywną (jak Intellect u Maga), Spirit
  wtórnie zasila regenerację Cunning;
- kontrakt TTK identyczny z parą Warrior/Shaman (slime 3–4,5 s, Żuk
  6–10 s, Strażnik 40–60 s) mierzony z dystansu 10 m;
- NPC Vulpin używa istniejących ról Skirmisher/Artillery kontrolera
  taktycznego: utrzymuje 10–16 m i wykonuje Fox Step po zbliżeniu wroga;
- wygląd: lisie uszy i ogon jako `character_parts`, paleta rudo-kremowa;
  ogon unosi się wraz z poziomem Cunning — feedback zasobu bez UI.

## Kryteria wdrożenia Vulpina

Standardowe kryteria z sekcji 11 oraz dodatkowo: test utrzymania dystansu
przez AI, test kary zwarcia (LMB w zwarciu nie buduje Cunning), test
rykoszetu Trick Shot i deterministyczny test zamiany miejsc Kitsune Gambit.

## 10. Odblokowanie i małe drzewka

Postać zaczyna wyłącznie z LMB i RMB broni. Zdolności aktywne są odblokowywane punktami:

- tier 1 — zdolności 1–2;
- tier 2 — zdolności 3–4;
- tier 3 — zdolność 5;
- tier 4 — zdolność 6 / ultimate.

Każda zdolność ma najwyżej 2–3 znaczące rozwinięcia: dodatkowy ładunek, wariant statusu, większy obszar albo nową interakcję. Drzewko nie powinno być wypełnione węzłami `+1%`.

## 11. Kryteria wdrożenia jednej specjalizacji

Specjalizacja jest grywalna dopiero, gdy:

- LMB generuje zasób wyłącznie po zatwierdzonym trafieniu;
- RMB poprawnie skaluje koszt 25–100;
- wszystkie 6 zdolności przechodzi test kosztu, cooldownu, zasięgu i statusu;
- gracz może przypisać 4 zdolności bez utraty LMB/RMB;
- AI tej specjalizacji potrafi użyć uproszczonego loadoutu;
- host zatwierdza zasób, trafienia, statusy i summonowane obiekty;
- VFX pozostają czytelne przy 8 graczach i mieszczą się w budżecie Intel UHD 620;
- istnieje test solo, test co-op i test wydajnościowy.
