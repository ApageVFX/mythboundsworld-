# Jak testować Mythbounds 0.34

## Najprostszy test ręczny

1. Uruchom `Uruchom Mythbounds PLAYGROUND.cmd`.
2. W panelu Playground wybierz **Spawn class patrol**.
3. Sprawdź trzy sylwetki: czerwono-złoty Vanguard, zielony Skirmisher i fioletowy Artillery.
4. Włącz invincibility, aby spokojnie obserwować walkę.
5. Podejdź do grupy. Wszystkie trzy postacie powinny skupić się na graczu, zachowując dystanse klasowe.
6. Hunter naprzemiennie używa Pinning Shot i Quick Volley; Mage używa Arc Burst, a z bliska Frost Nova.
7. Obniż HP grupy lub pokonaj dwóch członków. Pozostali powinni przerwać formację i uciekać od obozu.

## Automatyczne testy

Uruchom:

```powershell
./scripts/test_game.ps1 -Mode Quick
./scripts/test_game.ps1 -Mode Full
./scripts/test_game.ps1 -Mode Visual
./scripts/test_game.ps1 -Mode Benchmark
```

Najważniejsze testy tego wydania:

- `patrol_tactics_controller_test.gd` — wspólny cel, role, abilities, Shield Wall i odwrót;
- `patrol_enemy_test.gd` — profile klas oraz budżet wizualny;
- `rest_encounter_data_consistency_test.gd` — data-driven loadouty i progi;
- `rest_encounter_game_integration_test.gd` — prawdziwy spawn z nocnego odpoczynku;
- `patrol_tactics_visual_test.gd` — raportowy kadr na Intel UHD 620;
- `patrol_tactics_benchmark_test.gd` — jeden kontroler, trzy postacie i minimum 30 FPS.

## Zgłoszenie błędu

Podaj seed spotkania, klasę członka, aktywną umiejętność, liczbę żywych członków, ich przybliżone HP oraz informację, czy patrol wszedł w tryb retreat. Dołącz screenshot F12.
