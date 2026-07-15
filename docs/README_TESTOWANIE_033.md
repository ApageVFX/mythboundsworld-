# Mythbounds 0.33 — testowanie Living Regions

## Uruchomienie

- `Uruchom Mythbounds PLAYGROUND.cmd` — gra z panelem F1 i osobnym zapisem;
- `Uruchom Mythbounds TEST.cmd` — normalny przebieg na osobnym zapisie;
- `Testy Mythbounds QUICK.cmd` — szybkie testy świata, wody i zagrożenia;
- `Testy Mythbounds ALL.cmd` — pełna regresja, testy wizualne i benchmarki.

## Scenariusz ręczny

1. Uruchom PLAYGROUND i przejdź do First Hearth.
2. Porozmawiaj z general merchantem i kup **Empty Flask**.
3. Podejdź do studni pośrodku osady. `E` powinno rozpocząć krótkie napełnianie, a po zakończeniu Empty Flask ma zniknąć i pojawić się Water Flask.
4. Spróbuj ponownie bez pustej fiolki. Gra powinna wyświetlić `Required: Empty Flask ×1` i nie zmienić ekwipunku.
5. Wróć w okolice startu i zbierz Meadow Silverleaf. Zwiększanie Herbalism pozostaje częścią normalnego rozwoju profesji.
6. Idź dalej od startu. Po przekroczeniu granicy chunków gra pokazuje nazwę regionu i zakres poziomów przeciwników.
7. Sprawdź Ember Bloom w Amber Wilds. Przy Herbalism poniżej 15 zbieranie musi zostać zablokowane czytelnym wymaganiem.
8. Zapisz `F5`, odejdź tak, by chunk zasobu został wyładowany, wróć i wczytaj `F9`. Pozycja i stan wyczerpania zasobu nie mogą się zmienić.
9. Użyj `F12`, by zapisać screenshot błędu lub nieczytelnego obiektu.

## Oczekiwane pierścienie

- 0–31,99 m: Trailhead Green, przeciwnicy 1–2;
- 32–63,99 m: Amber Wilds, 2–4;
- 64–95,99 m: Whispering Verge, 4–6;
- od 96 m: Deepwild, 6–8.

Zakres stworzenia nadal obowiązuje. Forest Slime pozostaje w swoim autorskim zakresie 1–3, a Stone Beetle 2–4.

## Zgłoszenie błędu

Podaj region, przybliżoną odległość od startu, współrzędne/chunk, poziom gracza, poziom Herbalism, zawartość ekwipunku przed i po interakcji oraz informację, czy użyto F9. Dołącz screenshot F12.
