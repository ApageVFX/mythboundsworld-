# Architektura sieci Mythbounds

## Kontrakt 0.36

| Obszar | Właściciel | Stan 0.36 |
|---|---|---|
| sesja ENet i lista graczy | host | działa |
| ruch lokalnej postaci | dany gracz, walidowany przez hosta | działa |
| zdalny Purrian i nazwa | snapshot hosta | działa |
| seed i geometria świata | deterministycznie na obu PC | działa lokalnie |
| zapis, questy, crafting, zasoby | host | klient zablokowany |
| przeciwnicy, obrażenia, loot | docelowo host | jeszcze niesynchronizowane |
| czas świata i obozy | docelowo host | jeszcze niesynchronizowane |

## Przepływ

1. Host tworzy `ENetMultiplayerPeer` na UDP `7777`, maksymalnie dla jednego klienta.
2. Klient łączy się po IPv4 i wysyła wersję protokołu oraz nazwę.
3. Host akceptuje tylko `mythbounds-coop-1`.
4. Klient wysyła swój snapshot ruchu co około 50 ms.
5. Host odrzuca pakiety z błędnymi liczbami, zbyt wysoką częstotliwością, pozycją poza światem albo nadmiernym skokiem.
6. Host rozsyła zatwierdzone snapshoty obu graczy. Zdalny model interpoluje je i nie ma kolizji.

Powyższy limit i snapshoty obu graczy opisują wyłącznie prototyp 0.36. Docelowa konfiguracja to host + maksymalnie siedmiu klientów. Rozszerzenie musi używać interest management, stabilnych `network_entity_id`, snapshotów per obszar oraz testów etapowych 2 → 4 → 8; nie wolno rozsyłać pełnego stanu całego świata do każdego gracza.

## Reguły dla przyszłych implementacji

- Klient wysyła zamiar: `attack`, `interact`, `gather`, `craft`; nigdy gotowy wynik ani nagrodę.
- Host waliduje dystans, cooldown, koszt, wymagania, stan celu i kolejność zdarzeń.
- Host przyznaje obrażenia, przedmioty, XP, postęp questa i zapis.
- RPC zmieniające stan muszą być niezawodne i idempotentne albo mieć numer sekwencji.
- Ruch i kosmetyczne snapshoty mogą być `unreliable`.
- Zmiana schematu pakietów wymaga nowej wersji `PROTOCOL_VERSION` i testu z niezgodnym klientem.
- Save klienta nie może nadpisywać świata hosta. Docelowo osobno zapisujemy profil postaci gościa i stan świata hosta.
- Nie otwieramy portów TCP. Internetowy transport 0.36 wymaga wyłącznie UDP `7777`.

## Pliki

- `scripts/network/coop_session.gd` — peer, handshake, walidacja i snapshoty;
- `scripts/network/remote_player_proxy.gd` — lekka zdalna postać;
- `scripts/network/coop_lobby.gd` — ekran host/join i parametry startowe;
- `tests/coop_session_test.gd` — kontrakt nazw, portu, protokołu i proxy;
- `scripts/build_coop_package.ps1` — przenośna paczka Windows.
