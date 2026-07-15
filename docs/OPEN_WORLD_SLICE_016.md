# CubeForge 0.16 — Otwarty Szlak

Wersja 0.16 rozszerza pierwszą arenę do lekkiego, strumieniowanego obszaru i dodaje pierwszą pętlę z NPC. Nadal jest to prototyp produkcyjny zoptymalizowany pod Intel UHD 620, a nie pełny proceduralny kontynent.

## Co działa

- pięć aktywnych chunków 16×16 wokół gracza;
- deterministyczny seed `70421` i etapowa budowa maksymalnie dwóch chunków na klatkę;
- dekoracje pogrupowane w lokalne MultiMesh, aby chunki mogły być osobno ukrywane i zwalniane;
- Zwiadowczyni Mira — proceduralny Purrian z mapą, torbą i znacznikami zadania;
- trzy zadania wymagające przyjęcia i oddania: zabicie slime'ów, zebranie gałęzi i odkrycie sanktuarium;
- Kamienny Żuk z czytelnym ostrzeżeniem przed szarżą, rudą w łupie i własnym modelem voxelowym;
- proceduralne tekstury 8/16 px z filtrem nearest dla trawy, kamienia, drewna, tkaniny i rudy;
- zapis stanu łańcucha zadań i odkrytych lokacji;
- HUD z zadaniem, dialogiem, liczbą aktywnych chunków, seedem i liczbą dekoracji.

## Sterowanie nową zawartością

- podejdź do Miry przy obozie i naciśnij `E`, aby przyjąć albo oddać zadanie;
- łupy podnoszą się po wejściu w ich obszar;
- Stare Sanktuarium znajduje się na wschód od obozu;
- złoty pas na pancerzu Kamiennego Żuka sygnalizuje, że może upuścić rudę;
- żółty prostokąt na ziemi ostrzega przed szarżą.

## Budżet techniczny

- domyślnie 5 aktywnych chunków, maksymalnie 9 w bieżącym module;
- 30 dekoracji na chunk w scenie gry, limit modułu 48;
- do 5 grup MultiMesh na chunk;
- 2 chunki budowane na klatkę;
- test długiego działania: 289 węzłów, limit 450;
- benchmark Compatibility na Intel UHD 620: średnio 57,2 FPS, minimum 43 FPS, 360 klatek pomiaru;
- pełny test integracyjny obejmuje świat, NPC, trzy zadania, dwóch przeciwników, łup i zapis.

## Ograniczenia i następna warstwa

Teren jest na razie płaski i składa się z lekkich płyt chunków. Kolejne iteracje powinny dodać stopniowany heightmap z FastNoiseLite, zapis różnic świata, węzły profesji oraz punkty zainteresowania ładowane razem z chunkami. Zewnętrzny Voxel Tools pozostaje opcją do ponownej oceny dopiero wtedy, gdy potrzebne będą tunele lub pełna edycja terenu w czasie gry.

## Najważniejsze API

`CubeForgeChunkWorld.attach(parent, target, seed, options)` tworzy streamer. `get_stats()` zasila HUD, a `clear()` zwalnia całość.

`PurrianScoutQuestChain` przyjmuje zdarzenia `notify_enemy_defeated`, `notify_item_collected` i `notify_location_discovered`. Stan zapisuje się przez `export_state()` i `import_state()`.

`StoneBeetle` zachowuje wspólny sygnał `defeated(position, loot_table, xp_reward)`, więc korzysta z tego samego pipeline'u łupu co slime.
