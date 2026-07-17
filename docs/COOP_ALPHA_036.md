# Mythbounds Co-op Alpha 0.36

Wersja 0.36 jest pierwszym rzeczywistym testem dwuosobowej sesji Mythbounds. Jedna osoba hostuje świat, a druga łączy się bezpośrednio po IPv4. Transport używa ENet przez UDP, port `7777`, a limit wynosi dokładnie dwie osoby: host i jeden gość.

Ten limit dotyczy wyłącznie prototypu 0.36. Docelowo Mythbounds obsługuje hostowaną sesję dla maksymalnie ośmiu graczy: host + siedmiu gości. Rozszerzenie będzie walidowane etapami 2 → 4 → 8 po uruchomieniu host-authoritative czasu, przeciwników, walki, lootu, interakcji i zapisów postaci.

Połączenie może iść po zwykłym LAN, wirtualnym LAN Hamachi/VPN albo publicznym IPv4. W Hamachi gość wpisuje wirtualny adres hosta (często `25.x.x.x`); `127.0.0.1` działa wyłącznie na tym samym komputerze.

## Co działa

- hostowanie i dołączanie po IP;
- jawna wersja protokołu `mythbounds-coop-1` i odrzucenie niezgodnej paczki;
- synchronizacja pozycji, obrotu, obecności i nazwy gracza około 20 razy na sekundę;
- lekki voxelowy Purrian jako zdalna postać, interpolowany bez fizycznej kolizji;
- komunikaty połączenia, rozłączenia i błędów;
- host sprawdza częstotliwość, poprawność liczb, granice świata i nienaturalne skoki pozycji klienta;
- identyczny deterministyczny seed świata po obu stronach;
- osobny ekran `MYTHBOUNDS · CO-OP ALPHA` oraz launchery bez potrzeby instalowania Godota.

## Świadome ograniczenia

To nie jest jeszcze pełna wspólna kampania. Host jest właścicielem zapisu i interakcji. Gość może eksplorować i widzieć hosta, ale nie może jeszcze zmieniać questów, ekwipunku, zasobów, craftingu ani wspólnej walki. Przeciwnicy, czas świata i łupy nie są jeszcze replikowane. Ograniczenie chroni zapis i zapobiega dwóm sprzecznym wersjom świata.

## Sterowanie

- `WASD` — ruch;
- `Shift` — sprint;
- `Space` — skok;
- `MMB` — unik/przewrót;
- `Ctrl` + kierunek ku ścianie — wspinanie;
- mysz — kamera;
- `Esc` — zwolnienie lub przechwycenie myszy.

## Kryterium następnego etapu

Najpierw dwie osoby powinny zaliczyć 15-minutową eksplorację bez rozłączenia. Dopiero potem należy wdrożyć kolejno: zegar i pogodę hosta, wspólnych przeciwników, żądania ataku, wspólny loot, interakcje, quest journal i zapis obu postaci.
