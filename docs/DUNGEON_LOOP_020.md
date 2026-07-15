# Zapomniany Gaj 0.20 — pierwszy dungeon i boss

## Cel wycinka

Wersja 0.20 dodaje pierwszą zamkniętą pętlę dungeonu: odkrycie miejsca, wejście na arenę, czytelną dwufazową walkę, jednorazową nagrodę i trwały zapis zwycięstwa. Wycinek ma potwierdzić architekturę przyszłych dungeonów bez przekraczania budżetu Intel UHD 620.

## Przepływ gracza

1. Gracz dociera do wejścia Zapomnianego Gaju.
2. `DiscoveryArea` zapisuje odkrycie `zapomniany_gaj`.
3. Dopiero pierwsze wejście budzi dokładnie jednego Pradawnego Strażnika.
4. Pierwszy telegraph pokazuje HUD z nazwą, fazą i zdrowiem bossa.
5. Gracz unika okręgu Runicznego uderzenia; w fazie drugiej także pasa Promienia strażnika.
6. Zwycięstwo atomowo przyznaje `rdzen_straznika`, 360 XP i 40 złota.
7. Save v5 zapamiętuje zwycięstwo. Ponowne wejście lub F9 nie odradza bossa i nie powiela nagrody.

## Budowa lokacji

`ZapomnianyGajBuilder` tworzy deterministyczny układ z seedu świata. Podejście prowadzi przez kamienny korytarz do otwartej areny 13×13, a drobny gruz i mech zmieniają się z seedem bez naruszania przejścia.

Budżet pustej lokacji:

- 17 węzłów całkowicie;
- 3 grupy `MultiMeshInstance3D`: posadzka, kamienie ruin i mech;
- 8 uproszczonych kształtów kolizji;
- publiczne markery wejścia i spawnu bossa;
- jedna strefa odkrycia.

Kolizje opisują podłogę i główne ściany, a nie każdy widoczny voxel. Dekoracyjny mech, gruz i filary nie powinny tworzyć osobnych colliderów.

Streamer otrzymuje ten sam region jako `decoration_exclusions` i `terrain_flatten_regions`. Dzięki temu drzewa, skały i inne dekoracje nie przecinają dungeonu, arena ma poziomą powierzchnię, a bazowy mesh i kolizja chunka pozostają aktywne.

## Leniwy spawn

Pradawny Strażnik nie istnieje przed odkryciem lokacji. `_spawn_dungeon_boss_if_needed()` tworzy instancję wyłącznie wtedy, gdy:

- dungeon istnieje;
- zapis nie oznacza bossa jako pokonanego;
- nie ma już aktywnej instancji.

To ogranicza koszt zwykłej eksploracji i zapobiega duplikatom po wielokrotnym wejściu. Po F9 `_reconcile_dungeon_from_state()` traktuje save jako źródło prawdy.

## Pradawny Strażnik

ID danych: `pradawny_straznik`.

Sylwetka bossa ma co najmniej 300 voxeli, ale jest złączona w pięć grup rysowania. Faza druga otrzymuje wyraźny sygnał wizualny bez kosztownego pełnoekranowego efektu.

Pozycja `BossSpawn` jest jednocześnie prawidłowym punktem leash. Strażnik wracający po utracie celu kieruje się do globalnej pozycji tego markera, a nie do lokalnego początku sceny.

Maszyna walki ma stany bezczynności, pościgu, przygotowania ataku, odzyskania kontroli, ogłuszenia i śmierci. Dwa główne ataki to:

- `runiczne_uderzenie` — okrąg zapowiadany w pozycji celu; obrażenia następują dopiero po czasie przygotowania;
- `promien_straznika` — kierunkowy pas o ograniczonej długości i szerokości, wprowadzany w fazie drugiej.

Pierwsza faza uczy unikania koła. Po progu 55% zdrowia druga faza przyspiesza bossa i naprzemiennie korzysta z obu telegraphów. Telegraph musi zniknąć przed przejściem do odzyskania kontroli.

## HUD bossa

HUD wiąże się z aktywnym bossem przez sygnały telegraphu, zdrowia, zmiany fazy i pokonania. Panel pozostaje ukryty przed walką, pokazuje się już przy pierwszym zapowiadanym ataku, aktualizuje podpis fazy i znika po zwycięstwie. Nie odpytuje bossa co klatkę.

## Save v5 i nagroda

Save v5 dodaje `world_state.defeated_bosses`. Migracja wcześniejszego zapisu tworzy pusty zbiór, zachowując seed, odkryte lokacje, klasę, questy, profesje i ekwipunek.

`complete_unique_encounter()` wykonuje jedną idempotentną transakcję:

- sprawdza, czy stabilne ID bossa nie zostało już ukończone;
- zapisuje flagę zwycięstwa;
- przyznaje 360 XP;
- dodaje 40 złota;
- dodaje jeden `rdzen_straznika`;
- emituje jedno zdarzenie i wykonuje autosave.

Drugie wywołanie dla `pradawny_straznik` nie zmienia żadnej wartości. Zapobiega to zarówno duplikacji, jak i częściowej utracie nagrody.

## Dane 0.20

Pakiet runtime zawiera:

- 5 ras;
- 7 klas;
- 52 zdolności;
- 13 przedmiotów;
- 3 stworzenia;
- 3 tabele łupu;
- 5 receptur.

Nowe rekordy łączą stworzenie `pradawny_straznik`, tabelę `ancient_guardian_loot` i materiał `rdzen_straznika` stabilnymi ID.

## Testy i budżet

Zaliczone są 23 zestawy headless i 3 zestawy wizualne. `dungeon_exclusion_test` przechodzi 5 kontroli dekoracji, zachowania terenu i spłaszczenia areny. Pozostałe testy obejmują builder, kontrakt bossa, obie fazy, telegraphy, HUD, lazy spawn, poprawny leash, unikalną transakcję, migrację save v5 i pełne odświeżenie żywego bossa po F9.

Na Intel UHD 620 w OpenGL Compatibility:

- scena bazowa: średnio/minimum 60 FPS, 440 węzłów, 360 klatek;
- aktywny boss: średnio/minimum 60 FPS, 441 węzłów, 360 klatek;
- soak: 440 węzłów wobec limitu 470.

Aplikacja desktopowa 0.20 przeszła pełną bramkę: HTTP 200, 128/128 kontroli na 24 zakładkach i 0 błędów strony, konsoli, żądań lub odpowiedzi HTTP. Raport: `C:\Users\Lenovo\Documents\Codex\2026-07-12\c\work\verification-2026-07-14T07-22-23-624Z\verification-report.json`.

## Dalsze rozszerzenia

Następne dungeony powinny ponownie używać kontraktu discovery → lazy spawn → sygnały HUD → unikalna transakcja. Powtarzalne nagrody, reset tygodniowy albo wariant trudności wymagają osobnego stanu i nie mogą usuwać flagi pierwszego zwycięstwa.
