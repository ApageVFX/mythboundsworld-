# Mythbounds 0.31 — Horizon Streaming

## Zakres świata

Domyślny świat jest szeroki na około 10 chunków. Chunk ma 16×16 metrów, a streamer utrzymuje romb o promieniu 5:

- 61 aktywnych chunków terenu;
- 80 metrów horyzontu od bieżącego chunka gracza w kierunkach głównych;
- 13 najbliższych chunków z pełnymi dekoracjami i zasobami;
- maksymalnie 4 nowe chunki budowane w jednej klatce;
- kolejność budowy od środka na zewnątrz.

To nie jest 10 chunków w każdą stronę. Taki kwadrat miałby 441 chunków i byłby zbyt kosztowny dla docelowego Intel UHD 620.

## Dwa poziomy streamingu

`view_radius_chunks=5` określa tani horyzont terenu. Każdy z tych chunków ma ciągły schodkowy mesh i kolizję. `detail_radius_chunks=2` określa strefę pełnych dekoracji MultiMesh oraz interaktywnych loose stone i fallen wood.

Gdy gracz przekracza granicę chunka, streamer:

1. usuwa teren poza promieniem 5;
2. przełącza detale istniejących chunków według promienia 2;
3. zleca brakujące chunki w kolejności od najbliższego;
4. utrzymuje dokładnie 61 chunków terenu i 13 chunków detalu po opróżnieniu kolejki.

## Mgła i kamera

Kamera zachowuje `far=90`. Horyzont terenu kończy się około 80 metrów od gracza, a lekka mgła dzienna o gęstości `0.012` łączy teren z proceduralnym niebem przed granicą renderowania. Noc ma gęstość `0.023`; Zapomniany Gaj dodaje własne lokalne zagęszczenie.

Godot Compatibility używa lekkiej mgły wykładniczej, a nie volumetric fog. Mgła jest subtelna również bliżej gracza, ale jej wizualny efekt narasta z odległością i jest najmocniejszy przy końcu streamowanego świata.

## Konfiguracja

Domyślne opcje w `game.gd`:

```gdscript
{
    "chunk_size": 16,
    "view_radius_chunks": 5,
    "detail_radius_chunks": 2,
    "decorations_per_chunk": 30,
    "build_budget": 4,
}
```

Nie zwiększaj `view_radius_chunks` powyżej 5 bez benchmarku na UHD 620. Najpierw należy dodać uproszczone kolizje dalekiego terenu albo generowanie w wątku roboczym.

## Testowanie

`world_horizon_test.gd` sprawdza 61 chunków terenu, 13 chunków detalu, 80 metrów horyzontu, granice rombu, 26 luźnych zasobów oraz stałe budżety po przesunięciu gracza o chunk. `benchmark_test.gd` i `soak_test.gd` pilnują minimum 30 FPS oraz limitu 1000 węzłów.
