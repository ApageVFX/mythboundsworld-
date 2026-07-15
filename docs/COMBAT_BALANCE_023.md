# Balans walki Mythbounds 0.23

## Cel

Wersja 0.23.0 tworzy pierwszy mierzalny kontrakt balansu Warriora i Shamana. Zakres obejmuje:

- data-driven skalowanie trzech istniejących przeciwników;
- ograniczenie skalowania autorskim zakresem poziomów;
- podstawowe okna czasu zabicia bez zdolności;
- realny bonus obrażeń za biegłość broni;
- klasowe ograniczenia broni i totemu;
- pierwszy przedmiot dla dotychczas pustego slotu `legs`.

To fundament regresyjny. Nie zastępuje późniejszego balansu pełnych rotacji, leczenia, kontroli, przeżywalności i ekonomii zasobów.

## Ograniczone skalowanie

Wspólną implementacją jest `MythboundsCombatBalance`. Dla rekordu stworzenia i poziomu gracza:

```text
enemy_level = clamp(player_level, level_min, level_max)
steps = enemy_level - level_min
health = base_health × (1 + health_growth)^steps
damage = base_damage × (1 + damage_growth)^steps
xp = round(base_xp × (1 + xp_growth)^steps)
```

Health i damage są stabilnie zaokrąglane do trzech miejsc. XP jest nieujemną liczbą całkowitą. Ujemny współczynnik z danych jest sanitizowany do zera.

| Stworzenie | Zakres | Bazowe health | Bazowe damage | Bazowe XP | Wzrost health/damage/XP |
|---|---:|---:|---:|---:|---:|
| Leśny Slime | 1–3 | 120 | 4 | 35 | 18% / 10% / 12% |
| Kamienny Żuk | 2–4 | 300 | 12 | 55 | 18% / 10% / 12% |
| Pradawny Strażnik | 5–8 | 3000 | 18 | 360 | 14% / 8% / 10% |

Poziom jest rozwiązywany przy utworzeniu instancji. Zwykły awans gracza w środku walki nie leczy i nie wzmacnia już istniejącego przeciwnika. F9 jest świadomym wyjątkiem: po wczytaniu wywołuje `refresh_scaled_stats(GameState.level)` dla wszystkich aktywnych wrogów i przelicza ich wartości, zachowując bieżący procent HP. Poziom ponad maksimum daje dokładnie wynik maksimum, co jest chronione testem równości całego snapshotu.

Żuk stosuje mnożnik damage także do szarży. Strażnik stosuje go do Runicznego uderzenia i Promienia. Jeżeli specjalny damage nie istnieje w danych, fallback powstaje z autorskiego bazowego damage i otrzymuje mnożnik tylko raz. Ponowne F9 jest więc idempotentne: nie skaluje już przeliczonej wartości. Każdy z trzech kontrolerów emituje przeskalowane XP zamiast niezależnej stałej nagrody.

## Kontrakt podstawowego TTK

TTK jest liczone deterministycznie:

```text
hits = ceil(enemy_health / hit_damage)
seconds_from_first_hit = (hits - 1) × attack_interval
action_window_seconds = hits × attack_interval
```

Kryterium wydania korzysta z `action_window_seconds`. Dzięki temu zawiera koszt wykonania pierwszego ataku i nie myli czasu między pierwszym a ostatnim trafieniem z pełnym zajęciem wejścia bojowego.

### Macierz poziomu bazowego

| Cel | Warrior: damage / odstęp | Wynik Warrior | Shaman: damage / odstęp | Wynik Shaman | Wymagane okno |
|---|---:|---:|---:|---:|---:|
| Slime poziomu 1, 120 HP | 18 / 0,48 s | 7 trafień, 3,36 s | 20 / 0,62 s | 6 trafień, 3,72 s | 3–4,5 s |
| Żuk poziomu 2, 300 HP | 20 / 0,48 s | 15 trafień, 7,20 s | 22 / 0,62 s | 14 trafień, 8,68 s | 6–10 s |
| Strażnik poziomu 5, 3000 HP | 32,5 / 0,48 s | 93 trafienia, 44,64 s | 33,5 / 0,62 s | 90 trafień, 55,80 s | 40–60 s |

Różnica na bossie wynosi 25% względem szybszego wyniku i pozostaje poniżej limitu 30%.

Pomiar jest celowo `basic-only`: nie uwzględnia zdolności, Okrzyku bojowego, krytyków, ruchu, uniku, leczenia, doboru celów ani czasu dojścia. Warrior i Shaman mogą mieć różne pełne tempo ze względu na dystans, utility i specjalizację. Zmiana metodologii wymaga nowego kontraktu zamiast cichej podmiany liczb.

