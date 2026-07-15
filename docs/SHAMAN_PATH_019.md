# CubeForge 0.19 — Ścieżka Shamana

Wersja 0.19 dodaje drugą grywalną klasę i pierwszy kompletny test przełączania ścieżki postaci w działającym świecie. Shaman nie jest wariantem Warriora: ma oddzielny zasób klasowy, walkę kosturem, własny zestaw zdolności oraz dwie specjalizacje zmieniające trzeci slot paska.

## Uruchomienie i wybór klasy

Klawisz `C` otwiera modalne menu klasy. Świat jest w tym czasie zatrzymany, a kursor zwolniony. W menu można wybrać:

- `Shaman → Przywoływacz Duchów` (`shaman_spirit_caller`);
- `Shaman → Tkacz Burz` (`shaman_storm_weaver`);
- istniejącą ścieżkę Warriora, aby wrócić do poprzedniego stylu gry.

Zatwierdzenie aktualizuje `GameState`, zapisuje parę klasa–specjalizacja i rekonfiguruje działającego gracza bez przeładowywania świata. Zmieniają się statystyki z bazy, kontroler zdolności, pasek HUD oraz widoczna broń. Zamknięcie menu bez zatwierdzenia nie zmienia postaci.

W docelowej progresji specjalizacja ma odblokować się na poziomie 10. W prototypie 0.19 obie specjalizacje są dostępne od razu — jest to celowe ułatwienie testów, a nie ostateczna reguła rozwoju.

## Spirit i stamina

Shaman korzysta z dwóch niezależnych zasobów:

| Zasób | Rola | Zachowanie |
|---|---|---|
| `spirit` | koszt zaklęć Shamana | należy do `ShamanAbilities`, ma własne maksimum i regenerację |
| stamina | ruch fizyczny i unik | nadal należy do `Player`; rzucenie zaklęcia jej nie odejmuje |

HUD pokazuje Spirit w miejscu zasobu klasowego, ale fizyczna stamina nadal istnieje i obsługuje unik. Nie wolno ponownie scalać tych wartości ani przekazywać staminy jako kosztu do kontrolera Shamana.

W bieżącym balansie maksymalny Spirit wynosi 100. Przywoływacz Duchów regeneruje 6 punktów na sekundę, a Tkacz Burz 4. Wartości są prototypowe i powinny zostać poddane testom czasu walki przed rozbudową drzewek.

## Pasek zdolności

Sloty 1 i 2 są wspólne, natomiast slot 3 zależy od specjalizacji:

| Slot | Zdolność | Koszt / cooldown | Działanie |
|---|---|---|---|
| `1` | Pocisk ducha | 12 Spirit / 1,25 s | pojedynczy cel na dystans; deterministycznie wybiera najbliższy prawidłowy cel |
| `2` | Totem odnowy | 24 Spirit u Przywoływacza, 30 u Tkacza / 12 s | lekki impuls leczenia Shamana i sojuszników w zasięgu |
| `3`, Przywoływacz Duchów | Echo przodków | 24 Spirit / 7 s | leczy Shamana oraz do trzech najbliższych sojuszników, łącznie maksymalnie cztery cele |
| `3`, Tkacz Burz | Łańcuch błyskawic | 24 Spirit / 7 s | przeskakuje deterministycznie po maksymalnie czterech celach, stopniowo tracąc obrażenia |

Snapshot HUD zawiera dokładnie trzy aktywne wpisy. Nie pokazuje nieaktywnej zdolności drugiej specjalizacji. Próba wywołania obcej sygnatury jest odrzucana jako `inactive_specialization_ability`, więc blokada nie zależy wyłącznie od UI.

## Kostur i biegłość

Shaman rozpoczyna z `kostur_poczatkujacego`. Proceduralny voxelowy kostur zastępuje wizual miecza po przełączeniu klasy. Zwykły atak kosturem:

- wyszukuje stabilny cel przed graczem w zasięgu 8,5 jednostki;
- zadaje lżejsze obrażenia dystansowe;
- odtwarza krótki ruch kostura i pocisk ducha;
- po udanym trafieniu rozwija biegłość `kostury`.

