# Raport Mythbounds 0.31 — Horizon Streaming

Widoczny świat został rozszerzony z pięciu chunków łącznie do rombu o promieniu 5: 61 lekkich chunków terenu i około 10 chunków szerokości. Pełne drzewa, rośliny, kamienie i interaktywne zasoby pozostają w 13 najbliższych chunkach, aby dalszy horyzont nie mnożył kosztownych obiektów.

Mgła dzienna została dopasowana do granicy około 80 metrów, a kolejka generuje teren od gracza na zewnątrz. HUD pokazuje aktywne/planowane chunki, strefę detalu oraz odległość horyzontu.

## QA

- dedykowany test horyzontu: 11/11;
- Full headless: 56/56;
- Visual: 11/11;
- Benchmark/soak: 5/5;
- świat: 133,8 FPS przy 873 węzłach;
- aktywny dungeon: 134,1 FPS przy 876 węzłach;
- Equipment Menu: 128,6 FPS przy 815 węzłach, w tym 76 podglądu;
- First Hearth: 134,6 FPS przy 931 węzłach i pięciu mieszkańcach;
- soak: 873 węzły.

## Ograniczenia

Dalekie chunki są celowo uboższe wizualnie. Po podłączeniu finalnych drzew, skał i roślin z Asset Studio trzeba ponownie zmierzyć promień detali oraz rozważyć uproszczony drugi poziom dekoracji bez kolizji i interakcji.

## Screenshot

![Horizon Streaming 0.31](screenshots/0.31/mythbounds_horizon_031.png)
