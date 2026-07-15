# Adventure Menu i angielski interfejs 0.24

## Cel

Mythbounds otrzymało lekkie, autorskie menu przygody inspirowane czytelnością klasycznych voxelowych RPG. Nie kopiuje układu, ikon ani assetów istniejącej gry. Gameplay i jego UI są angielskie; polskie narzędzia CubeForge pozostają interfejsem autorskim.

## Obsługa

- `P` otwiera menu na stronie **Professions**;
- `Esc` lub ponowne `P` zamyka menu;
- **Character** pokazuje klasę, specjalizację, poziom, XP, złoto i aktywne statystyki;
- **Equipment** przekazuje sterowanie do istniejącego pełnego ekranu wyposażenia;
- **Professions** pokazuje sześć wspólnych profesji, poziom 1–100, rangę, XP, znane akcje, zweryfikowane receptury oraz następne odblokowania.

Menu jest tworzone leniwie, zatrzymuje świat i nie może otworzyć się jednocześnie z craftingiem, wyborem klasy ani ekranem wyposażenia.

## Profesje

Kolejność UI jest stabilna:

1. Mining;
2. Herbalism;
3. Fishing;
4. First Aid;
5. Alchemy;
6. Blacksmithing.

Fishing i First Aid są profesjami Secondary. Każda profesja jest dostępna dla każdej klasy. Progi rang przy limicie 100 to Apprentice 1, Journeyman 25, Expert 50, Artisan 75 i Master 100.

`ProfessionCatalog` łączy prototypowe akcje z rekordami CubeForge. Menu pokazuje jako receptury wyłącznie wpisy faktycznie obecne w bazie gry; przyszłe prototypy nie udają ukończonej zawartości.

## Lokalizacja

`scripts/localization/game_text.gd` jest angielskim katalogiem źródłowym dla UI, profesji, akcji, receptur, przedmiotów i najważniejszych stworzeń. Stabilne `name_key` i `description_key` pozwalają później zastąpić katalog zasobami Translation bez zmiany systemów gry.

CubeForge przechowuje też czytelne nazwy autorskie. Runtime zawsze preferuje klucz angielski, więc polski interfejs narzędzia nie przecieka do gry.

## Migracja danych

Przy otwarciu starego projektu CubeForge:

- dodaje brakujące Mining, Herbalism, Fishing, First Aid, Alchemy i Blacksmithing;
- normalizuje limit do 100;
- ustawia kategorię, typ aktywności, kolejność oraz klucze lokalizacji;
- usuwa historyczny, niedokończony rekord Tailoring;
- zachowuje pozostałą zawartość projektu.

Nowe pola edytora profesji to `activity_type` oraz `sort_order`.

## Bramka 0.24

- 28/28 zestawów headless;
- 10/10 zestawów graficznych i wydajnościowych;
- `adventure_menu_test.gd`: 21 kontroli;
- `profession_data_consistency_test.gd`: zgodność sześciu rekordów i receptur;
- audyt 1280×720: sześć kart i panel First Aid mieszczą się w oknie;
- Intel UHD 620: scena bazowa, aktywny boss i menu wyposażenia utrzymują średnio/minimum 60 FPS w próbce 360 klatek.

Save gry pozostaje w wersji 6. Stan profesji nie zmienił formatu.
