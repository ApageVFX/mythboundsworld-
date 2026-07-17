# Raport wydania Mythbounds 0.36.0

## Rezultat

Pierwszy sendable co-op preview: host + jeden gość, bez instalacji Godota, bezpośrednio po IPv4 i UDP 7777. Wspólna obecność i ruch są gotowe do testu dwóch komputerów. Systemy świata pozostają bezpiecznie po stronie hosta.

Zakres dwóch osób jest ograniczeniem tego wydania testowego. Docelowy produkt obsługuje do 8 graczy (host + 7 gości), po etapowym rozszerzeniu i testach 2 → 4 → 8.

## Testy wykonane

- import projektu Godot 4.7 i rejestracja trzech nowych klas: bez błędów parsera;
- `coop_session_test.gd`: 11/11;
- prawdziwy dwuprocesowy loopback ENet przez `127.0.0.1`: PASS po stronie hosta i klienta;
- handshake `mythbounds-coop-1`: PASS;
- połączenie i rozłączenie: PASS;
- ekran 1280×720: zapisany w `docs/screenshots/0.36/mythbounds_coop_lobby_036.png`;
- pełna regresja: **65/65 Full, 14/14 Visual i 7/7 Benchmark/Soak**;
- Intel UHD 620: średnio 133,2 FPS w głównym benchmarku, 132,1 FPS w First Hearth i 144,8 FPS pętli patrolu;
- czysty folder finalnej paczki: host i klient `SMOKE PASS`, oba zdalne proxy utworzone, 0 błędów skryptów;
- ZIP: 84 225 458 bajtów, SHA-256 `76093288BA60DD806C07608F886FEFA231782633F57A0C2DDB356B572F2CD5F1`.

## Ograniczenia przed testem zewnętrznym

Nie wykonano jeszcze testu przez Internet, router/CGNAT ani na dwóch fizycznych PC. Nie są współdzielone walka, questy, przeciwnicy, loot, crafting, zasoby, obozy ani czas świata. Te elementy są jawnie zablokowane u gościa.

Rekomendowany pierwszy test zewnętrzny to wspólna sieć Hamachi/VPN: gość podaje wirtualny IPv4 hosta, a nie `localhost`. Paczka do wysłania jest na Pulpicie w `CubeForge/02_GRA_MYTHBOUNDS/Aktualna`.
