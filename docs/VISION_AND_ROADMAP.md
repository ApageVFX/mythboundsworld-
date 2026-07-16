# Wizja Mythbounds — duch Cube World alpha, głębia WoW

Dokument nadrzędny dla kierunku gry od 0.37. Spisany na podstawie decyzji
właściciela projektu (2026-07-15). W konflikcie z innymi dokumentami wygrywa
ten plik oraz `DECISIONS.md`.

## Rdzeń doświadczenia

Gracz przede wszystkim **podróżuje i eksploruje**. Świat składa się z
proceduralnie generowanych **krain**. Kraina ma własny łańcuch questów,
1–2 wioski, dungeon (czasem dwa), mini-bossa lub wolno chodzącego bossa
i dzikie obozowiska. Ukończenie zwieńczenia krainy (boss/dungeon) prowadzi
questem do następnej krainy. Walka jest zwinna i lekka jak w Cube World
**alpha** (nie w wydaniu 2019 — bez regionalnego kasowania postępu!).
Świat ma być żywy i kolorowy.

## Filary (niezmienne)

1. Postęp gracza jest trwały i globalny — nigdy nie resetuje się per kraina.
2. Feel walki > liczby. Zwinnie, czytelnie, bez wpatrywania się w statystyki.
3. Świat bez kopania i ścinania drzew (wyjątek w przyszłości: ładunki
   wybuchowe przy jaskiniach).
4. Wszystko data-driven i testowalne, jak dotychczas.

## Mapa wizji na systemy

### Już istnieje (fundament)
- profesje 1–100 z odblokowywaniem receptur i kupowaniem przepisów (0.17/0.24/0.25);
- biegłość broni rosnąca od użycia (0.23) — wzorzec dla kolejnych skilli;
- statystyki w stylu WoW: Stamina/Agility/Intellect/Versatility itd.;
- obozowisko, śpiwór/namiot, przyspieszony czas snu (0.26);
- zbieranie roślin/minerałów per region + wymagane pojemniki (0.33);
- wioska data-driven z usługodawcami (0.25) — wzorzec do proceduralnego rozmieszczania;
- dziennik questów wielorozdziałowy (0.35);
- dungeon proceduralny z bossem i jednorazową nagrodą (0.20);
- patrole taktyczne 3-osobowe (0.34) — dziś tylko wrogie;
- pierścienie zagrożenia regionów (0.33) — gotowy silnik pod KOLORY trudności;
- generator przedmiotów z afiksami; skok/sprint/unik/coyote time (0.30);
- co-op alpha host+gość (0.36).

### Do zbudowania (nowe)
- system combo: przy zbyt silnym wrogu trafienia nabijają punkty combo,
  combo odblokowuje i zwiększa zadawane obrażenia; im wyższe combo, tym
  szybciej wygasa, ale zawsze na tyle wolno, by dało się je utrzymać;
- kolory trudności zamiast widocznych leveli: szary (zwierzątka/trash),
  zielony, żółty, pomarańczowy, czerwony; niebieski = NPC. Wewnętrznie
  poziomy zostają (silnik 0.23/0.33), UI pokazuje wyłącznie kolor;
- skill Defense levelowany przez otrzymywanie obrażeń (wzorzec biegłości broni);
- pas umiejętności: 7–8 slotów, gracz sam przypisuje skille;
- punkty co poziom wydawane w drzewkach: klasowe, rasowe i uniwersalne
  (wspinaczka, pływanie, łódka, lotnia, skradanie, sprint);
- wspinaczka na drzewa i skały, pływanie; później łódka i lotnia;
- kraina jako jednostka generacji: granice, rozmiar, 1 wioska (2 przy dużej,
  z minimalnym dystansem między wioskami), dungeony per biom, quest przejścia;
- wolno chodzący boss w wycinku terenu krainy (szczyt, dolina) + boss dungeonu;
- dzikie obozowiska POI z questami;
- patrole przyjazne lub wrogie: przyjazne dają quest albo dołączają jako
  towarzysze do końca krainy; gracz decyduje, czy podejść, czy atakować
  z dystansu; NPC klasowi castują czary;
- dungeony-budynki: wysoki kryty budynek z zejściem do podziemi jako
  archetyp bazowy; archetypy biomowe (np. piramida z labiryntem tuneli
  na pustyni); co biom inny generator wnętrza;
