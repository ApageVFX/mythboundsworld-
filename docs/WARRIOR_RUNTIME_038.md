# Warrior / Weapon Master — runtime pionowego wycinka

Status: wdrożone i przetestowane. To pierwszy kontroler zgodny z `CLASS_COMBAT_DESIGN.md`.

## Sterowanie i zasoby

- `LMB` wykonuje podstawowy atak wyposażoną bronią. Tylko zatwierdzone trafienie daje 14 Rage.
- `RMB` ładuje `Weapon Finisher`. Szybkie puszczenie kosztuje 25 Rage, pełne ładowanie 100 Rage. Wraz z ładunkiem rosną obrażenia, łuk trafienia i zasięg.
- `1–4` uruchamiają cztery aktywne zdolności.
- `MMB`, `Shift` i `Ctrl` nadal używają fizycznej staminy. Rage nigdy nie zasila ruchu.

## Cztery sloty Weapon Mastera

1. `Charge` — krótki atak w kierunku patrzenia z lekkim staggerem.
2. `Whirlwind` — pojedynczy czytelny impuls 360°.
3. `Guard Break` — wąski cios, który wywołuje `apply_armor_break`, jeśli cel obsługuje ten status.
4. `Weapon Guard` — 2,5 sekundy aktywnej obrony; mnożnik przyjmowanych obrażeń wynosi 0,45.

## Kompatybilność

Techniczny ID specjalizacji pozostaje `warrior_blademaster`, lecz nazwa wyświetlana to `Weapon Master`. Stare wywołania `warrior_power_strike` przechodzą na `warrior_charge`, a `warrior_battle_cry` na `warrior_weapon_guard`. Dzięki temu starsze sceny i automaty nie przestają się ładować.

## Weryfikacja

- `warrior_abilities_test.gd` — 35 kontroli zasobu, kosztów, stożków, buffu i kompatybilności;
- `player_class_runtime_test.gd` — 42 kontrole integracji klas, LMB, RMB, biegłości broni i osobnej staminy;
- `smoke_test.gd` — pełna scena gry, trafienie zdolnością Rage i zapis;
- `player_movement_test.gd` — mapowanie RMB i czwartego slotu wraz z ruchem.

## Następny etap

Shaman powinien przejść na ten sam kontrakt: `Spirit Strike` generujący Spirit po trafieniu, ładowany `Totemic Burst`, cztery sloty oraz brak pasywnej regeneracji zastępującej aktywną pętlę. Po migracji należy dopiero rozwijać Priest of Light.
