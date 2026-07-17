# Workflow twórcy CubeForge i Mythbounds

Ten dokument opisuje stan faktycznie obecny w repozytorium 0.27 i na bieżącym stanowisku Windows. Nazwy przycisków pochodzą z aktualnych plików `index.html` oraz `tools/model-editor/index.html`. Komendy Godota i synchronizacji zostały uruchomione z katalogu repozytorium 14 lipca 2026.

Jeżeli chcesz po prostu zacząć tworzyć pierwszy asset, przejdź najpierw do [README twórcy](../README_TWORCY.md). Pełny opis projektu znajduje się w [README](../README.md), a pozostałe dokumenty w [indeksie dokumentacji](INDEX.md).

## Najważniejsze rozróżnienie

- **CubeForge** jest aplikacją do edycji danych i modeli.
- **Mythbounds** jest grą uruchamianą w Godot 4.7.
- Projekt roboczy CubeForge zapisuje się automatycznie w pamięci lokalnej aplikacji, ale dopiero ręczny eksport JSON tworzy przenośny plik.
- Godot czyta dane z `godot/game/data/cubeforge_game_data.json`. Samo opublikowanie modelu w Modelerze nie zmienia tego pliku.

Aktualne repozytorium znajduje się w:

```text
C:\Users\Lenovo\Documents\Codex\2026-07-12\c\outputs\CubeForge
```

Skróty w `C:\Users\Lenovo\Desktop\CubeForge` wskazują na osobny checkout `C:\Users\Lenovo\Desktop\CubeForge\Projekt`. Nie używaj ich do sprawdzania niezapisanych zmian z repozytorium w `Documents\Codex`. Dla bieżącej pracy programistycznej używaj komend poniżej z katalogu aktualnego repo.

## Uruchamianie CubeForge

### Gotowa aplikacja desktopowa

Zweryfikowany build aplikacji 0.27 na Pulpicie:

```text
C:\Users\Lenovo\Desktop\CubeForge\CubeForge.exe
```

Ten sam aktualny build znajduje się w repozytorium jako:

```text
work-desktop\dist\CubeForge\CubeForge-win_x64.exe
```

Build używa Neutralinojs, WebView2 i stałego portu `59321`. Uruchamiaj tylko jedną instancję. Stały port zachowuje to samo pochodzenie pamięci lokalnej między uruchomieniami.

Plik `C:\Users\Lenovo\Documents\Codex\2026-07-12\c\outputs\CubeForge.exe` jest starszym binarium o innym rozmiarze niż zweryfikowany build desktopowy i nie jest zalecanym źródłem do weryfikacji bieżącego interfejsu.

### Uruchomienie źródłowe i ponowny build

Awaryjnie można otworzyć `index.html` bez serwera w Edge lub Chrome. Jest to jednak inne pochodzenie pamięci lokalnej niż aplikacja desktopowa, więc nie należy zakładać, że zobaczy ten sam autozapis.

Aktualny desktop build tworzy:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\build_desktop.ps1
```

Wynik trafia do `work-desktop/dist`. Na tym komputerze jawne `-ExecutionPolicy Bypass` jest potrzebne, ponieważ bez niego lokalne skrypty PowerShell są blokowane.

## Uruchamianie Mythbounds z aktualnego repo

Zacznij w katalogu głównym repozytorium.

Uruchomienie gry:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_game.ps1
```

Otwarcie projektu w edytorze Godot:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_game.ps1 -Editor
```

Skrypt używa zweryfikowanego silnika:

```text
C:\Users\Lenovo\Desktop\CubeForge\01_NARZEDZIA\Godot\Godot_v4.7-stable_win64.exe
```

i projektu `godot/game`, którego scena startowa to `res://scenes/main.tscn`. Projekt działa przez renderer Compatibility.

## Co jest zapisywane i gdzie

