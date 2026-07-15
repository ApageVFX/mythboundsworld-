# Mythbounds 0.30 — ruch postaci

## Sterowanie

| Akcja | Klawisz | Zachowanie |
|---|---|---|
| Ruch | WASD | Ruch względem kierunku kamery |
| Sprint | Shift | `×1,55` prędkości, koszt 14 staminy na sekundę |
| Skok | Space | Prędkość pionowa 5,4, bufor 0,14 s i coyote time 0,12 s |
| Unik | Ctrl | 0,28 s ruchu, 0,38 s niewrażliwości i fikołek modelu |

Postać automatycznie wchodzi na przeszkodę do wysokości 0,6 jednostki. Schodkowy teren ma stopień 0,5, dlatego pojedyncza kratka nie blokuje dalszej eksploracji. Wyższa ściana nadal wymaga skoku albo znalezienia innej drogi.

## Zasady staminy

Sprint kosztuje 14 staminy/s, a unik 25 punktów. Po zakończeniu sprintu stamina regeneruje się w tempie 20/s. Shaman nadal używa oddzielnego Spiritu do zaklęć — sprint i unik nie pobierają Spiritu.

## Test

`player_movement_test.gd` sprawdza mapowanie klawiszy, realne przyspieszenie sprintu, koszt staminy, skok i lądowanie, okno niewrażliwości, obrót fikołka oraz pokonanie stopnia 0,5.
