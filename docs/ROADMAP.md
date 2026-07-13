# Roadmap CubeForge

Statusy: `Planowane`, `W toku`, `Zablokowane`, `Gotowe`.

## Etap 0 — Fundament narzędzi

Status: **Gotowe**

- centrum danych;
- modeler voxelowy;
- malowanie istniejących voxeli;
- format JSON;
- walidator;
- 5 ras;
- 7 klas;
- 14 specjalizacji;
- 14 drzewek;
- generator postaci;
- biblioteka 220 slotów wyglądu i składanie zestawów postaci;
- loader Godot;
- tracker Excel;
- dokumentacja repozytorium.

Definicja ukończenia: narzędzia otwierają się lokalnie, starter ma 0 błędów walidacji, eksporty powstają, repo jest czyste po commicie.

## Etap 1 — Bootstrap Godota

Status: **Zablokowane do instalacji Godota**

1. Zainstalować Godot 4 standard.
2. Utworzyć repozytoryjny folder projektu gry.
3. Renderer Compatibility.
4. Włączyć addon.
5. Wczytać starter JSON.
6. Naprawić wszystkie błędy parsera GDScript.
7. Dodać scenę `data_smoke_test.tscn`.

Definicja ukończenia: projekt startuje bez błędów, loader zwraca Człowieka, Warriora i Guardian, a `build_character()` tworzy statystyki.

## Etap 2 — Grywalna postać

Status: **Planowane**

- CharacterBody3D;
- ruch WASD;
- kamera TPP;
- obrót i podstawowa kolizja;
- placeholder modelu;
- health i stamina;
- jeden atak;
- unik;
- prosty HUD.

Definicja ukończenia: gracz może poruszać się po arenie, atakować cel testowy i nie przenika przez podłoże.

## Etap 3 — Pierwszy przeciwnik i walka

Status: **Planowane**

- Leśny slime;
- idle/chase/attack/hurt/death;
- aggro i powrót;
- hitbox/hurtbox;
- obrażenia i armor;
- drop gałęzi lub miecza;
- licznik XP.

Definicja ukończenia: pełna pętla zauważ → walcz → zabij → podnieś loot → zdobądź XP.

## Etap 4 — Pierwszy chunk i biom

Status: **Planowane**

- format danych chunka;
- mesh powierzchni;
- paleta materiałów;
- seed;
- prosty heightmap/noise;
- drzewa i skały;
- jeden punkt zainteresowania;
- ładowanie i zwalnianie chunków.

Definicja ukończenia: gracz przechodzi przez kilka chunków bez widocznego długiego zawieszenia i z akceptowalnym FPS.

## Etap 5 — Progresja i wyposażenie

Status: **Planowane**

- poziomy 1–3;
- ekwipunek;
- statystyki przedmiotów;
- podnoszenie i zakładanie;
- jeden talent;
- symulacja wyboru specjalizacji;
- zapis postaci.

Definicja ukończenia: założony przedmiot i poziom zmieniają statystyki, a stan przeżywa restart.

## Etap 6 — Content slice

Status: **Planowane**

- Zielone Łąki;
- ruina albo obóz;
- pierwsza receptura;
- pierwszy quest;
- prosty NPC;
- 2–3 odmiany przeciwnika;
- dźwięki i podstawowe VFX.

Definicja ukończenia: 15–30 minut spójnej gry bez używania narzędzi deweloperskich.

## Etap 7 — Pięć ras i klasy

Status: **Planowane po pionowym wycinku**

- finalne modele 5 ras male/female;
- body type 1/2, 20 twarzy i 20 fryzur na rasę — wdrażane najpierw dla jednej rasy;
- rig części sztywnych;
- animacje bazowe;
- runtime kreator postaci;
- pasywki ras;
- kolejne klasy pojedynczo;
- po 2 specjalizacje dopiero po stabilnej klasie bazowej.

Definicja ukończenia: każda ukończona klasa ma czytelny styl, komplet podstawowych animacji i scenę testową.

## Etap 8 — Optymalizacja i demo

Status: **Planowane**

- profilowanie CPU/GPU;
- ograniczenie draw calli;
- pooling;
- ustawienia Low/Medium;
- stabilność zapisu;
- onboarding;
- build Windows;
- 30-minutowe demo.

Definicja ukończenia: demo działa na laptopie docelowym bez krytycznych błędów i utrzymuje co najmniej 30 FPS w typowej scenie.

## Kolejność bez skrótów

Nie przechodź do pełnego proceduralnego świata przed ukończeniem walki na arenie. Nie modeluj wszystkich ras przed potwierdzeniem pipeline jednej postaci. Nie implementuj 7 klas jednocześnie. Każdy kolejny etap ma redukować ryzyko następnego.
