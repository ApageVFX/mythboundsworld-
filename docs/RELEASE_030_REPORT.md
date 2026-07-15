# Raport Mythbounds 0.30 — Trail Movement

Naprawiono blokującą eksplorację mobilność postaci. `Space` skacze, `Shift` uruchamia sprint, a `Ctrl` wykonuje unik z voxelowym fikołkiem. Kontroler automatycznie podnosi kapsułę na pojedynczy stopień terenu i stabilizuje zejście przez floor snap.

## QA

- dedykowany test ruchu: 15/15;
- Quick: 10/10;
- Full headless: 55/55;
- Visual: 10/10;
- Benchmark/soak: 5/5.

Pomiar Intel UHD 620: świat 133,9 FPS średnio, Forgotten Grove 131,7 FPS, Equipment Menu 134,2 FPS i First Hearth 134,6 FPS. Dodatkowa logika ruchu nie obniżyła średniego budżetu poniżej wcześniejszego celu.
