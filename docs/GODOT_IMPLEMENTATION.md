# Implementacja w Godot — instrukcja etapowa

## Instalacja

1. Pobierz Godot 4.x standard bez C#/.NET.
2. Rozpakuj do folderu, który nie wymaga uprawnień administratora.
3. Nie instaluj wielu ciężkich dodatków.
4. Utwórz projekt z rendererem Compatibility.
5. Ustaw repozytorium tak, aby `.godot/` było ignorowane.

## Bootstrap projektu

Minimalny `project.godot` powinien mieć:

- rozdzielczość bazową pasującą do 1366×768;
- stretch mode odpowiedni dla UI;
- input actions: move_left/right/forward/back, jump, dodge, attack_primary, attack_secondary, interact;
- główną scenę bootstrap;
- autoload KostkaDB po aktywacji pluginu.

## Instalacja bridge

1. Skopiuj `godot/addons/kostka_forge` do projektu.
2. Włącz plugin.
3. Skopiuj eksport centrum do `res://data/kostka_forge_game_data.json`.
4. Uruchom scenę testową.

Scena testowa powinna wypisać:

```gdscript
extends Node

func _ready() -> void:
    assert(KostkaDB.has_entry("races", "czlowiek"))
    assert(KostkaDB.has_entry("classes", "warrior"))
    var character := KostkaDB.build_character(
        "czlowiek", "male", "warrior", "warrior_guardian", 10
    )
    assert(not character.is_empty())
    print(character)
```

## Kolejność scen

### 1. Testowa arena

- StaticBody3D podłoża;
- DirectionalLight3D;
- WorldEnvironment z bardzo prostymi ustawieniami;
- gracz placeholder;
- cel treningowy.

### 2. Gracz

- CharacterBody3D;
- grawitacja;
- ruch względem kamery;
- obrót sylwetki;
- kamera ze SpringArm3D;
- kapsuła kolizji.

### 3. Statystyki

StatsComponent otrzymuje wynik `build_character()`. Nie powinien sam czytać wszystkich tabel.

### 4. Walka

- AbilityController wywołuje atak;
- animacja lub timer aktywacji;
- hitbox;
- DamageResolver;
- HealthComponent celu;
- sygnał śmierci.

### 5. Slime

- stan idle;
- wykrycie gracza;
- chase;
- atak z cooldownem;
- hurt/death;
- spawn lootu przez KostkaDB.

### 6. XP

- ExperienceComponent;
- XP za śmierć slime’a;
- porównanie z `xp_to_level()`;
- level_up;
- odświeżenie statystyk.

### 7. Chunk

Dopiero po sprawnej walce. Zacznij od tablicy bloków i jednego wygenerowanego mesha.

## Import OBJ

- Zachowaj OBJ i MTL razem.
- Sprawdź skalę.
- Sprawdź materiały po imporcie.
- Ustal pivot przy stopach postaci.
- Nie stosuj kolizji generowanej z pełnego modelu postaci.
- Dla animacji rozważ osobne części: head, torso, left/right arm, left/right leg, weapon socket.

## Animacja

Pierwszy zestaw:

- idle;
- walk;
- run;
- attack;
- hurt;
- death.

Kieruj przejściami przez AnimationTree dopiero gdy klipy działają osobno. W pierwszym prototypie można użyć AnimationPlayer.

## UI

HUD nie powinien czytać danych co klatkę. Subskrybuje sygnały komponentów. Użyj Control z kotwicami, testuj przy 1366×768 i innych proporcjach.

## Debug

Dodaj overlay deweloperski:

- FPS;
- liczba aktywnych chunków;
- liczba stworzeń;
- seed;
- pozycja gracza;
- czas generowania ostatniego chunka;
- draw calls/triangles dostępne z monitora wydajności.

## Kryterium zakończenia bootstrapu

- brak błędów w konsoli;
- dane wczytują się;
- scena startuje w Compatibility;
- postać się porusza;
- zamknięcie i ponowne uruchomienie nie wymaga ręcznej naprawy importów.

