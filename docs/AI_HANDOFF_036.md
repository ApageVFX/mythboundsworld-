# AI handoff — Mythbounds 0.36

## Stan faktyczny

Co-op alpha działa jako ENet/UDP host + jeden klient. Dwa lokalne procesy połączyły się przez `127.0.0.1`; obie strony potwierdziły dwóch graczy. Synchronizowane są pozycja, obrót, nazwa i obecność. Host waliduje podstawowe pakiety ruchu. Klient ma zablokowane zapisy, interakcje, ataki, zdolności i lokalne użycie ekwipunku, ponieważ systemy świata nie są jeszcze replikowane.

Host + jeden klient jest tylko limitem alpha 0.36. Docelowy limit produktu to ośmiu graczy: host + siedmiu gości. Po stabilizacji host-authoritative systemów zwiększaj pojemność etapami 2 → 4 → 8 i dodaj interest management; nie traktuj obecnej stałej liczby peerów jako decyzji projektowej.

## Kolejność dalszych zadań

1. Dodać test 15-minutowego połączenia na dwóch fizycznych komputerach w LAN i log telemetryczny ping/jitter/loss.
2. Replikować zegar świata, odpoczynek i pogodę ze snapshotu hosta.
3. Nadać stabilne `network_entity_id` przeciwnikom i hostować ich AI, HP, śmierć oraz respawn.
4. Zastąpić blokadę ataku żądaniem do hosta: typ akcji, kierunek, numer sekwencji; host sprawdza cooldown, zasięg i cel.
5. Replikować loot jako host-authoritative pickup z jednorazowym ID.
6. Replikować gathering/crafting/interakcje NPC jako żądania i odpowiedzi.
7. Rozdzielić save na host world save oraz guest character profile; dodać migrację i test reconnect.
8. Dopiero potem synchronizować quest journal oraz nagrody i dodać wspólną instancję dungeonu.

## Nie wolno skracać

- Nie przyjmuj od klienta gotowych obrażeń, golda, XP ani przedmiotów.
- Nie synchronizuj całego `GameState` co klatkę.
- Nie dodawaj pełnej kolizji zdalnego proxy przed stabilizacją ruchu.
- Nie zmieniaj UDP 7777 ani `mythbounds-coop-1` bez migracji dokumentacji i testów.
- Nie deklaruj pełnego co-opu, dopóki questy, walka i loot pozostają lokalne.

## Testy obowiązkowe przy kolejnym kroku

- jednostkowy `coop_session_test.gd`;
- dwuprocesowy loopback host/client;
- niezgodna wersja protokołu;
- rozłączenie klienta i powrót hosta do 1/2;
- pełny runner `scripts/test_game.ps1 -Mode Full`;
- test na Intel UHD 620 z dwoma proxy i aktywnym patrolem;
- ręczny LAN na dwóch komputerach.
