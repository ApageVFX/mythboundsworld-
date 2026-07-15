# Mythbounds 0.35 — First Hearth Quest Chain

## Wynik

Pierwszy rozdział Mythbounds łączy w jedną grywalną pętlę wioskę, kilku NPC, handel, studnię, regionalne zioło, biwak oraz skoordynowany patrol. CubeForge edytuje ten sam kontrakt danych i pokazuje kolejność całego łańcucha.

![First Hearth Quest Chain](screenshots/0.35/mythbounds_first_hearth_quest_chain_035.png)

## Najważniejsze zmiany

- nowy `MythboundsQuestJournal` dla wielu rozdziałów i NPC;
- pięć questów `first_hearth_preparations`;
- markery `!` i `?` nad właściwymi mieszkańcami;
- zdarzenia zakupów, pobrania zasobu, ustawienia obozu i zakończenia spotkania;
- atomowe nagrody i zapis według stabilnych ID;
- startowa ekonomia prowadząca od Empty Flask do Travel Bedroll;
- formularz, podsumowanie przepływu, schema i walidacja w CubeForge;
- zachowana obsługa **Zastąp w 3D** dla pojedynczego voxela lub połączonej ścianki.

## QA

- Godot Full: **64/64**;
- Godot Visual: **14/14** na Intel UHD Graphics 620;
- Benchmark/Soak: **7/7**;
- First Hearth integration: **32/32** kontroli;
- CubeForge: 10 questów, 5-etapowy przepływ i walidacja **0 błędów**;
- konsola CubeForge: **0 błędów i 0 ostrzeżeń**;
- Modeler 3D: kliknięcie zmieniło dokładnie voxel `X=13, Y=15, Z=13`, aktywowało warstwę `Y=15` i undo;
- benchmarki: świat 134,2 FPS średnio, First Hearth 124,9 FPS średnio, patrol 144,8 loop FPS.

## Następny krok

Wersja 0.36 powinna dodać pełny ekran dziennika questów w Adventure Menu: rozdziały, przypinanie zadania, czytelne cele i wskazanie giver/turn-in bez kopiowania interfejsu innej gry.

