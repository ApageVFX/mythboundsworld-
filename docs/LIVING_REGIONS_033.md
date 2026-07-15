# Mythbounds 0.33 — Living Regions

## Cel

Living Regions domyka trzy brakujące elementy etapu świata: wodę pobieraną do pojemnika, regionalne rośliny z progami Herbalism oraz poziom zagrożenia rosnący wraz z odległością od początku gry. Wszystkie rekordy są edytowalne w CubeForge i ładowane przez wspólną bazę danych Godota.

## Regiony zagrożenia

| Region | Odległość | Poziom świata | Zioło | Herbalism |
|---|---:|---:|---|---:|
| Trailhead Green | 0–31,99 m | 1–2 | Meadow Silverleaf | 1 |
| Amber Wilds | 32–63,99 m | 2–4 | Ember Bloom | 15 |
| Whispering Verge | 64–95,99 m | 4–6 | Moonleaf | 30 |
| Deepwild | od 96 m | 6–8 | Heartwood Bloom | 50 |

Poziom przeciwnika powstaje z poziomu regionu, ograniczonej korekty do poziomu gracza oraz autorskiego `level_min`/`level_max` stworzenia. Dlatego zwykły slime nie staje się bossem w Deepwild, ale patrol napotkany daleko od startu może być wyraźnie groźniejszy.

## Woda i pojemniki

`natural_spring` pojawia się deterministycznie w szczegółowych chunkach. `first_hearth_well` ma stałe położenie w chunku osady `(-3, 2)`. Oba źródła wymagają `pusta_fiolka, 1`, atomowo ją zużywają i zwracają `fiolka_wody, 1`.

Pustą fiolkę sprzedaje general merchant w First Hearth. W efekcie gracz korzysta z pełnej pętli:

1. kup Empty Flask;
2. znajdź studnię lub naturalne źródło;
3. przytrzymaj interakcję do zakończenia zbierania;
4. otrzymaj Water Flask;
5. wykorzystaj wodę w recepturze alchemicznej.

Brak pojemnika pokazuje konkretny komunikat z nazwą i wymaganą liczbą przedmiotu. Przerwana akcja niczego nie zużywa.

## Streaming i zapis

`CubeForgeStreamedWorldResources` nasłuchuje wyłącznie sygnałów szczegółowych chunków. Nie wykonuje pracy w `_process`. Po wyładowaniu chunka zachowuje tylko mały rekord stanu zasobu, a po powrocie odtwarza jego stabilne ID, pozycję, wyczerpanie i czas respawnu. Save v10 przechowuje payload w `world_state.regional_resources` i odrzuca stan z innego seedu świata.

Każdy zasób tworzy najwyżej trzy grupy MultiMesh. W typowej scenie 0.33 jest 12 regionalnych zasobów na 13 szczegółowych chunkach, 931 węzłów łącznie i brak dodatkowego per-frame pollingu streamera.

## Edycja w CubeForge

- **Regiony zagrożenia** — odległości, poziomy i ograniczona korekta do gracza.
- **Zasoby świata** — rozmieszczenie, wizual, regiony, profesja, próg umiejętności, wymagane przedmioty, zbiory, szansa spawnu i respawn.
- **Przedmioty** — Empty Flask, Ember Bloom, Moonleaf i Heartwood Bloom.
- **NPC osad** — oferta `first_hearth_general_merchant` zawiera Empty Flask.

Po zmianach wyeksportuj projekt do `godot/game/data/cubeforge_game_data.json` i uruchom test `world_resource_data_consistency_test.gd`.

## Pliki runtime

- `godot/game/scripts/world/danger_region_system.gd`;
- `godot/game/scripts/gathering/streamed_world_resources.gd`;
- `godot/game/scripts/gathering/gathering_resource_node.gd`;
- `godot/game/scripts/gathering/gathering_resource_visual.gd`;
- `godot/game/data/cubeforge_game_data.json`.
