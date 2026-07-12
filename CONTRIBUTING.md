# Współpraca przy Kostka Forge

## Workflow

1. Wybierz zadanie z roadmapy/trackera.
2. Określ kryterium ukończenia.
3. Sprawdź zależności i decyzje.
4. Zrób najmniejszą spójną zmianę.
5. Przetestuj ją w zakresie ryzyka.
6. Zaktualizuj dokumentację i tracker.
7. Sprawdź diff.
8. Utwórz lokalny commit.

## Nazwy gałęzi

Jeżeli używane są worktree/forki:

- `feature/player-controller`;
- `feature/chunk-mesh`;
- `fix/model-export`;
- `docs/godot-setup`;
- `balance/warrior`.

## Commity

Przykłady:

- `Add Godot player controller prototype`;
- `Fix voxel paint export regression`;
- `Document chunk streaming decisions`;
- `Balance Warrior starter abilities`.

## Review

Sprawdź:

- zgodność z zakresem;
- błędy i regresje;
- wydajność na sprzęcie docelowym;
- kompatybilność formatu;
- brak skopiowanych assetów;
- testy;
- dokumentację;
- status w trackerze.

## Zmiana danych

Nie zmieniaj ID istniejącego rekordu bez migracji referencji. Zmiana nazwy wyświetlanej jest bezpieczniejsza. Po zmianie danych zawsze uruchom walidator.

## Duże funkcje

Podziel na etapy, które można uruchomić osobno. Na przykład generator świata:

1. tablica danych;
2. jeden mesh;
3. collider;
4. kilka chunków;
5. streaming;
6. zapis różnic;
7. dekoracje;
8. optymalizacja.

## Zgłaszanie problemów

Podaj środowisko, commit, kroki, oczekiwane zachowanie, wynik, log i screenshot. Dla proceduralnego świata podaj seed i pozycję.

