# CubeForge 0.17 — Szlak Rzemieślników

Wersja 0.17 łączy rozwój świata z pierwszą grywalną warstwą profesji. Nadal jest to lekki wycinek produkcyjny, ale gracz może już poruszać się po nierównym terenie, znajdować zasoby, zbierać je i rozwijać umiejętności niezależne od klasy.

## Teren

- wysokość jest generowana przez `FastNoiseLite` w globalnych współrzędnych;
- chunk 16×16 ma 8×8 komórek terenu, a wysokości zmieniają się krokami po 0,5 m;
- zakres pierwszego biomu wynosi od -0,5 do 1,0 m;
- strefa obozu o promieniu 7,5 m pozostaje płaska;
- sąsiednie chunki korzystają z tych samych próbek na granicy;
- każdy chunk ma jeden `ArrayMesh` i jedną kolizję trimesh;
- pionowe ścianki domykają różnice wysokości;
- dekoracje są ustawiane na lokalnej wysokości gruntu.

## Profesje dla wszystkich klas

System obejmuje:

- Górnictwo;
- Zielarstwo;
- Wędkarstwo;
- Pierwszą pomoc;
- Alchemię;
- Kowalstwo.

Każda profesja ma poziom 1–100, osobne XP, krzywą kosztu kolejnego poziomu, progi akcji i receptur oraz sygnały awansu. Skill check bierze pod uwagę wymagany poziom, bazową szansę i różnicę poziomów. Crafting najpierw sprawdza cały koszt partii, a dopiero potem transakcyjnie odejmuje składniki i dodaje wynik.

## Zasoby świata

Pierwsza scena zawiera cztery lekkie modele MultiMesh:

| Zasób | Profesja | Łup | Czas |
|---|---|---|---:|
| Żyła złota | Górnictwo | ruda złota | 2,4 s |
| Srebrnik łąkowy | Zielarstwo | 1–3 zioła | 1,35 s |
| Młode drzewo | Zielarstwo/zbieractwo | 2–4 gałęzie | 2,0 s |
| Spokojne łowisko | Wędkarstwo | 1–2 małe ryby | 3,5 s |

Naciśnięcie `E` rozpoczyna zbieranie najbliższego zasobu w zasięgu. Odejście przerywa akcję. Po ukończeniu łup trafia do wspólnego plecaka, profesja otrzymuje XP, a model znika do czasu respawnu.

## Zapis v3

Save przechowuje:

- wersjonowany stan wszystkich profesji;
- zgodnościowy słownik poziomów dla HUD-u i wymagań zasobów;
- stan każdego zasobu: stabilne ID, typ, pozycję, wyczerpanie, pozostały respawn i liczbę zebrań;
- dotychczasowe dane postaci, questów i odkrytych miejsc.

Import sanitizuje poziomy, XP, identyfikatory i czasy. Stare zapisy bez nowych pól startują z poziomem 1 we wszystkich profesjach.

## Budżet i testy

- teren: `CUBEFORGE_TERRAIN_STREAMING_OK`, 33 307 kontroli;
- profesje: `CUBEFORGE_PROFESSION_SYSTEM_OK`, 34 kontrole;
- zasoby: `CUBEFORGE_GATHERING_RESOURCE_OK`, 51 kontroli;
- pełny smoke integruje teren, 6 profesji, 4 zasoby, łup, XP i zapis;
- soak: 310 węzłów przy limicie 450;
- benchmark Intel UHD 620: średnio/minimum 60 FPS, 360 klatek.

## Następne kroki

Kolejna iteracja powinna dodać ekran receptur w grze, stacje rzemieślnicze, prostą animację narzędzia, zapis czasu offline oraz przypisywanie punktów zainteresowania i zasobów do danych konkretnego chunka.
