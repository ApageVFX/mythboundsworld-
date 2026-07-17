# Game Design — Mythbounds

## Założenie

Mythbounds ma być lekkim action RPG 3D w otwartym, proceduralnie tworzonym świecie. Gracz przede wszystkim podróżuje, wspina się, odkrywa krainy, walczy, zbiera wyposażenie i rozwija równoległe biegłości. Tempo eksploracji i walki czerpie z Cube World Alpha, a statystyki, profesje i klasy z klasycznych MMORPG, lecz kod, dane, assety, nazwy i UI pozostają autorskie. CubeForge jest nazwą używanego toolkitu, a nie gry.

Kanoniczny, pełny kierunek produktu opisuje `MYTHBOUNDS_VISION.md`. Ten dokument pozostaje krótszym opisem systemów oraz historycznego MVP.

## Filary

### Eksploracja

- Świat składa się z biomów i chunków.
- Krótki spacer powinien regularnie prowadzić do punktu zainteresowania.
- Ukształtowanie terenu ma wspierać orientację: wzgórza, rzeki, ruiny, drzewa i charakterystyczne sylwetki.
- Gracz powinien widzieć cel bez bardzo dużego zasięgu renderowania.

### Aktywna walka

- Sterowanie w czasie rzeczywistym.
- Unik, pozycjonowanie, kierunek ataku i czytelne telegraphy.
- Mały zestaw umiejętności o wyraźnych rolach.
- Trafienia powinny mieć mocny, ale tani efekt: krótki flash, przesunięcie, liczba obrażeń i dźwięk.

### Tożsamość postaci

- Rasa daje wygląd i jedną pasywkę.
- Klasa daje zasób, pasywkę i podstawowy zestaw.
- Specjalizacja zmienia sposób grania.
- Sprzęt wzmacnia build, ale nie zastępuje decyzji gracza.

### Odkrywanie zawartości

- Przedmioty, receptury, potwory i biomy pojawiają się stopniowo.
- Rzadkie znaleziska mają być ekscytujące, ale nie niezbędne do funkcjonowania buildu.
- Proceduralność łączy przygotowane reguły, nie generuje przypadkowego chaosu.

## Podstawowa pętla

1. Wejdź do krainy i odczytaj jej teren, muzykę oraz poziom zagrożenia.
2. Odkryj wioskę, waystone, miejsce, zasób, patrol albo przeciwnika.
3. Podejmij decyzję: walka, podejście, obejście, zbieranie, obóz albo quest.
4. Zdobądź loot, XP, recepturę lub postęp profesji, broni i Defense.
5. Ulepsz sprzęt, zdolność albo talent.
6. Pokonaj regionalne zagrożenie i co najmniej jeden główny dungeon.
7. Otrzymaj kierunek do następnej krainy albo zostań, aby szukać opcjonalnych celów.
8. Wróć do osady lub obozu, jeśli potrzebujesz craftingu i przygotowania.

Pojedynczy cykl powinien trwać 5–15 minut. Dłuższa sesja składa się z kilku cykli.

## Kamera i sterowanie

Docelowo kamera TPP:

- ruch WASD względem kamery;
- obrót myszą;
- podstawowy atak pod LPM;
- umiejętność dodatkowa pod PPM;
- do 8 przypisywalnych aktywnych zdolności; podstawowy atak pozostaje pod LPM;
- sprint pod `Shift`, skok pod `Space`, unik/fikołek pod `MMB` i wspinanie pod `Ctrl`;
- automatyczne wejście na pojedynczy voxel bez konieczności skakania;
- interakcja pod E;
- opcjonalny lock-on tylko dla bliskich starć.

Pierwszy prototyp może używać kapsuły i prostych brył zamiast gotowego modelu.

## Walka

### Statystyki bazowe

- `health` — punkty życia;
- `damage` — bazowa moc;
- `armor` — redukcja fizyczna;
- `speed` — prędkość ruchu;
- `stamina` — wspólna nazwa puli zasobu w obliczeniach;
- `crit_chance` — szansa krytyczna;
- `loot_luck` — modyfikator łupu.

Klasy wyświetlają zasób jako Mana, Spirit, Rage, Focus albo Rhythm. Runtime rozdziela fizyczną staminę sprintu, uniku i wspinania od zasobu klasy. W docelowej pętli LMB generuje zasób dopiero po zatwierdzonym trafieniu, RMB zużywa 25–100, a cztery przypisane zdolności konkurują o tę samą pulę. Szczegóły: `CLASS_COMBAT_DESIGN.md`.

### Zasady MVP

- Hitboxy prostsze niż dokładny voxel mesh.
- Obrażenia liczone na serwerze dopiero w przyszłym multiplayerze; teraz lokalnie.
- Pancerz nie powinien całkowicie zerować obrażeń.
- Umiejętności mają cooldown i koszt.
- Krytyk na początku mnoży obrażenia przez jedną wspólną wartość.
- Efekty statusowe dopiero po stabilizacji podstaw.

