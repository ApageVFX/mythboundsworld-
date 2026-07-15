# CubeForge 0.15 — ukończony pionowy wycinek

## Cel

Wersja 0.15 zamyka pierwszy kompletny przepływ gry: wejście do biomu, sterowanie Purrianinem, walka zdolnościami klasowymi, pokonanie trzech przeciwników, ukończenie zadania, odebranie nagrody i zapis postępu.

## Postać

`PurrianAvatarBuilder` tworzy lekki model z brył voxelowych. Obsługuje dwa typy sylwetki, 20 twarzy, 20 fryzur, pięć palet i trzy przełączalne elementy wyposażenia. Twarz korzysta z płaskich oznaczeń, a ogon z siedmiu segmentów.

Struktura runtime:

```text
PurrianAvatar
├─ Body
├─ Face
├─ Hair
└─ Equipment
   ├─ Chest
   ├─ Sword
   └─ Shield
```

Gracz ma proceduralne stany wizualne: idle, walk, attack, hurt, death, battle cry oraz obrót podczas ataku obszarowego. Opublikowany kompletny model z Asset Studio nadal może automatycznie zastąpić model runtime.

## Warrior — Mistrz Ostrza

- `1` — Potężne cięcie: stożek przed postacią, wysokie obrażenia i krótki stun;
- `2` — Taniec ostrzy: atak 360°, którego koszt, cooldown, moc i zasięg zmienia specjalizacja;
- `3` — Okrzyk bojowy: przez 6 sekund zwiększa wszystkie obrażenia o 30%;
- LPM pozostaje szybkim atakiem podstawowym i korzysta z aktywnego Okrzyku bojowego.

Kontroler zdolności jest osobnym węzłem i zwraca wynik działania zamiast samodzielnie modyfikować stan gracza. Pozwala to później podmienić klasę bez przepisywania kontrolera ruchu.

## Biom i przeciwnik

`PurrianMeadowBuilder` generuje deterministyczną Purriańską Łąkę. Trawa, kwiaty, kamienie, pnie i korony drzew korzystają z `MultiMesh`, aby ograniczyć liczbę węzłów i draw calli.

`ForestSlimeVisual` ma ponad 100 voxeli, płaską przyjazną twarz i maksymalnie sześć grup renderowania. Zachowanie obejmuje pogoń, atak, otrzymywanie obrażeń, stun, śmierć, loot i respawn.

## Pierwsze zadanie

`pierwsze_kroki_slime` wymaga pokonania trzech Leśnych Slime’ów. Nagroda to 90 XP, 25 złota i jedna mikstura leczenia. Stan zadania jest zapisywany, a nagrody nie można odebrać ponownie.

## HUD i zapis

HUD pokazuje zdrowie, staminę, XP, poziom, biegłość miecza, trzy zdolności z cooldownami, specjalizację, cel zadania, plecak i FPS. Zapis zawiera pozycję, poziom, XP, złoto, ekwipunek, biegłości, specjalizację i stan questów.

## Budżet wydajności

Benchmark na Intel UHD Graphics 620 w rendererze Compatibility:

- 360 klatek pomiarowych po rozgrzaniu;
- średnio 60 FPS;
- minimum 60 FPS;
- 168 węzłów sceny;
- próg zaliczenia: 30 FPS i maksymalnie 450 węzłów.

## Testy

- `purrian_avatar_test.gd` — 27 kontroli;
- `warrior_abilities_test.gd` — 25 kontroli;
- `biome_quest_test.gd` — 17 kontroli;
- `smoke_test.gd` — pełna integracja gry;
- `soak_test.gd` — stabilność sceny;
- `benchmark_test.gd` — realny pomiar okienkowy na GPU laptopa.
