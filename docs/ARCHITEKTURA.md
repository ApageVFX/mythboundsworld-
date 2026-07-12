# Architektura zawartości

Kostka Forge rozdziela wygląd od zasad gry. Model opisuje tylko geometrię i materiały. Rasa określa statystyki bazowe, model i zestaw animacji. Trait jest małą, wielokrotnie używaną modyfikacją statystyk. Stworzenie składa rasę, model, traity, umiejętności, biomy i tabelę łupów.

Postać gracza jest kompozycją: `rasa + wariant male/female + klasa + specjalizacja + poziom`. Rasa i klasa dają po jednej stałej pasywce. Specjalizacja odblokowuje się domyślnie na poziomie 10 i daje pasywkę, charakterystyczną umiejętność oraz małe drzewko. Punkty talentów pojawiają się rzadziej niż poziomy, dzięki czemu wybory pozostają czytelne.

## Kolejność tworzenia

1. Modele i palety.
2. Zestawy animacji.
3. Traity i umiejętności.
4. Rasy oraz przedmioty.
5. Stworzenia i loot.
6. Biomy, receptury oraz questy.
7. Walidacja i eksport.

## Świat

Świat powinien być generowany deterministycznie z seeda i strumieniowany w chunkach. Dane Kostka Forge opisują reguły; generator terenu powstanie w projekcie Godot. Dla Intel UHD 620 punktem startowym są chunki 16×16×16, zasięg 4–6 chunków i maksymalnie 12–20 aktywnych stworzeń.

## Animacje

Modele voxelowe najlepiej dzielić na sztywne części: głowę, tułów, dłonie, stopy i elementy wyposażenia. Godot animuje wtedy transformaty części bez kosztownego deformowania tysięcy voxeli. Edytor `animation_sets` przechowuje logiczne nazwy klipów; wizualna oś czasu będzie kolejnym modułem po uruchomieniu pierwszej postaci w Godot.
