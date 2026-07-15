# CubeForge Animation Studio

Animation Studio służy do tworzenia lekkich animacji sztywnych części modeli voxelowych. Nie deformuje pojedynczych voxeli jak rig kości; obraca, przesuwa i skaluje nazwane części, co pasuje do stylu Mythbounds i budżetu Intel UHD 620.

## Szybki start

1. Opublikuj model w **Asset Studio**.
2. Otwórz **Animation Studio** z górnego paska albo lewego menu.
3. Kliknij **＋ Nowy zestaw**, wybierz model i profil:
   - `humanoid` — postacie;
   - `creature` — zwierzęta i potwory;
   - `environment` — drzewa, rośliny i ruchome obiekty świata;
   - `custom` — własna lista części.
4. Kliknij preset, na przykład `idle`, `walk`, `run`, `roll`, `attack` albo `tree_sway`.
5. Wybierz część oraz klatkę na osi czasu.
6. Ustaw pozycję, obrót i skalę, następnie kliknij **◆ Dodaj klatkę**.
7. Użyj **▶**, aby obejrzeć ruch. Włącz **↻ Pętla** dla idle, chodzenia lub kołysania drzewa.
8. Cały projekt zapisuje się automatycznie. **Eksportuj zestaw JSON** tworzy dodatkową, przenośną kopię jednego zestawu.

## Nazwane części

Profil postaci zawiera między innymi `root`, `body`, `head`, `arm_l`, `arm_r`, `leg_l`, `leg_r`, `weapon`, `shield` i `tail`. Profil drzewa zawiera `root`, `trunk`, `crown`, `branches` i `leaves`.

Nazwa ścieżki musi odpowiadać nazwie węzła `Node3D` w Godocie. Dopasowanie nie rozróżnia wielkości liter, więc `arm_r` znajdzie także węzeł `Arm_R`. Przycisk **＋ Część** pozwala dodać np. `cape`, `ears`, `branch_2` albo `staff`.

## Format danych

Każdy `animation_set` ma `parts` oraz `clips`. Klip określa `duration`, `fps`, `loop`, ścieżki części i klatki kluczowe. Klatka przechowuje:

```json
{
  "time": 0.5,
  "position": [0, 0.2, 0],
  "rotation": [0, 0, 15],
  "scale": [1, 1, 1],
  "easing": "smooth"
}
```

Obsługiwane przejścia to `smooth`, `linear` i `step`. Stare zestawy zawierające tylko nazwy `idle/walk/run/...` są automatycznie rozszerzane o presety, bez utraty dotychczasowych pól.

## Użycie w Godocie

Skrypt `CubeForgeAnimationPlayer` znajduje się w `godot/game/addons/kostka_forge/cube_forge_animation_player.gd`. Minimalny przykład:

```gdscript
var animator := CubeForgeAnimationPlayer.new()
add_child(animator)
animator.configure($CharacterVisual, KostkaDB.get_entry("animation_sets", "humanoid_basic"))
animator.play("idle")
```

`CharacterVisual` powinien zawierać nazwane dzieci `Node3D`. Odtwarzacz traktuje wartości z Animation Studio jako przesunięcia względem początkowych transformacji modelu. Dzięki temu ten sam klip może pracować na wariantach wizualnych o wspólnej strukturze.

## Ograniczenia pierwszej wersji

- Podgląd w CubeForge jest czytelnym schematem części, a nie pełnym renderem wszystkich voxeli modelu.
- Brak jeszcze wizualnego edytora zdarzeń klipu; format `events` i sygnał runtime są już przygotowane.
- Model zbudowany jako jedna nierozdzielna bryła musi zostać w Godocie podzielony na nazwane `Node3D`, aby kończyny mogły poruszać się niezależnie.
- Finalną animację zawsze sprawdź w scenie gry, ponieważ pivoty węzłów decydują o punkcie obrotu.
