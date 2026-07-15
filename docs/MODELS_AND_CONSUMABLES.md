# Modele przedmiotów i mikstury

## Publikowanie modelu

W CubeForge Modeler gotowy model można dodać do gry bez ręcznego przepisywania ścieżki:

1. Zbuduj i pomaluj model.
2. W sekcji **Dodaj model do gry** wpisz nazwę i stabilne ID.
3. Wybierz kategorię: broń, pancerz, mikstura, materiał, narzędzie albo zwykły przedmiot.
4. Kliknij **Dodaj do biblioteki i przedmiotów**.

Model zostaje osadzony w `assets.models`, a w `data.items` powstaje wpis z odwołaniem `cubeforge://models/<id>`. Ponowne opublikowanie tego samego ID aktualizuje model i zachowuje pozostałe ustawienia istniejącego przedmiotu. Jeden model można przypisać wielu przedmiotom, na przykład kilku miksturom korzystającym z tej samej butelki.

Wyjątkiem jest kategoria **Postać / element wyglądu**. Taki model wypełnia slot `assets.character_parts` i nie tworzy wpisu w `data.items`. Ciało, twarz i fryzura są następnie zapisywane jako gotowa kombinacja w `data.character_looks`.

Każdy osadzony model może zapisać własne `voxel_scale`. Profil **Postać HD** używa `0.04`, dzięki czemu większa liczba voxeli zwiększa szczegółowość, ale nie powiększa postaci w świecie gry.

Modele pancerza można publikować jako przedmioty. Bazowe modele ras — zaczynając od Purrian — powstają bez pancerza. Runtime potwierdza nakładanie osobnych warstw dla kaptura, torsu, karwaszy, nogawic, butów, totemu i pierścienia; wcześniejsze moduły obsługują broń oraz amulet. Obecne warianty są proceduralne, dlatego finalny asset z CubeForge nadal musi używać wspólnej przestrzeni, skali i pivotu, aby zastąpić warstwę bez przesunięcia.

Pełny ekran wyposażenia używa tego samego zestawu warstw w żywej postaci i w kopii podglądu 3D. Nie twórz osobnej definicji wyglądu tylko dla menu; model przedmiotu i jego slot muszą pozostać danymi wspólnymi dla runtime.

## Użycie w Godot

`KostkaDatabase` udostępnia:

- `get_model_asset(model_ref)` — odczyt osadzonego modelu;
- `build_voxel_mesh(asset, voxel_scale)` — budowę lekkiego `ArrayMesh` bez wewnętrznych ścian;
- `create_item_model(item_id, voxel_scale)` — gotowy `MeshInstance3D` dla przedmiotu;
- `get_character_part(race_id, part_type, variant, gender, body_type)` — wyszukanie części wyglądu;
- `resolve_character_look(look_id)` — uzupełnienie referencji gotowego wyglądu;
- `create_character_look_model(look_id, voxel_scale)` — `Node3D` z ciałem, twarzą i fryzurą;
- `get_item_use_action(item_id)` — parametry użycia mikstury, jedzenia lub bandaża.

```gdscript
var bottle := database.create_item_model("mikstura_leczenia", 0.08)
add_child(bottle)

# Bez drugiego argumentu model użyje własnego voxel_scale.
var hero := database.create_character_look_model("wyglad_czlowiek_01")
add_child(hero)

var action := database.get_item_use_action("eliksir_pospiechu")
# action.use_time == 10.0
# action.can_move == true
# action.duration == 3600.0
```

Gameplay powinien rozpocząć timer `use_time`, pozwolić albo zabronić ruchu na podstawie `can_move`, przerwać akcję po obrażeniu, jeśli `interrupt_on_damage` jest prawdziwe, a po zakończeniu zastosować opisany efekt.

## Pola przedmiotów użytkowych

| Pole | Znaczenie |
|---|---|
| `consumable_type` | `potion`, `food` albo `bandage` |
| `use_time` | czas użycia w sekundach |
| `can_move_while_using` | `yes` pozwala biec podczas używania |
| `interrupt_on_damage` | czy obrażenie przerywa użycie |
| `effect_duration` | długość efektu; `0` oznacza efekt natychmiastowy, `3600` godzinę |
| `cooldown` | czas do ponownego użycia |
| `effect_stat` | statystyka lub zasób, np. `health`, `haste_rating` |
| `effect_operation` | `restore`, `add` albo `multiply` |
| `effect_value` | siła efektu |

## Zalecany balans

- Zwykła mikstura leczenia: 5–10 sekund użycia, ruch dozwolony, efekt natychmiastowy.
- Eliksir długotrwały: 10 sekund użycia, ruch dozwolony, efekt 1800–3600 sekund.
- Bandaż: ruch zabroniony i przerwanie po otrzymaniu obrażeń.
- Cooldown jest niezależny od długości efektu. Nie ustawiaj automatycznie godzinnego cooldownu tylko dlatego, że buff trwa godzinę.
