# Raport wydania CubeForge 0.18

Data: 2026-07-14

Wersja: 0.18.0

## Wynik

Wersja 0.18 zamyka pierwszą kompletną pętlę zbierania i craftingu w runtime Godota. Cztery stanowiska 3D udostępniają menu receptur dopasowane do stacji, profesji, poziomu i posiadanych składników. Gracz może ustawić liczbę przedmiotów, wykonać partię myszą lub klawiaturą, a następnie użyć wytworzonego leczenia albo wyposażyć broń.

Gotowe przepływy:

- gałęzie → drewniany miecz;
- materiał lniany → bandaż leczący 35 HP;
- zioła + fiolka → mikstura leczenia.

Szybkie użycie preferuje leczenie przed wyposażeniem. Stan zasobów v2 przechowuje timestamp i uwzględnia maksymalnie 30 dni czasu offline, bez naliczania postępu po cofnięciu zegara.

## Weryfikacja funkcjonalna

- 13 zestawów testów Godot — zaliczone;
- pełna weryfikacja centrum desktopowego — 128/128;
- deterministyczny teren i streaming — 33 307 kontroli;
- zasoby zbierackie — 51 kontroli;
- stanowiska, menu receptur i crafting — 49 kontroli;
- timestamp, migracja i respawn offline — 14 kontroli;
- soak — 369 węzłów utrzymanych przez 450 klatek przy limicie 450;
- panel craftingu 1080×620 px — mieści się w oknie 1280×720.

Sprawdzono filtrowanie receptur według stacji i profesji, wymagania poziomu oraz składników, ilość partii, transakcyjność ekwipunku, sterowanie myszą i klawiaturą, leczenie bandażem, kolejność szybkiego użycia, import starszego stanu, limit 30 dni oraz rollback zegara.

## Benchmark sprzętowy

Sprzęt docelowy:

- Intel Core i5-8365U;
- Intel UHD Graphics 620;
- renderer OpenGL Compatibility;
- 369 węzłów sceny;
- próbka 360 klatek.

Wynik:

- średnio 60,1 FPS;
- minimum 58,0 FPS;
- próg 30 FPS zachowany z dużym zapasem.

## Znane ograniczenia

- receptury i leczenie wymagają jeszcze krótkiego balansu ekonomii;
- stanowiska nie mają finalnych dźwięków ani pełnych animacji narzędzi;
- pierwszy wycinek nie obejmuje jeszcze rozbudowanego dungeonu ani drugiej grywalnej klasy;
- cofnięcie zegara jest bezpieczne, ale system celowo nie próbuje odgadywać prawdziwego czasu bez zewnętrznego serwera.

## Następny priorytet

Po krótkim balansie craftingu kolejny pionowy wycinek powinien dodać albo grywalnego Shamana, albo pierwszy dungeon z bossem. Oba kierunki są wartościowe, lecz powinny powstawać kolejno, aby zachować mały zakres iteracji i wiarygodny benchmark na Intel UHD 620.