## Biegłość broni w runtime

`KostkaDB.weapon_skill_bonuses()` zamienia zapisane punkty na procenty:

| Biegłość | Obrażenia za punkt | Poziom 1 | Poziom 100 | Poziom 300 |
|---|---:|---:|---:|---:|
| Miecze | 0,05% | 0,05% | 5% | 15% |
| Kostury | 0,04% | 0,04% | 4% | 12% |

Player używa mnożnika `1 + damage_percent / 100` w ataku podstawowym i podczas budowania kontekstu każdej zdolności ofensywnej. Trafienie nadal zwiększa postęp przez istniejący `record_weapon_use()`. HUD i ekran wyposażenia prezentują efektywne obrażenia, bieżące punkty oraz bonus procentowy.

`accuracy_percent` jest nadal wyliczany i dostępny w snapshotcie, lecz 0.23 nie dodaje losowego pudła. Nie należy opisywać go jako działającej szansy trafienia.

## Tożsamość klasowa sprzętu

Opcjonalne `allowed_classes` jest sprawdzane przed regułą typu pancerza:

| Przedmiot | Dozwolone klasy |
|---|---|
| Drewniany miecz | Warrior, Berserker, Ninja, Hunter |
| Kostur początkującego | Shaman, Priest, Mage |
| Totem Srebrnej Łąki | Shaman |
| Nogawice Zielonego Szlaku | Warrior i Shaman przez wspólny leather; bez dodatkowego ograniczenia |

Nieprawidłowa klasa nie może założyć przedmiotu ani otrzymać jego statystyk z uszkodzonego układu save. Zmiana klasy i import zapisu czyszczą niezgodne aktywne sloty, ale nie usuwają przedmiotów z `inventory`. `equip_first_weapon()` pomija niezgodne bronie, a `Player._current_weapon_skill()` sprawdza zgodność jeszcze raz i ignoruje nawet surowy wpis wstrzyknięty z pominięciem `GameState`.

Reguła jest identyczna w obu loaderach dodatku: `godot/addons/kostka_forge/kostka_database.gd` i kopii runtime w `godot/game/addons/kostka_forge/kostka_database.gd`. Obie obsługują `allowed_classes` oraz cache sparsowanych wpisów tabel lootu, zerowany przy przebudowie indeksów.

## Nogawice i loot

`nogawice_zielonego_szlaku` są przedmiotem uncommon poziomu 3:

- slot `legs`;
- leather;
- 1 armor;
- 2 Stamina;
- 4 Versatility rating;
- proceduralny model `procedural://equipment/green_trail_leggings`;
- widoczna nakładka na żywym Purrianinie i w podglądzie 3D.

Tabela slime’a ma jeden znormalizowany roll:

```text
galaz, 90, 1, 2
drewniany_miecz, 5, 1, 1
nogawice_zielonego_szlaku, 5, 1, 1
```

Suma wag wynosi 100. Seedowana próba 2000 losowań wymaga wyniku nogawic między 3% a 7%. Razem z 1000 losowań Żuka i 25 gwarantowanymi rdzeniami pełny test zawartości wykonuje 3025 losowań.

Slot `legs` był częścią save v6 od wersji 0.21, dlatego dodanie przedmiotu nie zmienia formatu zapisu. Pierwszy drop automatycznie wypełnia pusty slot, a zapis i F9 odtwarzają dokładne przypisanie.

## Testy

Dedykowany test:

```powershell
Godot_v4.7-stable_win64.exe --headless --path godot/game --script res://tests/combat_balance_test.gd
```

Wymagany marker: `MYTHBOUNDS_COMBAT_BALANCE_OK checks=18`.

Pełna bramka 0.23:

- 27/27 zestawów headless;
- 8/8 zestawów graficznych/wydajnościowych;
- `equipment_runtime_test.gd` 32/32;
- `player_class_runtime_test.gd` 36/36;
- 60/60 FPS na Intel UHD 620: 449 węzłów bazowo, 450 z bossem, 583 z menu, po 360 klatek;
- desktop 24/24 zakładki i 0 błędów, ostrzeżeń lub logów;
- finalny EXE 0.23.0: 1 932 800 bajtów, SHA-256 `A7F07325AF230C4AB24F86E6E2C75C416ED2FF8CC2F782F12C83AD9EE8D9D1A8`.

## Dalszy balans

- pełne rotacje zdolności, koszty Staminy i Spiritu;
- skuteczność leczenia i przeżywalność obu specjalizacji Shamana;
- wpływ wysokiej biegłości i pełnego zestawu wyposażenia na okna TTK;
- cele poziomów 6–8 oraz kolejne biomy;
- dopiero po tych pomiarach trzecia grywalna klasa.
