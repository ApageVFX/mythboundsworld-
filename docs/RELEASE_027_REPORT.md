# Raport wydania 0.27 — Night Watch

## Wynik

Wydanie jest gotowe do codziennego tworzenia danych i modeli. Mythbounds ma pierwszą data-driven pętlę ryzyka odpoczynku: sen `5×` może obudzić gracza przez zwierzę albo lekki patrol Warrior/Hunter/Mage. Rozstrzygnięcie jest deterministyczne i trwałe w save v9, więc F9 nie zmienia wyniku ani nie dubluje przeciwników.

## Najważniejsze elementy

- kolekcja CubeForge `rest_encounters`, edytor, schemat, migracja i walidacja;
- `RestEncounterSystem` z kontrolą co 90 minut czasu świata;
- dwa zdarzenia Purriańskiej Łąki: `meadow_animal_wakeup` i `wandering_class_patrol`;
- dokładnie trzy role patrolu: Warrior, Hunter i Mage;
- przywracanie normalnego czasu i sterowania po przerwaniu snu;
- GameState save v9 z cache rozstrzygniętych kontroli;
- `README_TWORCY.md`, workflow drzewa, eksportu, synchronizacji i testów;
- wspólny runner `Quick`, `Full`, `Visual`, `Benchmark` i `All`.

## QA Godota

| Bramka | Wynik |
|---|---:|
| Quick | 8/8 |
| Full | 52/52 |
| Visual | 9/9 |
| Benchmark/soak | 5/5 |
| All | 66/66 |

Testy obejmują deterministyczność, ryzyko namiotu i śpiwora, walidację danych, migrację zapisu, F9 bez rerollowania, faktyczne przerwanie odpoczynku, trzy role patrolu, cleanup oraz budżet grup rysowania.

## Wydajność Intel UHD 620

| Scena | Średnie FPS | Węzły |
|---|---:|---:|
| Świat bazowy | 132,6 | 526 |
| Dungeon | 127,5 | 527 |
| Equipment Menu | 134,3 | 660, w tym 76 podglądu |
| First Hearth | 124,8 | 582, w tym 5 mieszkańców |
| Soak | zaliczony | 526 |

Wszystkie automatyczne bramki budżetu i stabilności zostały zaliczone. Projekt pozostaje w rendererze Compatibility.

## QA CubeForge Desktop

- centrum danych i modeler: HTTP 200;
- 24 typy danych, w tym `rest_encounters`;
- 28/28 zakładek na projekcie z 215 elementami i 0 błędów walidacji;
- 0 błędów i 0 ostrzeżeń konsoli;
- modeler: 52 warstwy przed i po kliknięciu;
- kliknięcie wybrało Y=50 bez utworzenia warstwy;
- kółko na siatce przeszło z Y=50 do istniejącej Y=49, nadal przy 52 warstwach;
- obecne kategorie: postać, drzewo, skała, chmura, roślina, budowla, teren i efekt.

Po pierwszym raporcie poprawiono również kolejność indeksów trójkątów terenu. Górne powierzchnie schodkowej ziemi są teraz widoczne, a pełna regresja po poprawce ponownie zakończyła się wynikiem 52/52 headless i 9/9 visual. Test terenu wykonał 33 308 kontroli, w tym jawny warunek clockwise winding Godota.

## Artefakt Windows

- plik: `CubeForge-win_x64.exe` / `CubeForge.exe` na Pulpicie;
- wersja: 0.27.0;
- rozmiar: 1 971 712 bajtów;
- SHA-256: `8378DC86AE90C7971090BA0CE8EEC399AD0BA90048228188549AC30D9A9F1BDB`.

## Screenshot

![Patrol klasowy przerywający nocny odpoczynek](screenshots/0.27/mythbounds_rest_encounter.png)

Screenshot pochodzi z automatycznej sceny wizualnej i potwierdza angielski komunikat runtime, widoczne pełne podłoże, obóz oraz czytelne etykiety Warrior, Hunter i Mage.

## Znane ograniczenie

Model środowiska opublikowany w CubeForge trafia poprawnie do `assets.models` i eksportu, ale nie pojawia się jeszcze automatycznie w świecie. Purriańska Łąka nadal używa własnych proceduralnych dekoracji. Kolejny ważny etap to uniwersalny spawner, który odczyta powiązania biomu i zbuduje osadzony voxelowy mesh.
