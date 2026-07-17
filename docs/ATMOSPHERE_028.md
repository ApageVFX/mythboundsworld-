# Atmosfera świata 0.28

## Zakres

`MythboundsAtmosphere` tworzy jeden lekki `Environment` dla otwartego świata, wiosek, obozów i Zapomnianego Gaju. Nie korzysta z dużej cubemapy ani zewnętrznych tekstur: niebo generuje `ProceduralSkyMaterial`, a dalszy teren jest wygaszany standardową mgłą Godota.

## Pory dnia

WorldClock przekazuje aktualną minutę i fazę. System płynnie dobiera:

- kolor górnej części nieba;
- horyzont i dolną część skyboxa;
- kolor oraz gęstość mgły;
- energię tła i światła otoczenia.

Świt i zmierzch dodają ciepły pas przy horyzoncie. Noc ma chłodny granat, gęstszą mgłę i niższą energię tła, ale obiekty pozostają czytelne przy ognisku oraz światłach walki.

## Profil Zapomnianego Gaju

W odległości 28 metrów od centrum dungeonu zaczyna się płynny blend. Wewnętrzne 14 metrów otrzymuje pełny profil: stalowy horyzont, ciemniejsze niebo, gęstszą mgłę i słabsze światło otoczenia. Nie powstaje drugi `WorldEnvironment`, więc przejście nie miga i nie zwiększa liczby węzłów.

## Budżet UHD 620

- sky radiance: 128;
- odbicia środowiska: wyłączone;
- jedna instancja Environment;
- brak tekstur skyboxa;
- brak mgły wolumetrycznej;
- kamera TPP: `far=90`;
- jedna prosta kontrola odległości gracza od dungeonu na klatkę.

Mgła standardowa działa w rendererze Compatibility. Jest celowo subtelna za dnia i mocniejsza nocą, dzięki czemu ukrywa granice pięciu aktywnych chunków bez kosztownej rozbudowy zasięgu streamingu.

## Testowanie

```powershell
& 'C:\Users\Lenovo\Desktop\CubeForge\01_NARZEDZIA\Godot\Godot_v4.7-stable_win64_console.exe' --headless --path .\godot\game --script res://tests/atmosphere_system_test.gd
.\scripts\test_game.cmd Visual
.\scripts\test_game.cmd Benchmark
```

Test jednostkowy ma 10 kontroli. Weryfikacja wizualna obejmuje dzień w obozie, nocny patrol, First Hearth i aktywny dungeon.
