# Game Design — Kostka Forge

## Założenie

Kostka Forge ma być lekkim action RPG 3D w otwartym, proceduralnie tworzonym świecie. Gracz eksploruje, walczy, zbiera wyposażenie, rozwija klasę i wybiera specjalizację. Oprawa jest voxelowa, kolorowa i czytelna, ale projekt nie jest kopią konkretnej istniejącej gry.

## Filary

### Eksploracja

- Świat składa się z biomów i chunków.
- Krótki spacer powinien regularnie prowadzić do punktu zainteresowania.
- Ukształtowanie terenu ma wspierać orientację: wzgórza, rzeki, ruiny, drzewa i charakterystyczne sylwetki.
- Gracz powinien widzieć cel bez bardzo dużego zasięgu renderowania.

### Aktywna walka

- Sterowanie w czasie rzeczywistym.
- Unik, pozycjonowanie, kierunek ataku i czytelne telegraphy.
- Mały zestaw umiejętności o wyraźnych rolach.
- Trafienia powinny mieć mocny, ale tani efekt: krótki flash, przesunięcie, liczba obrażeń i dźwięk.

### Tożsamość postaci

- Rasa daje wygląd i jedną pasywkę.
- Klasa daje zasób, pasywkę i podstawowy zestaw.
- Specjalizacja zmienia sposób grania.
- Sprzęt wzmacnia build, ale nie zastępuje decyzji gracza.

### Odkrywanie zawartości

- Przedmioty, receptury, potwory i biomy pojawiają się stopniowo.
- Rzadkie znaleziska mają być ekscytujące, ale nie niezbędne do funkcjonowania buildu.
- Proceduralność łączy przygotowane reguły, nie generuje przypadkowego chaosu.

## Podstawowa pętla

1. Wyrusz z bezpiecznego punktu.
2. Odkryj miejsce, zasób lub przeciwnika.
3. Podejmij decyzję: walka, obejście, zbieranie, quest.
4. Zdobądź loot, XP lub materiały.
5. Ulepsz sprzęt, zdolność albo talent.
6. Wybierz kolejny, nieco trudniejszy cel.
7. Wróć do osady lub obozu, jeśli potrzebujesz craftingu i przygotowania.

Pojedynczy cykl powinien trwać 5–15 minut. Dłuższa sesja składa się z kilku cykli.

## Kamera i sterowanie

Docelowo kamera TPP:

- ruch WASD względem kamery;
- obrót myszą;
- podstawowy atak pod LPM;
- umiejętność dodatkowa pod PPM;
- 3–4 aktywne zdolności pod klawiszami;
- unik pod Space lub Shift;
- interakcja pod E;
- opcjonalny lock-on tylko dla bliskich starć.

Pierwszy prototyp może używać kapsuły i prostych brył zamiast gotowego modelu.

## Walka

### Statystyki bazowe

- `health` — punkty życia;
- `damage` — bazowa moc;
- `armor` — redukcja fizyczna;
- `speed` — prędkość ruchu;
- `stamina` — wspólna nazwa puli zasobu w obliczeniach;
- `crit_chance` — szansa krytyczna;
- `loot_luck` — modyfikator łupu.

Klasy mogą wyświetlać zasób jako mana, spirit, rage lub focus, ale runtime może początkowo używać jednej wspólnej puli z innymi regułami regeneracji.

### Zasady MVP

- Hitboxy prostsze niż dokładny voxel mesh.
- Obrażenia liczone na serwerze dopiero w przyszłym multiplayerze; teraz lokalnie.
- Pancerz nie powinien całkowicie zerować obrażeń.
- Umiejętności mają cooldown i koszt.
- Krytyk na początku mnoży obrażenia przez jedną wspólną wartość.
- Efekty statusowe dopiero po stabilizacji podstaw.

### Formuła startowa

Propozycja do testów, nie ostateczny balans:

```text
raw_damage = ability_power + attacker.damage
mitigation = armor / (armor + 100)
final_damage = max(1, raw_damage × (1 - mitigation))
critical_damage = final_damage × 1.5
```

Wszystkie stałe powinny później trafić do konfiguracji.

## Świat i biomy

### Chunk

Punkt startowy: 16×16×16 voxeli lub logicznych komórek. Rendering nie musi zachowywać każdego voxela jako osobnego noda. Docelowo chunk powinien mieć jeden lub kilka zoptymalizowanych meshów.

### Streaming

- Aktywne chunki wokół gracza.
- Pierścień dalszych chunków może mieć uproszczoną zawartość.
- Generowanie etapami, bez długiej blokady klatki.
- Chunks opuszczające zasięg są zwalniane po zapisaniu różnic.

### Seed

Ten sam seed i wersja generatora muszą tworzyć ten sam bazowy świat. Zmiany gracza są zapisywane osobno.

### Pierwszy biom

Zielone Łąki:

- łagodne pagórki;
- trawa i pojedyncze skupiska drzew;
- slime’y;
- gałęzie i proste materiały;
- mała ruina albo obóz;
- niski poziom zagrożenia;
- czytelny punkt orientacyjny.

## Punkty zainteresowania

MVP:

- mała ruina;
- obóz;
- jaskinia;
- grupa przeciwników;
- skrzynia;
- NPC questowy.

Nie każdy chunk powinien mieć punkt. Gęstość ma zachować przestrzeń do podróży.

## Loot

- Zwykłe materiały są częste.
- Broń i pancerz pojawiają się rzadziej.
- Loot table używa wag i zakresów ilości.
- Przedmioty mogą nadawać traity lub umiejętności.
- Rzadkość nie może być jedynym kryterium jakości; build i synergie są ważniejsze.

## Crafting

Crafting ma uzupełniać eksplorację:

- campfire — jedzenie i podstawowe zużywalne;
- workbench — narzędzia i proste bronie;
- forge — metalowy sprzęt;
- alchemy — mikstury i reagenty.

Pierwszy pionowy wycinek potrzebuje jednej receptury i jednej stacji.

## Questy

Pierwsze typy:

- collect;
- kill;
- explore;
- talk;
- craft.

Quest nie powinien być jedynym powodem eksploracji. Ma wskazywać system lub obszar, a nie prowadzić gracza za rękę przez całą grę.

## Interfejs

MVP HUD:

- zdrowie;
- zasób klasy;
- 4 sloty aktywnych zdolności;
- prosty cel/interakcja;
- pasek XP po zdobyciu XP;
- mały komunikat o loocie.

Menu:

- ekwipunek;
- postać i statystyki;
- małe drzewko specjalizacji;
- mapa później;
- ustawienia grafiki i sterowania.

## Zakres MVP

- 1 rasa w runtime, choć dane obejmują 5;
- 1 wariant modelu lub placeholder;
- 1 klasa: Warrior;
- 1 specjalizacja możliwa do zasymulowania;
- 1 biom;
- 1 przeciwnik;
- 2 przedmioty;
- 1 receptura;
- 1 quest;
- poziomy 1–3;
- zapis lokalny.

## Poza MVP

- multiplayer;
- nieskończona liczba biomów;
- pełne miasta;
- zaawansowana fabuła;
- proceduralne dialogi AI w runtime;
- destrukcja całego terenu;
- pojazdy i latanie;
- rozbudowane profesje;
- pełny endgame.

