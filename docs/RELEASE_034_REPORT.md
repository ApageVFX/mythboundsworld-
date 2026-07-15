# Mythbounds 0.34 — Coordinated Patrols

## Wynik

Nocny patrol Warrior/Hunter/Mage działa jako jedna grupa taktyczna. Członkowie otrzymują wspólny cel, role i data-driven loadouty abilities, a osłabiona grupa wycofuje się zamiast walczyć bez końca.

![Coordinated Patrol 0.34](../screenshots/0.34/mythbounds_patrol_tactics_034.png)

## Zawartość

- jeden wspólny kontroler na trzy postacie;
- role Vanguard, Skirmisher i Artillery;
- sześć przypisanych ability ID;
- Shield Wall z 45% redukcją obrażeń;
- Pinning Shot, Quick Volley, Arc Burst i Frost Nova;
- wspólny focus target;
- odwrót według średniego HP albo liczby ocalałych;
- sygnały walki grupowej gotowe dla przyszłego HUD/VFX;
- nowe pola edycji oraz walidacja w CubeForge.

## Wydajność

- benchmark patrolu: 144,8 FPS pętli;
- 959 węzłów w zintegrowanej scenie;
- jeden proces decyzyjny odświeżany co 0,25 s;
- sześć lub mniej MultiMesh draw groups na członka;
- test wykonany na Intel UHD Graphics 620.

## Wyniki QA

- 62/62 testy Full;
- 13/13 testów Visual na Intel UHD Graphics 620;
- 7/7 testów Benchmark/Soak;
- test formularza CubeForge: profil, trzy role, sześć ability ID i wartości odwrotu są widoczne po ponownym uruchomieniu;
- walidator CubeForge: 0 błędów;
- konsola aplikacji CubeForge: 0 błędów i 0 ostrzeżeń;
- tracker 0.34: 10/10 kontroli struktury, formuł i danych.

## Paczki

- Mythbounds Testing 0.34 zawiera projekt Godot, launchery TEST/PLAYGROUND, raport, instrukcję, screenshot i tracker;
- CubeForge Desktop 0.28.3 zawiera edycję kontraktu patrolu i wcześniejszy tryb **Zastąp w 3D**;
- EXE: 2 012 672 bajty, SHA-256 `8DA4FF68452A33870AE160E001103151A279D76895FF58C42B80FB8474745B08`;
- ZIP: 979 665 bajtów, SHA-256 `304813EF20274967BA8D94E73FF0133F992F15EEC1DED6BECB4556803817C82B`.

## Następny krok

Etap 6A jest domknięty. Następny pionowy wycinek powinien połączyć istniejące systemy w jeden quest chain First Hearth: kupno Empty Flask, pobranie wody, zebranie regionalnego zioła, nocny obóz i obrona przed skoordynowanym patrolem.