### Formuła startowa

Propozycja do testów, nie ostateczny balans:

```text
raw_damage = ability_power + attacker.damage
mitigation = armor / (armor + 100)
final_damage = max(1, raw_damage × (1 - mitigation))
critical_damage = final_damage × 1.5
```

Wszystkie stałe powinny później trafić do konfiguracji.

### Tempo walki startera

Kontrakt regresyjny 0.23 dla podstawowych ataków obu klas:

- Leśny Slime — 3–4,5 sekundy;
- Kamienny Żuk — 6–10 sekund;
- Pradawny Strażnik poziomu 5 — 40–60 sekund;
- różnica Warriora i Shamana na bossie — maksymalnie 30%.

To okna bez zdolności i ruchu. Pełny balans nadal ocenia przeżywalność, leczenie, kontrolę, dystans i koszt zasobu, a nie wyłącznie identyczny DPS.

Poziom przeciwnika pozostaje wewnętrzną daną balansu i jest ograniczony zakresem stworzenia oraz regionu. Normalny HUD nie pokazuje liczby poziomu: gracz widzi szary, zielony, żółty, pomarańczowy albo czerwony kolor zagrożenia, a rozpoznani przyjaźni NPC są niebiescy. Słaby slime nie rośnie w nieskończoność wraz z postacią.

Pomarańczowe i czerwone cele mogą redukować początkowe obrażenia. Poprawne trafienia budują `pressure_combo`, które stopniowo przełamuje tę karę. Combo nie omija faz niewrażliwości ani immunitetu mechanicznego. Pełny kontrakt znajduje się w `MYTHBOUNDS_VISION.md`.

## Świat i biomy

### Chunk

Punkt startowy: 16×16×16 voxeli lub logicznych komórek. Rendering nie musi zachowywać każdego voxela jako osobnego noda. Docelowo chunk powinien mieć jeden lub kilka zoptymalizowanych meshów.

### Streaming

- Aktywne chunki wokół gracza.
- Pierścień dalszych chunków może mieć uproszczoną zawartość.
- Generowanie etapami, bez długiej blokady klatki.
- Chunks opuszczające zasięg są zwalniane po zapisaniu różnic.

### Seed

Ten sam seed i wersja generatora muszą tworzyć ten sam bazowy świat. Zmiany gracza są zapisywane osobno.

### Pierwszy prototypowy biom

Purriańska Łąka:

- łagodne pagórki;
- trawa i pojedyncze skupiska drzew;
- slime’y;
- gałęzie i proste materiały;
- mała ruina albo obóz;
- niski poziom zagrożenia;
- czytelny punkt orientacyjny.

Pierwszy docelowy zestaw produkcyjny obejmuje `Verdant Forest`, `Gloamwood` i `Ashen Caldera`. Każda kraina zmienia muzykę, skybox, mgłę, populację, zasoby oraz styl dungeonu. Standardowy region ma jedną wioskę; tylko duży region może mieć dwie, jeśli generator zachowa minimalny dystans.

## Punkty zainteresowania

MVP:

- mała ruina;
- obóz;
- jaskinia;
- grupa przeciwników;
- skrzynia;
- NPC questowy.

Nie każdy chunk powinien mieć punkt. Gęstość ma zachować przestrzeń do podróży.

## Wioski, obozy i spotkania 0.25+

First Hearth realizuje pierwszy fragment pętli wyprawy: data-driven rasową wioskę Purrian, czterech usługodawców i trwałe POI w chunku `(-3, 2)`. Trainer zmienia specjalizację w obrębie bieżącej klasy, Recipe Merchant uczy trwałej receptury, General Merchant sprzedaje zapasy, a Blacksmith prowadzi do fizycznego kowadła. Pełny reset talentów i wioski mieszane pozostają późniejszym rozwinięciem.

Podróż zasila obóz: luźne kamienie występują przy górach, odsłonięciach i skrajach lasów, a drewno przy drzewach oraz martwych pniach. Campfire wspiera terenowy crafting, sleeping bag zapewnia podstawowy odpoczynek, a droższy tent zmniejsza ryzyko przerwania.

Sen nie przeskakuje natychmiast do świtu. Przyspiesza noc `5×` i okresowo wykonuje kontrolę zagrożenia właściwą dla biomu. Sen mogą przerwać zwierzęta albo trzyosobowi wrodzy zwiadowcy. Patrol używa klas, wyposażenia, kosztów, cooldownów i abilities Mythbounds przez wspólny kontroler AI; nie otrzymuje wyjątków niedostępnych dla reguł walki gracza.

