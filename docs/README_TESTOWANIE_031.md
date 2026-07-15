# Mythbounds 0.31 — TEST i Playground

Ta paczka uruchamia projekt przez przenośny Godot znajdujący się w `Pulpit\CubeForge\Godot`. Nie zawiera drugiej kopii silnika, dzięki czemu zajmuje mało miejsca. Tryby TEST i PLAYGROUND używają osobnych zapisów i nie nadpisują zwykłej postaci.

## Uruchamianie

- `Uruchom Mythbounds TEST.cmd` — normalna gra z osobnym save'em testowym;
- `Uruchom Mythbounds PLAYGROUND.cmd` — gra z panelem F1;
- `Testy Mythbounds QUICK.cmd` — krótka regresja;
- `Testy Mythbounds ALL.cmd` — Full, Visual i Benchmark.

## Co sprawdzić w 0.31

1. Uruchom PLAYGROUND, zamknij panel `F1` i rozejrzyj się myszą.
2. W lewym górnym panelu odczytaj `World 61/61 chunks · detail 13 · horizon 80 m` po zakończeniu kolejki.
3. Podejdź do granicy chunka. Teren powinien przesunąć się bez dziury, a liczby po chwili wrócić do 61/61 i 13.
4. Sprawdź, czy daleki teren przechodzi w mgłę przed końcem widoku, bez przezroczystej ziemi.
5. Teleportuj się do First Hearth. Wioska i pięciu NPC powinni pojawić się dopiero po podejściu, a nie już na odległym horyzoncie.
6. Sprawdź ruch: `WASD`, sprint `Shift`, skok `Space` i fikołek `Ctrl`.
7. Naciśnij `F12`, jeśli zobaczysz dziurę w terenie, nagłe pojawienie się wioski albo wyraźną pionową granicę mgły.

## Panel Playground

`F1` otwiera teleporty, zmianę pory dnia i mgły, klasy Warrior/Shaman, leczenie, materiały, przeciwników oraz zapis Playgroundu. `F12` zapisuje screenshot. TEST używa `user://mythbounds_test_build_save.json`, a PLAYGROUND `user://mythbounds_playground_save.json`.

## Zgłoszenie błędu

Podaj miejsce, kierunek patrzenia, liczbę `World X/61`, klasę, godzinę świata, oczekiwany i faktyczny efekt. Dołącz screenshot F12. Nie przenoś save'a Playgroundu do zwykłej gry.