| Operacja | Rezultat | Gdzie trafia |
|---|---|---|
| Zwykła edycja danych w CubeForge | autozapis całego projektu | pamięć lokalna pod kluczem `kostka-forge-project` |
| Zwykła edycja modelu | autozapis modelera | pamięć lokalna pod kluczem `kostka-studio-autosave` |
| **Historia → Zapisz migawkę teraz** | lokalna migawka projektu | pamięć lokalna aplikacji; przechowywane są maksymalnie trzy migawki |
| **Historia → Eksportuj bieżący projekt** | `cubeforge_backup.json` | domyślny folder pobierania Windows/WebView2 |
| **Zapisz JSON** w Modelerze | `<id>.cubeforge.json` | domyślny folder pobierania; edytowalne źródło pojedynczego modelu |
| **Eksportuj OBJ + MTL** | `<id>.obj` i `<id>.mtl` | dwa osobne pobrania do domyślnego folderu pobierania |
| **Dodaj do biblioteki…** | osadzony model, miniatura i `cubeforge://models/<id>` | bieżący projekt w pamięci lokalnej; nie powstaje plik na dysku |
| **Eksport do Godota** | `cubeforge_game_data.json` | domyślny folder pobierania |
| `sync_game_data.ps1` | kopia zweryfikowanego eksportu | `godot/game/data/cubeforge_game_data.json` |

Autozapis i lokalna historia nie zastępują eksportu. Przed publikacją większego modelu, importem, scaleniem albo zmianą ID pobierz kopię projektu i plik `.cubeforge.json` modelu.

## Publikowanie modelu drzewa

1. W CubeForge kliknij **Asset Studio**, następnie **＋ Nowy model**. Możesz też użyć górnego przycisku **Edytor modeli**.
2. W sekcji **Szybki start** kliknij **Drzewo** albo zacznij od pustego modelu.
3. Dla typowego drzewa wybierz profil **Przyroda · 48×48×96**. Większe profile wymagają późniejszego benchmarku.
4. Ustaw poprawny **Rozmiar voxela w Godot**, zanim zaczniesz produkcyjne warianty.
5. W sekcji **Dodaj model do gry** wpisz nazwę, stabilne ID, na przykład `drzewo_bursztynowe_01`, i wybierz kategorię **Drzewo**.
6. Kliknij **＋ Dodaj do biblioteki świata**. Dla kategorii środowiska tekst przycisku zmienia się automatycznie.
7. Kliknij **← CubeForge**, otwórz **Asset Studio** i odfiltruj kategorię `tree`. Karta powinna pokazywać nazwę, ID, miniaturę i liczbę voxeli.
8. Kliknij kartę assetu. Jeżeli model nie ma użycia, przejdź do **Biomy**, wybierz biom i wpisz w polu **Modele roślin** `cubeforge://models/drzewo_bursztynowe_01`.
9. W Modelerze kliknij również **Zapisz JSON**. **Eksportuj OBJ + MTL** wykonaj, jeżeli asset ma być używany jako zewnętrzny plik Godota lub archiwum wymienne.
10. Przejdź do synchronizacji danych opisanej niżej.

Publikacja drzewa dodaje je do `assets.models`, ale nie tworzy sztucznego przedmiotu. Kategorie `tree`, `rock`, `cloud`, `plant`, `building`, `terrain` i `effect` działają w ten sam sposób.

### Runtime drzew od 0.32

Purriańska Łąka odczytuje referencję `biomes.tree_models`, pobiera osadzony asset przez `KostkaDB.get_model_asset()` i buduje mesh przez `KostkaDB.build_voxel_mesh()`. Gotowy mesh jest współdzielony przez MultiMesh, a instancje otrzymują losowy obrót i skalę 1,35–1,70. Jeśli referencja jest błędna, generator zachowuje prosty proceduralny fallback.

Importer `scripts/import_model_asset.mjs` potrafi odzyskać model również z autosave Modelera, dopisać go do `assets.models`, powiązać z biomem i przygotować `greedy_quads`. Dla normalnej pracy nadal preferuj publikację w CubeForge oraz pełny **Eksport do Godota**; importer jest narzędziem naprawczym i integracyjnym.

## Co robią pozostałe kategorie publikacji