- śmierć: odrodzenie w najbliższej stacyjce (wioska/odkryta kapliczka),
  utrata części złota i XP, nigdy poniżej progu obecnego poziomu;
- sloty docelowe: helm, peleryna/szal (back), wisiorek, chest, pasek,
  spodnie, rękawiczki, buty, 2 pierścienie, 1 trinket + broń/off-hand
  (migracja z obecnych 10 slotów w save);
- loot w co-op: zwykłe moby FFA (kto pierwszy), boss dropi skrzynkę
  otwieraną po kolei z personal lootem;
- w dalszej przyszłości: gemy wkładane w przedmioty.

## Biomy

Docelowo 10–20 biomów; na start gry **3**:

1. **Zwykły Las** — baza (obecna Purriańska Łąka jako punkt wyjścia);
2. **Mroczny Las** — gęstszy, ciemniejsza paleta i atmosfera;
3. **Kraina Lawy** — rzeki lawy do przeskoczenia lub przepłynięcia,
   lawa zadaje obrażenia na sekundę.

Każdy biom ma: własne stwory (dobór per biom), własną muzykę
(przejście z crossfade), **duży napis z nazwą biomu** przy wejściu
oraz własny skybox/mgłę. Baza techniczna już istnieje:
`MythboundsAtmosphere` potrafi blendować profile (robi to dziś dla
dungeonu) — rozszerzamy o profil per biom. Minerały/skały także
dostosowane do biomu (silnik regionalnych zasobów 0.33).

## HUD

- **Minimapa 3D z ukształtowaniem terenu** w rogu, w duchu Cube World;
- pełna mapa świata pod `M`;
- czytelne zdrowie, zasób klasy (mana/spirit/stamina) i **punkty combo**
  na dole ekranu.

Układ i czytelność inspirowane Cube World alpha, ale grafiki i kod
własne — zasada projektu "nie kopiujemy cudzych assetów" pozostaje.

## Proponowana kolejność wycinków

- **0.37 Combo & Kolory** — system combo points, skalowanie obrażeń,
  kolorowe oznaczenia trudności zamiast leveli, skill Defense, pasek
  combo w HUD. Zmienia feel walki najniższym kosztem; wszystko na
  istniejącym silniku skalowania.
- **0.38 Ruch II** — wspinaczka (drzewa/skały), pływanie, skradanie jako
  umiejętności uniwersalne; pływanie jest warunkiem rzek lawy w 0.40.
- **0.39 Pas i Drzewka** — pas 7–8 slotów z przypisywaniem, punkty co
  poziom, drzewka klasa/rasa/uniwersalne (istniejące małe drzewka jako baza).
- **0.40 Kraina i Biomy I** — generator krain: granice, wioski z zasadą
  dystansu, quest łańcuch krainy, mini-boss wędrujący, przejście do
  następnej krainy; 3 startowe biomy (Zwykły Las, Mroczny Las, Kraina
  Lawy) ze stworami, muzyką, napisem wejścia i skyboxem per biom.
- **0.41 HUD II** — minimapa 3D z terenem, mapa świata pod `M`,
  finalny układ dolnego paska (HP/zasób/combo).
- **0.42 Dungeony biomowe** — archetyp budynku z dachem + podziemia,
  archetyp piramidy z labiryntem na biomie pustynnym; 1–2 na krainę.
- **0.43 Spotkania** — patrole przyjazne/wrogie z decyzją gracza,
  towarzysze na czas krainy, dzikie obozowiska z questami.
- **0.44 Śmierć i stacyjki** — respawn, koszty, ekonomia strat.
- **0.45 Ekwipunek II** — nowe sloty (back/belt/trinket), migracja save,
  rozszerzony generator przedmiotów pod nowe sloty.
- **0.46 Loot co-op** — FFA + skrzynki personal loot.
- Później: lotnia i łódka, gemy, ładunki wybuchowe przy jaskiniach,
  kolejne biomy do puli 10–20.

Kolejność 0.37–0.39 jest celowo "feel-first": zanim urośnie świat, gra ma
się dobrze prowadzić. Właściciel może przestawić kolejność.

## Czego nadal nie robimy

- kopania w ziemi i ścinania drzew;
- nieskończonego świata (świat rośnie krainami, nie promieniem);
- pełnego autorytatywnego multiplayera (co-op rozwijany etapami);
- setek przedmiotów naraz — generator + ręczne perełki.
