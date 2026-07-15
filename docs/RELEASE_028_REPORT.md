# Raport wydania 0.28 — Distant Horizons

## Wynik

Cały świat Mythbounds korzysta z proceduralnego skyboxa i lekkiej mgły dystansowej. Niebo reaguje na WorldClock, odległe chunki znikają łagodnie przy horyzoncie, a okolice Zapomnianego Gaju płynnie przechodzą w ciemniejszy profil.

## QA

| Bramka | Wynik |
|---|---:|
| Full | 53/53 |
| Visual | 9/9 |
| Benchmark/soak | 5/5 |
| All | 67/67 |
| Atmosphere | 10/10 |

## Intel UHD 620

| Scena | Średnie FPS | Minimum | Węzły |
|---|---:|---:|---:|
| Świat | 124,9 | 47 | 526 |
| Dungeon | 124,9 | 51 | 527 |
| Equipment Menu | 126,8 | 32 | 660 |
| First Hearth | 125,4 | 75 | 582 |
| Soak | zaliczony | — | 526 |

Wszystkie bramki zachowują duży zapas ponad wymagane 30 FPS. System nie dodaje węzłów do typowej sceny i nie używa mgły wolumetrycznej.

## Dzień

![Dzienny skybox i mgła dystansowa](screenshots/0.28/mythbounds_day_sky_fog.png)

## Noc

![Nocny skybox, mgła i oświetlenie obozu](screenshots/0.28/mythbounds_night_sky_fog.png)

## Implementacja

- `scripts/world/atmosphere_system.gd` — tworzenie Environment i profile czasu;
- `game.gd` — integracja WorldClock oraz płynny blend dungeonu;
- `player.gd` — dopasowany zasięg kamery;
- `tests/atmosphere_system_test.gd` — regresja skyboxa i mgły.
