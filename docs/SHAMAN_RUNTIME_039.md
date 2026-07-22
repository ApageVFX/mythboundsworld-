# Mythbounds — Shaman Runtime 0.39

## Co jest grywalne

Shaman działa na tej samej prostej pętli co Warrior, lecz używa osobnego zasobu `Spirit`:

1. `LMB — Spirit Strike` wykonuje podstawowy atak aktualnej broni. Potwierdzone trafienie daje 10 Spirit; pudło nie daje zasobu.
2. Przytrzymanie i puszczenie `RMB — Totemic Burst` zużywa 25–100 Spirit i skaluje szeroką falę obrażeń.
3. Klawisze `1–4` uruchamiają cztery przypisane zdolności. Specjalizacja zna sześć zdolności, więc późniejszy ekran talentów/loadoutu może wymieniać dwie rezerwowe.
4. `Shift`, `Space`, `MMB` i `Ctrl` nadal używają fizycznej staminy ruchu. Rzucanie czarów nie odbiera staminy.

## Spirit Shaman

Domyślny pasek: `Spirit Bolt`, `Renewal Totem`, `Ancestral Wave`, `Wolf Claws`.

- `Spirit Bolt` wybiera najbliższy poprawny cel, kosztuje 20 Spirit i po trafieniu zwraca 10.
- `Renewal Totem` nie leczy natychmiast. Po 3 sekundach wykonuje duży pierwszy puls, a później słabsze pulsy. LMB skraca oczekiwanie najstarszego totemu.
- `Ancestral Wave` rani cele z przodu i lekko leczy pobliskich sojuszników.
- `Wolf Claws` czasowo przyspiesza i wzmacnia Spirit Strike.
- `Spirit Link` łączy z jednym sojusznikiem i przekazuje mu część leczenia.
- `Ancestor Stampede` wydaje pełny pasek i wysyła trzy fale duchów w linii.

## Elementalist

Domyślny pasek: `Fire Totem`, `Chain Lightning`, `Tidal Wave`, `Stone Spikes`.

- `Fire Totem` okresowo strzela do najbliższego celu i nakłada lekki znacznik podpalenia.
- `Chain Lightning` przeskakuje maksymalnie przez cztery cele.
- `Tidal Wave` zadaje obrażenia w linii, odpycha lekkie cele i nakłada `Wet`.
- `Stone Spikes` tworzy czytelną linię kolców i stagger.
- `Storm Step` wykonuje ograniczony doskok o 4 metry i zostawia wyładowanie.
- `Elemental Convergence` wydaje pełny pasek i uruchamia sekwencję ogień → woda → błyskawica.

`Wet + Lightning` daje mnożnik obrażeń ×1,25. Statusy są obecnie lekkimi znacznikami runtime, aby nie tworzyć kosztownej symulacji żywiołów.

## Totemy i wydajność

Totemy są ograniczonymi wpisami kontrolera, a nie osobnym ciężkim procesem dla każdego obiektu. Bazowy runtime dopuszcza jeden totem tego samego typu; kolejne limity zostaną odblokowane talentami. Ten kontrakt chroni Intel UHD 620 przed nieograniczonym tworzeniem węzłów i nadal pozwala później rozwijać zabawne buildy wielototemowe.

## Testy 0.39

- `shaman_abilities_test.gd`: 59/59;
- `player_class_runtime_test.gd`: 45/45;
- pełna regresja headless: 66/66 zestawów;
- `shaman_visual_test.gd`: zielony na Intel UHD 620 / OpenGL Compatibility.

Runner `scripts/test_game.ps1` używa izolowanego AppData i `--disable-crash-handler`. Automatyczne testy nie powinny już otwierać systemowego okna awarii Godota.

## Świadome ograniczenia

- ekran ręcznego przypisywania 4 z 6 zdolności i właściwe drzewko talentów pozostają do wykonania;
- podnoszenie `Downed` oraz talent resurrection wymagają wspólnego systemu śmierci drużyny;
- host-authoritative walka, statusy i totemy nie są jeszcze replikowane do klienta co-op;
- VFX są lekkie i funkcjonalne; finalne animacje z CubeForge Animation Studio pozostają pracą zawartości.