- **Broń, Pancerz, Mikstura, Materiał, Narzędzie, Zwykły przedmiot** — model trafia do `assets.models`, a rekord o tym samym ID jest tworzony lub aktualizowany w `data.items`. Pole modelu otrzymuje `cubeforge://models/<id>`.
- **Postać / element wyglądu** — model trafia do `assets.models` oraz odpowiedniego slotu `assets.character_parts`. Ciało używa rasy, wariantu i body type; twarz i fryzura używają numeru 1–20. Kompletny model może utworzyć lub zaktualizować `character_looks`.
- **Kategorie środowiska i świata** — trafiają wyłącznie do `assets.models`; rekord przedmiotu nie powstaje.

Godot potrafi budować osadzony mesh przez `KostkaDB.build_voxel_mesh()`. Istnieją też `create_item_model()` i `create_character_look_model()`. Gracz automatycznie szuka opublikowanego kompletnego modelu Purrianina, szczególnie assetu `purrianin_baza`; inne typy assetów nadal potrzebują miejsca w runtime, które wywoła odpowiednie API.

## Eksport i synchronizacja danych do Godota

1. Wróć do CubeForge przyciskiem **← CubeForge**.
2. Otwórz **Walidacja** i usuń błędy. Eksport mimo błędów nie jest poprawnym workflow produkcyjnym.
3. Opcjonalnie wybierz **Historia → Zapisz migawkę teraz** oraz **Eksportuj bieżący projekt**.
4. Kliknij **Eksport do Godota**. Powstanie `cubeforge_game_data.json` w folderze pobierania.
5. Z katalogu repo uruchom:

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\sync_game_data.ps1 -Source "$env:USERPROFILE\Downloads\cubeforge_game_data.json"
   ```

   Bez parametru `-Source` skrypt otwiera okno wyboru pliku.
6. Skrypt sprawdza poprawność JSON i wymaga `format: kostka-forge-project`, po czym aktualizuje `godot/game/data/cubeforge_game_data.json`.
7. Uruchom test smoke, potem Mythbounds.

Loader Godota czyta ten eksport z `res://data/cubeforge_game_data.json`.

### Zewnętrzne OBJ i MTL

W repozytorium nie ma obecnie katalogu `godot/game/models`. Jeżeli wybierasz zewnętrzny OBJ zamiast osadzonego `cubeforge://`, utwórz katalog pod `godot/game`, skopiuj obok siebie OBJ oraz MTL i użyj ścieżki względem `res://`, na przykład:

```text
godot/game/models/environment/drzewo_bursztynowe_01.obj
godot/game/models/environment/drzewo_bursztynowe_01.mtl
```

W danych ścieżka odpowiada wtedy `models/environment/drzewo_bursztynowe_01.obj`. Sam eksport OBJ + MTL nie kopiuje plików do projektu Godota.

## Import i scalanie między projektami

Przycisk **Import / scalanie** obsługuje cztery tryby:

- **Zastąp cały projekt**;
- **Tylko modele**;
- **Scal — zachowaj obecne**;
- **Scal — nadpisz konfliktujące**.

Przed operacją CubeForge pokazuje liczbę danych, modeli i konfliktów ID oraz tworzy lokalną migawkę. Tryb **Tylko modele** nie przenosi automatycznie rekordów przedmiotów ani powiązań biomu.

## Faktycznie dostępne komendy testowe

Repozytorium ma wspólny runner `scripts/test_game.ps1` oraz wygodny wrapper `scripts/test_game.cmd`. Nie ma polecenia `npm test`; testy runtime są skryptami Godota.

Najprostsze uruchomienie z Eksploratora lub terminala:

```powershell
.\scripts\test_game.cmd Quick
```

