# Sieć dróg, przełęcze, jaskinie i latarnie

## Założenie świata

Wyłącznie wioski są węzłami trwałej sieci dróg przechodzącej między krainami. Droga pomaga w orientacji i prowadzi do cywilizacji, ale nie jest gwarantowaną bezpieczną strefą. W górach może wejść do przełęczy albo jaskini, w lesie przeciąć teren patrolu, a nocą nadal może wystąpić zasadzka lub spotkanie wędrowne.

Kapliczki, studnie, ruiny, wejścia do dungeonów i pozostałe POI nie należą do grafu dróg. Powstają „na dziko” i mają nagradzać zejście ze szlaku. Jaskinia może być technicznym przejściem drogi przez masyw, ale samodzielna jaskinia lub dungeon pozostaje niezależnym celem eksploracji.

## Deterministyczny graf

- węzły głównego grafu: wyłącznie wioski;
- przełęcze oraz pary wejście–wyjście jaskini są segmentami krawędzi, nigdy osobnym celem sieci;
- obowiązkowe krawędzie łączą każdą zamieszkaną krainę z resztą świata;
- generator zaczyna od minimalnej spójnej sieci i może dodać nieliczne pętle/objazdy;
- każda krawędź ma stabilne `route_id`, seed, wersję generatora oraz listę segmentów;
- segmenty: `surface_trail`, `settlement_approach`, `mountain_pass`, `cave_passage`, później `bridge`;
- geometria jest deterministyczna na wszystkich klientach, natomiast odkrycie, zagrożenia i zniszczone elementy zapisuje host.

Droga nie może przecinać budynków, kapliczek, aren dungeonów, dzikich studni ani nieprzekraczalnych ścian. Przy dużej różnicy wysokości generator wybiera serpentynę, przełęcz lub parę wejście–wyjście jaskini zamiast pionowej rampy. Nie wolno odginać trasy tylko po to, aby ujawnić pobliski dungeon lub inne dzikie POI.

## Język wizualny

- szerokość głównego pasa: domyślnie 3–5 voxelowych pól;
- nawierzchnia różni się subtelnie od terenu: jest nieco jaśniejsza, mniej nasycona i bardziej ubita, ale nie wygląda jak asfalt;
- zewnętrzne krawędzie dostają nieregularne szare kostki kamienne, z przerwami przy skrzyżowaniach i wejściach;
- podejście do wioski jest szersze i czytelniejsze niż dziki szlak;
- jaskinia zachowuje tę samą linię prowadzącą poprzez kamienne obrzeża, ślady kół, grzyby/emisję albo latarnie;
- granica biomów zmienia wariant materiału, lecz zachowuje wspólny rytm drogi.

## Latarnie

Prosta latarnia jest wąskim voxelowym słupem z małym daszkiem i ciepłym punktem emisyjnym. Rozstaw jest deterministyczny:

- przy wiosce około 16–24 m;
- na zwykłej drodze około 28–44 m;
- w ciemnej jaskini około 14–24 m, z celowymi ciemnymi przerwami przy zagrożeniach;
- latarnia nie może blokować pasa ruchu ani pojawić się na obu krawędziach w tym samym miejscu.

Na Intel UHD 620 wszystkie latarnie używają taniego emissive voxela. Prawdziwe `OmniLight3D` bez cieni otrzymuje tylko kilka najbliższych latarni: cel 6, twardy limit 8 aktywnych świateł, zasięg około 7–9 m. Dalsze latarnie pozostają widocznym punktem emisyjnym bez dynamicznego światła. Światła mogą być wygaszane za dnia, ale model pozostaje widoczny.

## Zagrożenia i gameplay

- droga zmniejsza ryzyko zgubienia się, nie poziom przeciwników krainy;
- cave passage może zawierać zawalenie, gniazdo stworzeń, bandytów, minerały albo boczną komnatę;
- patrole i wędrowni NPC mogą wybierać drogę jako trasę, ale schodzą z niej podczas walki;
- latarnia może być punktem orientacyjnym, celem naprawy albo miejscem zasadzki;
- quest drogowy może wskazywać `route_id` i segment, ale questy kapliczek, studni oraz dungeonów nie powinny automatycznie ujawniać się przez graf drogi;
- w co-opie host rozstrzyga spotkania, zniszczenie/naprawę latarni i nagrody.

## Streaming i zapis

Chunk buduje wyłącznie przecinające go fragmenty dróg. Daleki horyzont pokazuje tani pas nawierzchni i emisyjne punkty, natomiast kamienne obrzeża, kolizje, propsy i dynamiczne światła istnieją tylko w promieniu detali. Save przechowuje różnice względem bazowego grafu, nie kopię całej drogi.

## Kolejność wdrożenia

1. graf dwóch testowych osad i stabilne `route_id`;
2. powierzchniowy szlak First Hearth → drugi testowy hub;
3. nawierzchnia i szare obrzeże zintegrowane z chunkami;
4. latarnie emisyjne oraz ograniczony pool świateł nocnych;
5. jedna przełęcz i jeden deterministyczny cave passage;
6. patrole/NPC używające grafu;
7. host-authoritative zagrożenia, zapis różnic i test co-op.

## Testy wymagane

- ten sam seed odtwarza identyczny graf, segmenty, kamienie i latarnie;
- wszystkie wioski należą do jednej spójnej sieci;
- droga nie przecina wykluczonych POI i nie ma stopnia wyższego niż ruch gracza;
- wejście jaskini ma odpowiadające wyjście i ciągłą linię prowadzącą;
- aktywnych `OmniLight3D` nigdy nie jest więcej niż 8;
- 10-chunkowy horyzont i nocna droga utrzymują co najmniej 30 FPS na Intel UHD 620;
- host i klient widzą tę samą geometrię, a tylko host tworzy zagrożenia i zapisuje ich wynik.
