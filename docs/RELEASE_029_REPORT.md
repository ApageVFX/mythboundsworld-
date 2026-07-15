# Raport wydania Mythbounds 0.29 — Testing Grounds

## Wynik

Przygotowano lokalny build źródłowy TEST oraz PLAYGROUND uruchamiany jednym kliknięciem przez przenośnego Godota. Tryby mają własne pliki zapisu, więc nie naruszają standardowego postępu.

## Zakres

- natywny panel Playground działający bez przeglądarki;
- 20 akcji testowych oraz skróty F1 i F12;
- teleporty, kontrola pory dnia i mgły, klasy, leczenie, wyposażenie testowe, spawner i nieśmiertelność;
- izolowanie i czyszczenie przeciwników utworzonych przez Playground;
- osobny zapis TEST i osobny zapis PLAYGROUND;
- cztery pulpituowe launchery oraz instrukcja testowania;
- automatyczny test funkcjonalny wszystkich krytycznych akcji i test wizualny panelu 1280×720.

## QA

- Quick: 9/9;
- Full headless: 54/54;
- Visual: 10/10;
- Benchmark/soak: 5/5.

Pomiar lokalny na Intel UHD 620: świat 133,2 FPS średnio, Forgotten Grove 132,6 FPS, Equipment Menu 124,4 FPS i First Hearth 129,5 FPS. Oba rzeczywiste uruchomienia z argumentami `--test-build` i `--playground` zakończyły się kodem 0 bez błędów skryptu.

## Dowód wizualny

Zrzut panelu powstaje jako `mythbounds_playground_029.png` i jest kopiowany do `docs/screenshots/0.29/` podczas składania wydania.