Wrapper `.cmd` ustawia domyślnie `Quick`, przekazuje wybrany tryb do PowerShell z `ExecutionPolicy Bypass` i zatrzymuje okno przez `pause`. Do automatyzacji lepszy jest bezpośredni runner bez pauzy:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\test_game.ps1 -Mode Quick
```

Dostępne tryby:

| Tryb | Liczba | Co uruchamia | Kiedy używać |
|---|---:|---|---|
| `Quick` | 8 | smoke, integrację campingu, system i stan spotkań podczas odpoczynku, spójność danych, integrację gry, patrol oraz zegar świata | po małej zmianie albo synchronizacji danych |
| `Full` | 53 | wszystkie testy poza nazwami zawierającymi `visual`, `benchmark` lub `soak` | przed przekazaniem zmiany lub commitem |
| `Visual` | 9 | testy z `visual` w nazwie, bez `--headless` | ręczna kontrola okien, układu i modeli, w tym nocnego patrolu |
| `Benchmark` | 5 | testy z `benchmark` albo `soak` w nazwie | kontrola budżetu i stabilności; obecny runner uruchamia je headless |
| `All` | 67 | kolejno `Full`, `Visual` i `Benchmark` | pełna bramka wydania; `Quick` nie jest powtarzany, bo jest częścią `Full` |

Przykłady:

```powershell
.\scripts\test_game.cmd Full
.\scripts\test_game.cmd Visual
.\scripts\test_game.cmd Benchmark
.\scripts\test_game.cmd All
```

Każdy zestaw wypisuje wynik `zaliczone/wszystkie`, zbiera nazwy nieudanych testów i zwraca kod wyjścia `1`, jeżeli cokolwiek nie przeszło.

Godot ma osobne skrypty testowe typu `SceneTree`. Lista aktualnych testów:

```powershell
Get-ChildItem .\godot\game\tests -Filter *.gd -File | Sort-Object Name
```

W chwili audytu katalog zawierał 67 skryptów. Dodatkowy test proceduralnego Purrianina znajduje się pod `godot/game/scripts/purrian_avatar_test.gd`; nie wchodzi on do automatycznej macierzy `test_game.ps1`, ponieważ leży poza katalogiem `tests`.

Ustawienie wygodnej zmiennej:

```powershell
$Godot = 'C:\Users\Lenovo\Desktop\CubeForge\01_NARZEDZIA\Godot\Godot_v4.7-stable_win64_console.exe'
```

Podstawowa bramka po synchronizacji danych to teraz cały tryb Quick:

```powershell
.\scripts\test_game.cmd Quick
```

Pojedynczy smoke nadal można uruchomić bezpośrednio:

```powershell
& $Godot --headless --path .\godot\game --script res://tests/smoke_test.gd
```

Komenda została zweryfikowana i kończy się komunikatem `CUBEFORGE_SMOKE_OK`.

Test proceduralnego modelu Purrianina:

```powershell
& $Godot --headless --path .\godot\game --script res://scripts/purrian_avatar_test.gd
```

Kończy się komunikatem `PURRIAN_AVATAR_TEST_OK`. Nie dowodzi jednak, że dowolny nowy opublikowany asset jest widoczny w świecie.

Przykładowe istniejące testy istotne dla danych, świata i modeli:

```powershell
& $Godot --headless --path .\godot\game --script res://tests/chunk_world_test.gd
& $Godot --headless --path .\godot\game --script res://tests/terrain_streaming_test.gd
& $Godot --headless --path .\godot\game --script res://tests/streamed_loose_resources_test.gd
& $Godot --headless --path .\godot\game --script res://tests/streamed_loose_resources_state_test.gd
& $Godot --headless --path .\godot\game --script res://tests/stone_beetle_material_test.gd
& $Godot --headless --path .\godot\game --script res://tests/purrian_village_builder_test.gd
```

Bezpośredni test z nazwą `visual` uruchamiaj bez `--headless`, na przykład:

```powershell
& 'C:\Users\Lenovo\Desktop\CubeForge\01_NARZEDZIA\Godot\Godot_v4.7-stable_win64.exe' --path .\godot\game --script res://tests/village_visual_test.gd
```

Runner `Benchmark` używa obecnie `--headless`, więc automatycznie sprawdza budżety i stabilność, ale nie zastępuje ręcznego pomiaru GPU. Prawdziwy benchmark graficzny uruchom bez `--headless` przez zwykłe binarium Godota.

Nowy asset środowiska nie ma obecnie dedykowanego automatycznego testu publikacji do świata. Jeżeli ma pojawić się w biomie, Definition of Done wymaga dodania testu jego konkretnego konsumenta runtime oraz ręcznego sprawdzenia wizualnego.

## Kiedy uzupełniać CubeForge, a kiedy dokumentację

### Uzupełniaj CubeForge, gdy zmiana jest danymi gry

Dotyczy to między innymi:

- nowego modelu i jego kategorii;
- rasy, wyglądu postaci, klasy, specjalizacji, traitu lub umiejętności;
- przedmiotu, receptury, lootu, stworzenia, biomu albo questa;
- statystyk, kosztów, czasów użycia i relacji między rekordami;
- stabilnego ID używanego przez Godota.

CubeForge i wyeksportowany JSON są źródłem prawdy dla takich wartości. Nie wpisuj wartości runtime wyłącznie do dokumentacji albo trackera.

### Uzupełniaj dokumentację, gdy zmienia się kontrakt lub sposób pracy

Dokumentację aktualizuj, gdy:

- powstaje nowa kategoria, format pola albo konwencja ID;
- zmieniają się osie, pivot, skala, budżet voxeli lub sposób publikacji;
- asset wymaga nowego API albo nowego buildera Godota;
- zmienia się rzeczywisty workflow eksportu, synchronizacji lub testów;
- zapada trwała decyzja architektoniczna;
- ukończenie assetu zmienia status etapu produkcyjnego.

Nie aktualizuj dokumentacji po każdym przemalowanym voxelu. Najpierw doprowadź asset i jego integrację do działającego stanu, potem opisz sprawdzony rezultat. Tracker może śledzić status pracy, ale nie zastępuje danych CubeForge ani testu w Godot.

## Definition of Done pojedynczego assetu

Asset można oznaczyć jako ukończony dopiero po przejściu odpowiednich punktów:

- [ ] Ma stabilne, unikalne ID zgodne z `^[a-z0-9_]+$`.
- [ ] Wybrano właściwą kategorię publikacji.
- [ ] Skala voxela, osie i pivot pasują do rodzaju assetu oraz jego przyszłych wariantów.
- [ ] Model mieści się w uzgodnionym budżecie; większe profile zostały zmierzone w Godot.
- [ ] Ukryte i zablokowane warstwy są świadomie ustawione, a podgląd 3D nie pokazuje dziur ani przypadkowych voxeli.
- [ ] Pobrano edytowalną kopię `<id>.cubeforge.json`.
- [ ] Model został opublikowany i ma kartę z miniaturą w **Asset Studio**.
- [ ] Asset ma właściwe użycie w danych: przedmiot, część postaci, stworzenie, biom albo inny rekord. Brak użycia jest świadomą decyzją.
- [ ] Dla kategorii środowiska potwierdzono, czy istnieje konsument runtime. Sam wpis w `assets.models` nie oznacza widoczności w świecie.
- [ ] Projekt CubeForge przechodzi **Walidację** bez nowych błędów.
- [ ] Pobrano kopię całego projektu i wykonano **Eksport do Godota**.
- [ ] `sync_game_data.ps1` zakończył się sukcesem i zaktualizował właściwy checkout.
- [ ] `test_game.cmd Quick` przechodzi po synchronizacji.
- [ ] `test_game.cmd Full` przechodzi przed uznaniem większej integracji za ukończoną.
- [ ] Asset został obejrzany w działającym Mythbounds przy docelowej skali, oświetleniu i kamerze.
- [ ] Jeżeli asset wpływa na świat, kolizję, animację lub wyposażenie, przechodzi dedykowany test tego systemu.
- [ ] Jeżeli używany jest OBJ, odpowiadający MTL leży obok niego w projekcie Godota i import nie zgłasza błędów.
- [ ] Dokumentację lub decyzję zaktualizowano tylko wtedy, gdy asset zmienił kontrakt, pipeline albo status etapu.
- [ ] W podsumowaniu pracy zapisano ID assetu, kategorię, powiązany rekord, wykonane testy i znane ograniczenia.

Najkrótsza poprawna pętla to: **model → publikacja → powiązanie w danych → walidacja → eksport → synchronizacja → test Godota → kontrola wizualna**.
