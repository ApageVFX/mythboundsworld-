# Kostka Forge — zasady pracy

- Utrzymuj działanie aplikacji po otwarciu przez `file://`; nie dodawaj zależności CDN ani wymaganego serwera.
- Dane projektu muszą zachować format `kostka-forge-project` i kompatybilność wsteczną z wersją 1.
- Nowe typy danych dodawaj jednocześnie do UI, walidacji, schematu i loadera Godot.
- ID zasobów zapisuj małymi literami, cyframi i podkreśleniami.
- Nie kopiuj nazw, assetów ani kodu z Cube World; projekt może być jedynie inspirowany gatunkiem i estetyką voxelową.
- Testuj interfejs przy 1366×768 i renderer docelowy Godot Compatibility.
- Przed commitem sprawdź składnię JavaScript, przejście starter → walidacja → eksport oraz parsowanie GDScript, gdy Godot będzie dostępny.

