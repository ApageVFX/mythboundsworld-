# Mythbounds 0.29 — wersja TEST i Playground

Wydanie 0.29 dodaje dwa tryby przeznaczone do bezpiecznego sprawdzania gry. Oba zapisują postęp poza zwykłym save'em gracza.

## Uruchamianie z Pulpitu

W folderze `Pulpit\CubeForge` znajdują się cztery skróty:

- `Uruchom Mythbounds TEST.cmd` — zwykła gra z osobnym save'em testowym;
- `Uruchom Mythbounds PLAYGROUND.cmd` — gra z osobnym save'em i panelem narzędzi F1;
- `Testy Mythbounds QUICK.cmd` — krótki zestaw regresji, zalecany po każdej zmianie;
- `Testy Mythbounds ALL.cmd` — pełna regresja, testy wizualne i benchmarki.

TEST używa `user://mythbounds_test_build_save.json`, a PLAYGROUND używa `user://mythbounds_playground_save.json`. Standardowy `cubeforge_save.json` nie jest przez nie nadpisywany.

## Panel Playground

Panel otwiera i zamyka klawisz **F1**. Gdy jest otwarty, gra jest wstrzymana i można:

- teleportować się do Trailhead, First Hearth, Forgotten Grove albo miejsca testowania obozu;
- ustawić świt, dzień, zmierzch albo noc i przełączać mgłę dystansową;
- zmienić klasę na Warrior lub Shaman;
- uleczyć postać, dodać materiały i 250 gold oraz włączyć nieśmiertelność;
- tworzyć Forest Slime'a, Stone Beetle'a albo trzyosobowy patrol klasowy;
- usunąć wyłącznie przeciwników utworzonych przez Playground;
- zapisać osobny stan lub wykonać screenshot.

**F12** wykonuje screenshot także przy zamkniętym panelu. Plik trafia do katalogu danych użytkownika Godota; dokładna ścieżka pojawia się w żółtym komunikacie panelu.

## Krótka procedura ręcznego testu

1. Uruchom PLAYGROUND i zamknij panel F1.
2. Sprawdź WASD, sprint `Shift`, skok `Space`, fikołek `Ctrl`, kamerę, LMB i trzy zdolności.
3. Otwórz F1, ustaw Night 23:00 i sprawdź niebo oraz mgłę.
4. Teleportuj się do First Hearth i sprawdź pięciu NPC oraz ich usługi.
5. Dodaj Starter test kit, przejdź do Camp test spot i postaw ognisko, bedroll oraz tent.
6. Utwórz slime'a, beetle'a i class patrol; sprawdź walkę obiema klasami.
7. Teleportuj się do Forgotten Grove i sprawdź wejście, Guardiana oraz zmianę atmosfery.
8. Naciśnij F12 w każdym miejscu, w którym występuje problem.
9. Wykonaj Save playground, zamknij grę, uruchom ją ponownie i sprawdź F9.

## Zgłoszenie błędu

Do raportu zapisz: miejsce, klasę, godzinę świata, ostatnią wykonaną akcję, oczekiwany efekt i faktyczny efekt. Dołącz screenshot F12. Nie przenoś save'a Playgroundu do zwykłej gry — to środowisko celowo zawiera cheaty i dane testowe.