Pierwsza usługowa wioska jest gotowa i utrzymuje 60/60 FPS przy 501 węzłach oraz czterech mieszkańcach. Następnie powstają campfire, sleeping bag i jedno spotkanie biomu. Łańcuchy zadań oraz kolejne dungeony są rozszerzeniem dopiero po udowodnieniu pełnej pętli. Kontrakt 0.25 opisuje `FIRST_HEARTH_025.md`, a dalszy kierunek `VILLAGES_CAMPING_AND_ENCOUNTERS.md`.

Wyprawę uzupełniają losowe studnie i naturalne źródła wody oraz tierowane rośliny dostępne tylko w odpowiednich krainach, biomach i na wymaganym poziomie profesji. Zagrożenie świata rośnie pierścieniami od miejsca startu: odległość wybiera bazowy zakres krainy, a poziom gracza daje wyłącznie ograniczoną korektę we wspólnym clampie stworzenia i regionu.

Wyłącznie wioski są połączone deterministyczną siecią dróg między krainami. Kapliczki, studnie, ruiny, dungeony i pozostałe POI pozostają dzikimi odkryciami poza grafem. Nawierzchnia ma subtelnie inny, ubity wariant materiału oraz nieregularne szare kostki obrzeża. Co kilkadziesiąt metrów stoi prosta voxelowa latarnia z ciepłą emisją; tylko najbliższe latarnie używają ograniczonego poolu prawdziwych świateł nocnych. Droga może przechodzić przez niebezpieczną przełęcz lub jaskinię i ułatwia orientację, ale nie wyłącza spotkań ani regionalnego poziomu zagrożenia. Pełny kontrakt znajduje się w `WORLD_ROADS_AND_LANTERNS.md`.

Gameplay i jego UI są docelowo angielskie. Lekkie menu z zakładkami wyposażenia, talentów i profesji — także First Aid — może czerpać z czytelności voxel-RPG, ale używa autorskiego layoutu, typografii, ikon i palety Mythbounds. Polskie narzędzia CubeForge pozostają dopuszczalne.

## Loot

- Zwykłe materiały są częste.
- Broń i pancerz pojawiają się rzadziej.
- Loot table używa wag i zakresów ilości.
- Przedmioty mogą nadawać traity lub umiejętności.
- Rzadkość nie może być jedynym kryterium jakości; build i synergie są ważniejsze.

## Crafting

Crafting ma uzupełniać eksplorację:

- campfire — jedzenie i podstawowe zużywalne;
- workbench — narzędzia i proste bronie;
- forge — metalowy sprzęt;
- alchemy — mikstury i reagenty.

Pierwszy pionowy wycinek potrzebuje jednej receptury i jednej stacji.

## Questy

Pierwsze typy:

- collect;
- kill;
- explore;
- talk;
- craft.

Quest nie powinien być jedynym powodem eksploracji. Ma wskazywać system lub obszar, a nie prowadzić gracza za rękę przez całą grę.

## Interfejs

MVP HUD:

- zdrowie;
- zasób klasy;
- docelowo 8 przypisywalnych slotów aktywnych zdolności;
- prosty cel/interakcja;
- pasek XP po zdobyciu XP;
- mały komunikat o loocie.

Menu:

- pełny ekran wyposażenia: docelowo 11 slotów noszonych oraz `weapon` i `off_hand`, zgodna lista posiadanych przedmiotów, porównanie, zakładanie/zdejmowanie i podgląd 3D;
- postać i statystyki;
- małe drzewko specjalizacji;
- mapa później;
- ustawienia grafiki i sterowania.

W prototypie 0.22 `I` otwiera modal zatrzymujący świat, `Tab` porusza fokus, `Esc` zamyka ekran, Enter aktywuje kontrolkę i może założyć wybrany przedmiot, a Delete/Backspace zdejmuje zawartość slotu. Porównanie ma rozdzielać bezpośrednie bonusy przedmiotu od aktywnych statystyk runtime. Podgląd 3D służy decyzji wizualnej i nie uruchamia gameplayu postaci.

Pierwsza rozszerzona pula wyposażenia ma trzy źródła: nagrody Miry, odnawialny crafting na poziomie 1 oraz rzadki łup 7% z Kamiennego Żuka. Dzięki temu ekran nie jest tylko techniczną listą, lecz wspiera eksplorację, questy i profesje.

## Zakres MVP

- 1 rasa w runtime, choć dane obejmują 5;
- 1 wariant modelu lub placeholder;
- 1 klasa: Warrior;
- 1 specjalizacja możliwa do zasymulowania;
- 1 biom;
- 1 przeciwnik;
- 2 przedmioty;
- 1 receptura;
- 1 quest;
- poziomy 1–3;
- zapis lokalny.

## Poza pierwszą pełną krainą

- nieskończona liczba biomów;
- pełne miasta;
- zaawansowana fabuła;
- proceduralne dialogi AI w runtime;
- destrukcja całego terenu;
- pojazdy i latanie;
- pełny endgame.
