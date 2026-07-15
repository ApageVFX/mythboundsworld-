# Raport wydania CubeForge 0.20

Data: 2026-07-14  
Wersja: 0.20.0  
Nazwa wycinka: Zapomniany Gaj

## Wynik

Pierwsza pętla dungeonu jest ukończona i przeszła bramkę wydania. Zapomniany Gaj powstaje deterministycznie, nie obciąża sceny aktywnym bossem przed odkryciem, prowadzi do dwufazowej walki i zapisuje jednorazowe zwycięstwo bez duplikacji nagrody. Testy Godota, benchmarki i pełny przebieg aplikacji desktopowej są zielone.

## Zakres dostarczony

- proceduralny `zapomniany_gaj` w budżecie 17 węzłów;
- 3 grupy MultiMesh i 8 uproszczonych kształtów kolizji;
- wykluczenie dekoracji chunków oraz spłaszczenie terenu areny bez utraty mesha i kolizji;
- leniwy spawn dokładnie jednego `pradawny_straznik`;
- szczegółowy boss co najmniej 300 voxeli w 5 grupach rysowania;
- faza pierwsza z okręgiem Runicznego uderzenia;
- faza druga z aurą oraz pasem Promienia strażnika;
- HUD bossa pokazywany przy telegraphie, z nazwą, fazą i zdrowiem;
- save v5 z trwałym zbiorem pokonanych bossów;
- atomowa, idempotentna nagroda: `rdzen_straznika`, 360 XP i 40 złota;
- poprawny leash origin na markerze areny i pełne odświeżenie żywego bossa po F9;
- dane: 5 ras, 7 klas, 52 zdolności, 13 przedmiotów, 3 stworzenia, 3 tabele łupu i 5 receptur.

## Wyniki QA Godota

- 23 zestawy headless: zaliczone;
- 3 zestawy wizualne: zaliczone;
- `dungeon_exclusion_test`: 5/5 kontroli;
- soak: 440 węzłów, limit 470 — zaliczony;
- benchmark bazowy: średnio/minimum 60 FPS, 440 węzłów, 360 klatek;
- benchmark z aktywnym bossem: średnio/minimum 60 FPS, 441 węzłów, 360 klatek;
- środowisko: Intel UHD 620, OpenGL Compatibility.

Testy potwierdzają deterministyczny fingerprint lokacji, dokładnie trzy draw groups dungeonu, osiem kolizji, płaską arenę bez dekoracji, minimalną szczegółowość bossa, dwie fazy, oba typy telegraphów, HUD uruchamiany telegraphem, poprawny leash, pełne odświeżenie po F9, migrację save v5 i jednorazowość nagrody.

## Bramka desktopowa

**STATUS: ZALICZONA.**

- lokalny host: HTTP 200;
- kontrole: 128/128;
- zakładki: 24;
- błędy strony: 0;
- błędy konsoli: 0;
- nieudane żądania: 0;
- błędne odpowiedzi HTTP: 0.

Raport: `C:\Users\Lenovo\Documents\Codex\2026-07-12\c\work\verification-2026-07-14T07-22-23-624Z\verification-report.json`.

## Ocena wydajności

Aktywna walka z bossem zwiększa scenę z 440 do 441 węzłów, a pomiar utrzymuje średnio i minimum 60 FPS przez 360 klatek. Pusty dungeon pozostaje lekki dzięki MultiMeshom i zgrubnym colliderom, wykluczenie dekoracji zapobiega kolizjom z lokacją, a lazy spawn usuwa koszt bossa podczas normalnej eksploracji.

## Ryzyka pozostające

- balans czasu zabicia i obrażeń nie jest jeszcze docelowy dla obu klas;
- brak docelowych dźwięków dungeonu i bossa;
- brak reguły powtarzalnych nagród lub resetu spotkania;
- kolejny dungeon może wymagać uogólnienia wspólnych kontraktów, ale nie należy abstrahować przed drugim rzeczywistym przypadkiem.

## Następny priorytet

1. Zmierzyć czas zabicia Pradawnego Strażnika osobno dla Warriora i Shamana.
2. Skorygować obrażenia, Spirit, leczenie, telegraphy i nagrodę bez zwiększania budżetu sceny.
3. Dopiero potem zdecydować o drugim dungeonie albo powtarzalnym trybie pierwszego.
