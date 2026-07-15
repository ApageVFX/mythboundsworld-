# Raport wydania 0.24 — Adventure Menu

## Wynik

Wydanie dodaje angielski, autorski dziennik postaci z zakładkami Character, Equipment i Professions oraz pełny widok sześciu profesji dostępnych wszystkim klasom. First Aid jest osobną profesją Secondary z bandażami i progami rozwoju.

## QA Godota

- parser projektu i addon: bez błędów;
- headless: 28/28;
- graficzne/wydajnościowe: 10/10;
- Adventure Menu: 21/21;
- spójność profesji CubeForge/Godot: zaliczona;
- benchmark bazowy: 60/60 FPS, 450 węzłów;
- benchmark z bossem: 60/60 FPS, 451 węzłów;
- benchmark wyposażenia: 60/60 FPS, 584 węzły, 76 węzłów podglądu;
- urządzenie: Intel UHD 620, OpenGL Compatibility, 1280×720.

## QA CubeForge

- parser JavaScript centrum i modelera: zaliczony;
- test w przeglądarce aplikacji: sześć profesji, First Aid selectable, Secondary, limit 100, brak Tailoring;
- błędy i ostrzeżenia konsoli: 0;
- edytor profesji udostępnia typ aktywności i kolejność UI;
- tracker zawiera nowy arkusz **Profesje**, 6 rekordów i zadania 0.24.

## Artefakt desktopowy

- wersja: 0.24.0;
- plik: `CubeForge.exe`;
- rozmiar: 1 934 848 bajtów;
- SHA-256: `CAC69F7D86390575271E3192FCC4C34CADDF6AD3E062E53893A55B0C8EAC0480`;
- konfiguracja w osadzonym buildzie zawiera 0.24.0 i nowe źródła interfejsu;
- ukryty test uruchomieniowy nie wystawił portu 59321 w limicie 30 sekund; proces został zamknięty, dlatego pełny gate gotowego EXE pozostaje do ręcznego potwierdzenia przez skrót na Pulpicie.

## Ograniczenia

- zakładka Equipment świadomie otwiera istniejący pełny ekran, zamiast duplikować jego logikę;
- talentów nie przeniesiono jeszcze do Adventure Menu;
- finalne ikony profesji i dźwięki UI są planowane;
- polskie dane autorskie pozostają w CubeForge, ale widoczny runtime używa angielskiego katalogu.

## Następny etap

Najbezpieczniejsza kolejność to trwałe różnice chunków i POI, jedna purriańska wioska, usługi trenera/kupca/kowala, a następnie zasoby obozu i nocne spotkanie. Kontrakt opisuje `VILLAGES_CAMPING_AND_ENCOUNTERS.md`.
