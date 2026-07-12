# Testowanie, wydajność i wydania

## Poziomy testów

### Dane

- unikalne ID;
- prawidłowe znaki;
- wszystkie referencje istnieją;
- brak niezamierzonych cykli;
- wartości liczbowe w zakresie;
- istniejące ścieżki assetów;
- starter bez błędów.

### Narzędzia

- otwarcie przez file://;
- brak błędów JavaScript;
- autozapis;
- import po eksporcie;
- undo/redo modelera;
- pędzel nie tworzy voxela w pustej komórce;
- eksport usuwa zakryte ściany;
- UI mieści się przy 1366×768.

### Runtime

- unit/smoke test loadera;
- scena komponentu;
- scena integracyjna walki;
- test zapisu/odczytu;
- test długiego spaceru po chunkach;
- test brakujących danych z czytelnym błędem.

### Gameplay

- czas zabicia;
- czytelność ataków;
- możliwość uniknięcia obrażeń;
- ekonomia zasobu;
- tempo XP;
- wartość lootu;
- różnica klas/specjalizacji.

## Macierz sprzętowa

Minimum obowiązkowe:

- Windows 11;
- i5-8365U;
- Intel UHD 620;
- 16 GB RAM;
- 1366×768;
- renderer Compatibility.

Opcjonalne testy porównawcze na mocniejszym PC nie mogą zastąpić testu minimum.

## Sceny benchmarkowe

### Arena

- gracz;
- 1, 10 i 20 slime’ów;
- ataki i dropy;
- pomiar CPU/GPU.

### Chunk stress

- szybki ruch przez świat;
- generowanie i zwalnianie;
- pamięć po 10 minutach;
- frametime spike.

### Model stress

- kilka wariantów postaci;
- materiały i animacje;
- porównanie liczby surface/materialów.

## Budżety

Wartości początkowe:

- FPS: minimum 30, cel 60;
- frametime 60 FPS: 16.7 ms;
- frametime 30 FPS: 33.3 ms;
- aktywne stworzenia: do 20;
- zasięg chunków: 4–6;
- brak pojedynczych blokad >100 ms podczas typowej gry;
- RAM projektu w grze: mierzyć i utrzymywać z dużym zapasem poniżej 16 GB.

## Rejestr regresji

Każdy raport powinien mieć:

- commit;
- scena;
- ustawienia;
- seed;
- FPS średnie/minimalne;
- opis kroku reprodukcji;
- oczekiwane i rzeczywiste zachowanie;
- screenshot lub log, jeśli pomaga.

## Definicja gotowości funkcji

Funkcja jest Gotowa, gdy:

- działa w normalnym przepływie;
- ma obsłużony krytyczny edge case;
- nie dodaje błędów konsoli;
- przeszła test na sprzęcie docelowym, jeśli wpływa na runtime;
- dokumentacja i tracker są aktualne;
- zmiana ma commit.

## Wydania

### dev

Może zawierać niedokończone systemy. Jest do codziennej pracy.

### vertical-slice

Jedna kompletna pętla z areną/biomem, walką, lootem i XP.

### demo

Stabilne 30 minut gry, ustawienia grafiki, zapis i podstawowy onboarding.

## Lista przed buildem

- czysty working tree;
- zaktualizowany changelog;
- brak błędów walidacji danych;
- brak błędów parsera;
- główna scena ustawiona;
- zapis testowany;
- build uruchomiony na docelowym laptopie;
- licencje assetów sprawdzone;
- brak tokenów, kluczy i prywatnych danych w repo.

