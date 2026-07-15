# Architektura — plik przekierowujący

Dokument został rozdzielony na bardziej szczegółowe rozdziały:

- [Architektura techniczna](TECHNICAL_ARCHITECTURE.md)
- [Projekt gry](GAME_DESIGN.md)
- [Postacie i progresja](CHARACTERS_AND_PROGRESSION.md)
- [Słownik danych](DATA_DICTIONARY.md)
- [Implementacja w Godot](GODOT_IMPLEMENTATION.md)
- [First Hearth 0.25](FIRST_HEARTH_025.md)

W wersji 0.25 trwałe POI przechodzą przez `SettlementCatalog` i `WorldPoiSystem`, statyczna wioska przez `PurrianVillageBuilder`, a interakcje przez providerów, `VillageServiceMenu` i ponownie walidujący `VillageServiceSystem`. GameState save v7 przechowuje instancje POI; ProfessionSystem save v2 przechowuje znane receptury. Szczegółowy przepływ i budżety opisuje dokument First Hearth.
