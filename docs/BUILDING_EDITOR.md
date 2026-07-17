# CubeForge — edytor budynków i modułów

Edytor budynków jest częścią lokalnego Modelera 3D. Nie wymaga przeglądarki internetowej ani serwera; w aplikacji CubeForge otwórz Modeler i sekcję **Edytor budynków**.

## Kategorie

- `building` — kompletny mały budynek;
- `wall`, `roof`, `door`, `window`, `floor` — moduły konstrukcyjne;
- `furniture` — wyposażenie wnętrz;
- `lamp` — dekoracja ze znacznikiem źródła światła;
- `road` — fragment nawierzchni lub obrzeża drogi.

Przyroda (`tree`, `rock`, `cloud`, `plant`) i teren pozostają osobnymi kategoriami. Model opublikowany w kategorii budynkowej trafia do kolekcji `building_assets`, a nie do ekwipunku gracza.

## Szybki workflow

1. Wybierz profil **Budynek · 64×64×96** albo mniejszą siatkę dla pojedynczego modułu.
2. Uruchom preset: Dom, Ściana, Dach, Drzwi, Okno lub Lampa.
3. Przełączaj istniejące warstwy kółkiem myszy, maluj na siatce albo bezpośrednio w podglądzie 3D.
4. Nadaj stabilne ID, angielską nazwę w grze i właściwą kategorię.
5. Kliknij **Dodaj do biblioteki świata**.
6. W Centrum danych otwórz **Budynki i moduły** i uzupełnij biomy, sockety, kolizję oraz tagi.

## Sockety i składanie

`socket_tags` opisują zgodne krawędzie, np. `wall_n`, `wall_s`, `door_2w`, `roof_low`. Pierwsza wersja runtime nie składa budynków dowolnie. Generator wybiera zatwierdzony kompletny budynek albo zestaw modułów o zgodnych socketach i sprawdza footprint przed ustawieniem.

Drzwi używają `collision_mode=doorway`, podłogi i drogi `walkable`, lampa `decorative`, a pełne ściany/dachy `solid`. Prawdziwe światło tworzy runtime tylko dla najbliższych lamp; dalsze korzystają z emisji materiału zgodnie z budżetem Intel UHD 620.

## Zasady assetów

- Pivot całego budynku i modułu ma znajdować się na środku dolnej powierzchni.
- Jedna kratka modułu musi zachować tę samą `voxel_scale` w obrębie zestawu.
- Otwór drzwi powinien pasować do postaci, kamery i nawigacji AI.
- Wnętrze musi dać się przejść bez swobodnego niszczenia terenu.
- Nazwa, ID, paleta i sylwetka są autorskie; inspiracja nie oznacza kopiowania assetów.

## Stan implementacji

Gotowe są kategorie, profil 64×64×96, sześć presetów, publikacja do `building_assets` i edycja danych w Centrum. Automatyczne składanie wiosek/dungeonów z socketów pozostaje zadaniem runtime i wymaga osobnych testów kolizji, nawigacji, wejścia przez drzwi oraz wydajności.
