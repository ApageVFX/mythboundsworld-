# Obozowanie i czas świata 0.26

## Sterowanie

- `B` — otwarcie/zamknięcie menu obozu;
- strzałki lub mysz — wybór Campfire, Travel Bedroll albo Trail Tent;
- `Enter` — przejście do podglądu ustawienia;
- ruch i kamera — wybór miejsca przed postacią;
- `E`, LPM lub `Enter` — potwierdzenie poprawnego ustawienia;
- `Esc` — anulowanie podglądu;
- `E` przy ognisku — crafting terenowy;
- `E` przy śpiworze lub namiocie po zmroku — odpoczynek do 06:00;
- `E` lub `Esc` w trakcie odpoczynku — wcześniejsze przerwanie.

## Reguły ustawiania

Podgląd jest zielony tylko na wystarczająco płaskim podłożu poza dungeonem, footprintem osady, kolizją innego obozu i bez przeciwnika w promieniu siedmiu metrów. Koszt jest sprawdzany i pobierany atomowo dopiero przy potwierdzeniu. Nieudane ustawienie nie zużywa przedmiotu.

## Czas i odpoczynek

Jedna rzeczywista sekunda przesuwa zegar o cztery minuty gry, więc pełna doba trwa około sześciu minut. Fazy świata to dawn, day, dusk i night. Odpoczynek po zmroku ustawia mnożnik `5×`, regeneruje postać i kończy się o 06:00. Namiot ma lepszą jakość odpoczynku oraz niższy przyszły mnożnik ryzyka spotkania niż śpiwór.

## Zapis

GameState save v8 dodaje `world_state.world_time` i `world_state.placed_camps`. Import starszego zapisu tworzy bezpieczny poranek i pustą listę obozów. Każdy zapisany obiekt ma stabilne ID typu, pozycję i orientację; nieznane lub zduplikowane rekordy są ignorowane.

## Dane CubeForge

Kolekcja `camping_items` wiąże obiekt z przedmiotem, recepturą, rolą, tagami placementu, kosztem, czasem ustawienia/spakowania, promieniem, jakością snu, regeneracją, ryzykiem spotkania oraz referencją proceduralnego modelu. Wszystkie odwołania są walidowane przed eksportem do Godota.

## Następne rozszerzenie

Kolejny etap wykorzysta istniejące `encounter_risk_multiplier` do deterministycznych kontroli podczas snu: zwierzęta zależne od biomu i trzyosobowe patrole klasowe. Zdarzenie przerwie odpoczynek bez cofania zegara i bez powielania przeciwników po wczytaniu.

