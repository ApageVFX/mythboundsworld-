# Dziedzictwo Strażnika 0.21 — quest, crafting i wyposażenie

## Cel wycinka

Wersja 0.21 zmienia zwycięstwo nad pierwszym bossem w trwały rozwój postaci. Gracz otrzymuje rdzeń, kończy czwarty quest Miry, kompletuje materiały, wytwarza amulet przy kowadle, automatycznie zakłada go w pusty slot i od razu widzi zmianę modelu oraz statystyk.

## Pełna pętla

1. Trzecie zadanie Miry odblokowuje `mira_straznik_gaju` — **Serce Zapomnianego Gaju**.
2. Akceptowany cel wymaga pokonania `pradawny_straznik`.
3. Boss przyznaje unikalny `rdzen_straznika`.
4. Oddanie zadania u Miry daje 220 XP, 55 monet, 2 rudy złota i 4 materiały lniane.
5. Wcześniejsze zadania dostarczyły już 1 rudę złota i 2 materiały lniane; razem gracz ma 3 rudy i 6 lnu.
6. Przy kowadle, z Kowalstwem 1, receptura zużywa rdzeń oraz komplet materiałów.
7. Powstaje jeden `amulet_straznika_gaju`, który automatycznie trafia do pustego slotu amuletu.
8. Na Purrianinie pojawia się voxelowy amulet, a HUD i walka korzystają z nowych statystyk.

## Czwarty quest Miry

Quest używa zdarzenia `kill` i stabilnego celu `pradawny_straznik`. Nagroda nie zawiera gotowego amuletu — dostarcza brakujące surowce, aby zachować znaczenie profesji i stanowiska.

Quest save ma wersję 2. Stary zapis, w którym wszystkie trzy wcześniejsze zadania są ukończone, nie jest traktowany jako zakończony cały łańcuch: migracja ustawia czwarte zadanie jako dostępne. Jeśli gracz pokonał bossa przed zaakceptowaniem lub wczytaniem tego questa, `defeated_bosses` retroaktywnie uzupełnia aktywny cel dokładnie raz.

Oddanie korzysta z `GameState.apply_quest_reward()`. XP, monety i wszystkie materiały są stosowane razem, a sygnał oddania synchronizuje quest state przed autosave. Ponowne oddanie ukończonego zadania zwraca brak wyniku i nie przyznaje nagrody drugi raz.

## Receptura

ID: `amulet_straznika_gaju_kowalstwo`.

- profesja: `blacksmithing`;
- wymagany poziom: 1;
- stanowisko: `anvil`;
- czas bazowy: 8 sekund;
- składniki: 1 `rdzen_straznika`, 3 `ruda_zlota`, 6 `material_lniany`;
- wynik: 1 `amulet_straznika_gaju`.

Transakcję wykonuje `ProfessionSystem`. Najpierw sprawdza wszystkie składniki i wymagania, potem na kopii stanu odejmuje komplet oraz dodaje wynik. UI kowadła nie może rozdzielać tej operacji na niezależne kroki.

## Model slotów

Save v6 utrzymuje dziesięć stabilnych slotów:

| Slot | Przeznaczenie |
|---|---|
| `weapon` | broń główna lub dwuręczna |
| `off_hand` | tarcza albo przedmiot drugiej ręki |
| `head` | głowa |
| `chest` | tors |
| `hands` | dłonie |
| `legs` | nogi |
| `feet` | stopy |
| `amulet` | naszyjnik lub amulet |
| `ring_1` | pierwszy pierścień |
| `ring_2` | drugi pierścień |

Przedmiot działa tylko, gdy istnieje w ekwipunku, pasuje do slotu i spełnia ograniczenia klasy. `get_equipped_items()` liczy użyte egzemplarze, więc jeden posiadany amulet wpisany omyłkowo do kilku slotów daje bonus tylko raz.

Pierwszy zdobyty przedmiot może automatycznie wypełnić pusty, zgodny slot. Zajęty slot nie jest automatycznie nadpisywany. Skrót `V` przechodzi po posiadanych amuletach w stabilnej kolejności; jest prostym interfejsem prototypowym przed ekranem pełnego wyposażenia.

## Amulet Strażnika Gaju

Amulet jest epickim przedmiotem poziomu 8. Daje:

- 2 Strength;
- 2 Agility;
- 2 Intellect;
- 6 Stamina;
- 5 Spirit;
- 12 Versatility rating;
- 2 pancerza.

Sześć punktów Staminy daje w obecnym profilu 30 zdrowia. Agility lekko przyspiesza ruch i, zależnie od klasy, zwiększa moc. Strength, Agility oraz Intellect są ważone profilem klasy, więc ten sam przedmiot działa sensownie na Warriorze i Shamanie bez osobnego kodu. Pancerz korzysta z formuły `100 / (100 + armor)`. Versatility zwiększa obrażenia wychodzące i daje połowę swojej wartości jako dodatkową redukcję przychodzących. Spirit zwiększa regenerację zasobu klasy oraz lekką regenerację zdrowia prototypu.

`GuardianAmulet` jest lekkim modelem z voxelowego sznura, złotej ramy i zielonego rdzenia. Widoczność zależy wyłącznie od ID w slocie `amulet`.

## HUD i sterowanie

Plecak pokazuje:

- aktywną broń;
- aktywny amulet;
- obrażenia;
- pancerz;
- prędkość ruchu;
- moc klasy.

`V` przełącza amulet. `I` lub `Tab` otwiera bieżący lekki podgląd. Interaktywny układ wszystkich dziesięciu slotów, porównywanie przedmiotów i drag-and-drop pozostają następnym krokiem.

## Migracje

Save v6:

- tworzy brakujące sloty;
- mapuje stare `armor` do `chest`;
- zachowuje prawidłowe istniejące referencje;
- dobiera broń zgodną z klasą dla zapisu sprzed v6;
- wyposaża `kostur_poczatkujacego` staremu Shamanowi, jeśli znajduje się w jego ekwipunku.

Quest save v2 odblokowuje czwarte zadanie po ukończonym starym łańcuchu trzech zadań. Historia bossa i stan questa są uzgadniane również po F9.

## QA i wydajność

Macierz 0.21 zawiera 26 zestawów headless i 4 zestawy wizualne; pełny przebieg jest zielony. Dedykowany equipment runtime przechodzi 23 kontrole, w tym niezależne cykle obu slotów pierścieni.

Na Intel UHD 620 w OpenGL Compatibility, w próbce 360 klatek:

- scena bazowa: średnio/minimum 60 FPS, 447 węzłów;
- aktywny boss: średnio/minimum 60 FPS, 448 węzłów.

Desktop 0.21 przeszedł HTTP 200, 24/24 zakładki, kontrolę modelera i warstw oraz 0 błędów konsoli.

## Następny krok

Po zamknięciu bramek QA należy porównać TTK Warriora i Shamana z założonym amuletem oraz bez niego. Następnie warto zbudować interaktywny ekran pełnego wyposażenia i dodać kontrolowany loot dla pozostałych slotów.
