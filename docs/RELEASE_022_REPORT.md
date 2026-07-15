# Raport Mythbounds 0.22.0

Data raportu: 2026-07-14.

Status: **wydanie 0.22.0 zakończone; regresja Godota i desktopowa bramka wydania są zielone**.

## Zakres dostarczony

- modal wyposażenia 1200×670 pod `I`, z nawigacją `Tab` i zamknięciem przez `Esc`;
- dziesięć slotów, lista zgodnych posiadanych przedmiotów i obsługa klasy;
- equip przez Enter, unequip przez Delete/Backspace i autosave obu operacji;
- bezpośrednie porównanie przedmiotów oraz aktywny snapshot statystyk runtime;
- leniwie budowany `SubViewport` z obracanym podglądem Purrianina 3D;
- sześć nowych elementów wyposażenia i ich widoczne proceduralne nakładki;
- trzy receptury Kowalstwa poziomu 1 przy workbenchu;
- kaptur i buty dodane do dwóch nagród Miry;
- Pancerz Kamiennego Żuka z wagą 7% w tabeli łupu;
- zachowana zgodność z save v6.

## Wyniki dedykowane

| Kontrola | Wynik |
|---|---|
| Menu i integracja | 23/23 |
| Zawartość i transakcje | 17/17 |
| Losowania tabel łupu | 1025 |
| Audyt wizualny | zielony, 1280×720 |
| Benchmark bazowy | 60/60 FPS, 449 węzłów, 360 klatek |
| Benchmark z aktywnym bossem | 60/60 FPS, 450 węzłów, 360 klatek |
| Benchmark z menu | 60/60 FPS, 587 węzłów, podgląd 78 węzłów, 360 klatek |
| Pełna macierz Godota | 26/26 headless, 8/8 graficznych/wydajnościowych |

Test menu potwierdza brak ciężkiego drzewa w stanie zamkniętym, pauzę i kursor po otwarciu, pełny układ slotów, filtrowanie, porównanie, equip/unequip, zachowanie inventory, dwa pierścienie, save/load, widoczny kaptur i stabilną liczbę węzłów po wielokrotnym otwarciu.

Test zawartości potwierdza sześć rekordów, wspólny typ slotu pierścienia, ograniczenia mail, trzy receptury poziomu 1, crafting partii dwóch pierścieni, dokładne XP, brak częściowego zużycia przy błędzie oraz seedowaną częstość rzadkiego pancerza w dozwolonym przedziale dla wagi 7%. Obejmuje 1000 losowań Żuka i 25 kontroli gwarantowanego rdzenia Strażnika.

## Desktop i artefakt wydania

- serwer zasobów: HTTP 200;
- centrum CubeForge: 24/24 zakładki z aktywnym nagłówkiem i stabilnym układem;
- generator postaci: formularz statystyk dostępny niezależnie od 24 zakładek danych;
- modeler: wybór warstwy nie tworzy nowej, a kółko przechodzi wyłącznie po istniejących warstwach;
- konsola: 0 błędów i 0 ostrzeżeń;
- finalny `CubeForge.exe`: 1 930 240 bajtów;
- SHA-256: `5A90A27576EA3F23AE5D9876F848FD0A420EED7277E43EE65C56854204772416`.

Paczka na Pulpicie zawiera aktualny projekt Mythbounds, tracker, raport, zrzut ekranu wyposażenia i launcher gry.

## Ryzyka i znane ograniczenia

- podgląd dodaje 138 węzłów względem sceny bazowej, dlatego musi pozostać leniwy;
- porównanie pokazuje pola bezpośrednie, nie hipotetyczny pełny snapshot pochodnych statystyk;
- brak drag-and-drop i operacji masowych;
- proceduralne nakładki są przeznaczone dla aktualnego Purrianina, nie dla pięciu finalnych ras;
- dalszy loot wymaga balansu wartości, pancerzy klasowych i TTK.

## Następny priorytet

1. Porównać TTK Warriora i Shamana z nowym sprzętem i bez niego.
2. Rozszerzyć loot o kolejne sloty bez wyjątków poza wspólnym pipeline danych.
3. Zastępować proceduralne nakładki finalnymi modelami CubeForge z zachowaniem pivotu i skali.
