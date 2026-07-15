# Ekran wyposażenia Mythbounds 0.22

## Cel wersji

Wersja 0.22.0 zamienia techniczny cykl amuletu w pełną, grywalną obsługę dziesięciu slotów. Ekran pozwala zobaczyć aktualny zestaw, znaleźć zgodne przedmioty, porównać ich bezpośrednie statystyki, założyć lub zdjąć sprzęt i od razu zobaczyć wynik na modelu 3D.

CubeForge pozostaje nazwą narzędzia i źródła danych. Ekran jest częścią gry Mythbounds.

## Sterowanie i zachowanie modalu

- `I` — otwarcie i zamknięcie;
- `Tab` — przejście do następnej kontrolki w otwartym menu;
- `Esc` — zamknięcie;
- Enter — aktywacja kontrolki, w tym założenie wybranego zgodnego przedmiotu;
- Delete lub Backspace — zdjęcie przedmiotu z aktywnego slotu;
- mysz — wybór slotu i przedmiotu oraz przyciski obrotu podglądu.

Otwarcie pauzuje świat i ustawia widoczny kursor. Menu klasy, craftingu i wyposażenia nie mogą być aktywne jednocześnie. Panel ma 1200×670 i mieści się w bazowym widoku 1280×720.

## Układ

Lewa kolumna pokazuje dziesięć kanonicznych slotów:

`head`, `amulet`, `weapon`, `chest`, `off_hand`, `hands`, `legs`, `ring_1`, `feet`, `ring_2`.

Środkowa kolumna zawiera `SubViewport` 310×330 z kopią wizualną Purrianina i przyciskami obrotu o 18 stopni. Prawa kolumna zawiera listę posiadanych przedmiotów zgodnych z wybranym slotem i klasą, opis kandydata, różnice statystyk oraz aktywne zdrowie, obrażenia, pancerz, prędkość ruchu i moc klasy.

Porównanie jest różnicą bezpośrednich pól przedmiotu względem przedmiotu w slocie. Nie symuluje wszystkich wartości pochodnych kandydata. Aktywne wartości runtime są wyliczane wspólnym pipeline dopiero po zmianie wyposażenia.

## Przepływ stanu

```text
EquipmentMenu
  ├─ odczytuje inventory, equipped i dane KostkaDB
  ├─ emituje equip_requested / unequip_requested
  ▼
game.gd
  ▼
GameState
  ├─ sprawdza własność, liczbę kopii, slot i reguły klasy
  ├─ aktualizuje dokładnie jeden slot
  └─ wykonuje autosave
  ▼
equipment_changed
  ├─ Player przelicza statystyki i nakładki
  └─ otwarte menu odświeża listę, porównanie i podgląd
```

`GameState` pozostaje źródłem prawdy. UI nie odejmuje przedmiotów i nie zapisuje własnej kopii ekwipunku. Dwie kopie pierścienia mogą wypełnić `ring_1` i `ring_2`; jedna kopia nie może być policzona podwójnie.

## Budżet i leniwe UI

Zamknięty kontroler nie ma ciężkich dzieci. Drzewo panelu, świat podglądu i kopia modelu są budowane przy otwarciu, a po zamknięciu zwalniane. Powtarzane cykle nie mogą zwiększać liczby węzłów ani pozostawiać gry w pauzie.

Benchmark 360 klatek na docelowym laptopie:

| Stan | Średni/minimalny FPS | Węzły | Węzły podglądu |
|---|---:|---:|---:|
| Gra bazowa | 60/60 | 449 | 0 |
| Aktywny boss | 60/60 | 450 | 0 |
| Otwarty ekran | 60/60 | 587 | 78 |

## Zawartość 0.22

| ID | Slot | Typ/źródło | Najważniejsze statystyki |
|---|---|---|---|
| `kaptur_zwiadowcy_miry` | head | cloth, nagroda Miry | 1 armor, 1 Agility, 1 Stamina |
| `pancerz_kamiennego_zuka` | chest | mail, 7% wagi łupu Żuka | 2 armor, 1 Strength, 2 Stamina |
| `karwasze_runicznego_szlaku` | hands | mail, crafting | 1 armor, 1 Intellect, 1 Spirit |
| `buty_purrianskiego_tropiciela` | feet | leather, nagroda Miry | 1 armor, 2 Agility, 1 Stamina |
| `totem_srebrnego_laka` | off_hand | totem, crafting | 1 Intellect, 2 Spirit |
| `pierscien_kamiennego_szlaku` | ring | akcesorium, crafting | 1 Stamina, 4 Versatility rating |

Kaptur jest dodany do nagrody Miry zawierającej także 2 materiały lniane. Buty są dodane do kolejnej nagrody wraz z 1 rudą złota.

Trzy receptury Kowalstwa wymagają poziomu 1 i stanowiska `workbench`:

- totem: 4 gałęzie i 3 srebrniki łąkowe;
- karwasze: 5 gałęzi i 2 srebrniki łąkowe;
- pierścień: 3 gałęzie i 4 srebrniki łąkowe.

Pierścień można wytworzyć transakcyjnie w partii dwóch sztuk. Nieudany crafting nie zużywa części składników.

## Widoczne wyposażenie

Wszystkie sześć pozycji ma lekką proceduralną nakładkę na żywym Purrianinie i w podglądzie: kaptur, płytki torsu, obustronne karwasze, para butów, totem oraz pierścień. To implementacja pipeline i czytelności, nie finalne modele artystyczne dla wszystkich ras.

## Zapis

Format pozostaje `save_version: 6`. Wersja 0.22 nie dodaje trwałych pól, dlatego nie ma sztucznej migracji v7. Equip/unequip wykonuje autosave, a F9 odtwarza dokładny układ dziesięciu slotów.

## Ograniczenia i dalsza praca

- brak przeciągania przedmiotów między slotami;
- porównanie nie symuluje pełnych statystyk pochodnych kandydata;
- obecne nakładki są proceduralne i obejmują Purrianina;
- pula sześciu nowych przedmiotów jest celowo mała;
- pełna regresja Godota przeszła 26/26 headless i 8/8 graficznych/wydajnościowych; desktop QA 0.22 także jest zielone: HTTP 200, 24/24 zakładki, poprawne warstwy i 0 błędów/ostrzeżeń konsoli.