Udane ofensywne zaklęcia również rozwijają biegłość zależnie od liczby trafionych celów. Leczenie nie nabija biegłości broni. Stan `kostury` jest zapisany obok istniejącej biegłości `miecze`, dzięki czemu zmiana klasy nie usuwa wcześniejszego postępu.

## Lekkie VFX

Efekty 0.19 są zbudowane z krótkotrwałych, prostych meshy zgodnych z rendererem Compatibility:

- turkusowa kula Pocisku ducha;
- mały voxelowy Totem odnowy i rozszerzający się pierścień;
- zielone impulsy Echa przodków;
- odcinki Łańcucha błyskawic prowadzone przez uporządkowane pozycje trafień.

Kontroler zwraca `target_positions` razem z wynikiem zdolności. Warstwa wizualna nie wyszukuje ponownie celów i nie wpływa na obrażenia ani leczenie. Efekty są automatycznie zwalniane i nie używają ciężkich systemów cząsteczek.

## API

Najważniejszy moduł to `godot/game/scripts/shaman_abilities.gd`. Jest niezależny od `Player` i może być testowany headless.

- `try_use(ability_id, context)` — waliduje aktywną specjalizację, Spirit, cooldown i cele, wykonuje efekt oraz zwraca wynik;
- `set_specialization(id)` — przyjmuje wyłącznie `shaman_spirit_caller` albo `shaman_storm_weaver`;
- `get_ability_order()` — zwraca trzy ID aktywnego paska;
- `get_ability_for_slot(slot)` — mapuje sloty 1–3, a dla indeksu spoza zakresu zwraca pusty tekst;
- `get_ability_definition(id)` — zwraca kopię definicji po modyfikatorach specjalizacji;
- `get_ui_snapshot()` — ujawnia `class_id`, nazwę i bieżący/maksymalny zasób, aktywne trzy zdolności oraz specjalizację;
- `advance_time(delta)` — deterministycznie zmniejsza cooldowny i regeneruje Spirit;
- `set_resource`, `restore_resource`, `reset_runtime_state` — kontrolowane operacje testowe i integracyjne.

Kontekst ofensywny może przekazać `source`, `target`, `targets` i bazowe `damage`. Leczenie używa `source`, `allies` i bazowego `healing`. Wynik zawiera między innymi koszt, pozostały Spirit, liczbę celów, sumę efektu, `target_order` i `target_positions` dla VFX.

## Testy i QA

Wersja 0.19 przeszła 20 zestawów testów, w tym:

- test kontrolera Shamana obejmujący obie specjalizacje, dynamiczne sloty, koszty, cooldowny, regenerację, deterministyczną kolejność celów i dane VFX;
- testy stanu i migracji zapisu klasy;
- test modalnego menu klasy;
- integrację menu → `GameState` → działający `Player`;
- runtime kostura, biegłości, Spirit i obu zestawów slotów;
- smoke oraz test wizualny okna klasy, modelu i HUD;
- soak oraz benchmark na rzeczywistym GPU.

Fakty QA dla wydania:

- 20 zestawów — zaliczone;
- soak — 419 węzłów przy limicie 450;
- Intel UHD 620, OpenGL Compatibility — średnio 59,5 FPS, minimum 57 FPS;
- benchmark — 419 węzłów i 360 klatek pomiaru.

## Ograniczenia prototypu

- specjalizacje są dostępne od poziomu 1 zamiast docelowego poziomu 10;
- w bieżącej scenie gracz nie ma jeszcze drużyny ani przywołanego ducha, więc integracja runtime przekazuje do leczenia głównie samego Shamana; kontroler obsługuje już wielu sojuszników;
- Totem jest krótkim impulsem i wizualnym znacznikiem, nie trwałym obiektem świata z własnym HP;
- VFX nie mają jeszcze dźwięku, animacji szkieletowych, kolizji pocisku ani wariantów zależnych od wyposażenia;
- kostur jest lekkim modelem proceduralnym; docelowo powinien korzystać z assetu opublikowanego przez CubeForge i socketu dłoni;
- nie ma jeszcze pełnych drzewek talentów, rotacji endgame, przerwań czarów ani balansu PvP.

Następna iteracja powinna przetestować Shamana w walce z większą grupą przeciwników i pierwszym bossem, a następnie dodać trwały totem albo pierwszego sojusznika, aby leczenie obszarowe miało pełną rolę w rozgrywce.
