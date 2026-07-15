# Spotkania podczas odpoczynku 0.27

## Co działa

Mythbounds wykonuje deterministyczną kontrolę zagrożenia co 90 minut czasu świata podczas snu. Wynik zależy od seedu świata, biomu, mnożnika ryzyka obozu i numeru kontroli. Kontrola nie działa co klatkę i nie dodaje kosztu podczas zwykłej eksploracji.

W Purriańskiej Łące są obecnie dwa data-driven zdarzenia:

- `meadow_animal_wakeup` — jeden Kamienny Żuk z puli zwierząt biomu;
- `wandering_class_patrol` — dokładnie trzy lekkie postacie: Warrior, Hunter i Mage.

Zdarzenie budzi gracza, przywraca normalne tempo czasu oraz sterowanie i rozmieszcza zagrożenie w czytelnej odległości od obozu. Namiot obniża próg ryzyka względem śpiwora, ale nie gwarantuje całkowitego bezpieczeństwa.

## Patrol klasowy

Patrol jest prototypem przeznaczonym dla Intel UHD 620. Każdy członek używa najwyżej sześciu grup MultiMesh i ma rozpoznawalny profil:

- Warrior — wytrzymały lider walczący z bliska;
- Hunter — dystansowy atak fizyczny;
- Mage — dystansowy atak magiczny.

Grupa pojawia się w prostej formacji, ma wspólny leash, a materiałową nagrodę niesie tylko lider. Jest to lekka pierwsza wersja przeciwników klasowych; specjalizacje, pełne loadouty zdolności i wspólny kontroler taktyczny pozostają dalszym etapem.

## Dane CubeForge

Kolekcja `rest_encounters` jest dostępna w centrum danych, schemacie i eksporcie Godota. Rekord określa między innymi typ wyniku, biomy, wagę, minimalny czas odpoczynku, rozmiar grupy, pulę stworzeń albo klas, zakres poziomu i promień spawnu.

Starterowa pula patrolu ma wagi Warrior 40, Hunter 35 i Mage 25, lecz kontrakt MVP zawsze materializuje komplet trzech klas. Pula zwierząt odwołuje się wyłącznie do istniejących stworzeń pasujących do aktywnego biomu.

## Zapis i F9

GameState save v9 dodaje `world_state.rest_encounters`. Każda rozstrzygnięta kontrola ma stabilny klucz i zapisany wynik. Wczytanie tego samego stanu zwraca wynik z pamięci zamiast ponownie losować lub emitować spotkanie. Zapobiega to wymuszaniu lepszego rezultatu przez F9 oraz dublowaniu przeciwników.

Starszy zapis jest migrowany do pustego kontenera spotkań. Gracz nigdy nie wraca po wczytaniu w zablokowany stan snu.

## Testowanie

Najkrótsza bramka:

```powershell
.\scripts\test_game.cmd Quick
```

Pełna logika:

```powershell
.\scripts\test_game.cmd Full
```

Testy obejmują deterministyczność, różnicę ryzyka namiotu i śpiwora, walidację danych, zapis/F9, faktyczne przerwanie odpoczynku, trzy klasy patrolu i budżet grup rysowania. Tryb `Visual` uruchamia sceny graficzne, a `Benchmark` sprawdza budżety wydajności.

## Następny krok

Najbardziej wartościowe rozszerzenia to wspólny alarm i regroup patrolu, więcej biomowych pul zwierząt, krótkie ostrzeżenie przed walką oraz spójne skalowanie poziomu spotkania od krainy i odległości od punktu startowego.
