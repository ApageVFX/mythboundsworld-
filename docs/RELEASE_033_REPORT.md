# Mythbounds 0.33 — Living Regions

## Wynik

Mythbounds ma teraz data-driven pierścienie zagrożenia, cztery regionalne tiery roślin oraz studnie i naturalne źródła napełniające kupowany pojemnik. System działa na tym samym streamingu szczegółowych chunków co luźny kamień, drewno, wioska i autorskie drzewa.

![Living Regions 0.33](../screenshots/0.33/mythbounds_living_regions_033.png)

## Zawartość

- cztery ciągłe regiony od Trailhead Green do Deepwild;
- cztery rośliny wymagające Herbalism 1, 15, 30 i 50;
- naturalne źródła streamowane według seedu;
- stała studnia First Hearth w chunku `(-3, 2)`;
- Empty Flask w ofercie general merchanta;
- atomowe napełnianie Empty Flask → Water Flask;
- save v10 z `regional_resources`;
- regionalne skalowanie slime’ów, Stone Beetles i patroli;
- nowe zakładki CubeForge: Regiony zagrożenia i Zasoby świata;
- nowy arkusz `Living Regions 0.33` w trackerze.

## Wydajność

- 12 aktywnych zasobów regionalnych na 13 szczegółowych chunkach w scenie bazowej;
- najwyżej 2 zasoby regionalne na szczegółowy chunk;
- najwyżej 3 MultiMesh draw groups na zasób;
- streamer bez `_process` i bez odpytywania świata co klatkę;
- 931 węzłów w scenie bazowej;
- około 140,8 kl./s w dedykowanej pętli benchmarkowej;
- pełny benchmark świata: średnio 125,2 FPS, minimum 43 FPS na Intel UHD 620.

## QA

- Full: 61/61 po aktualizacji kontraktów save v10 i regionalnego skalowania;
- Visual: 12/12 na Intel UHD Graphics 620;
- Benchmark/Soak: 6/6;
- dedykowane testy: danger regions, spójność danych, streaming, pojemniki, zapis i offline respawn;
- brak błędów formuł w trackerze Excel po eksporcie.

## Następny krok

Etap 6A ma już wodę, regionalne rośliny i pierścienie zagrożenia. Najbardziej wartościowym kolejnym wycinkiem jest pełniejszy kontroler taktyczny trzyosobowych patroli: role, wspólny cel, odwrót, dobór abilities klas i czytelne sygnały walki grupowej. Dopiero potem warto rozpocząć drugi dungeon lub trzecią grywalną klasę.
