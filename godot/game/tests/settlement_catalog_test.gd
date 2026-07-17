extends SceneTree

const Catalog = preload("res://scripts/world/settlement_catalog.gd")

var failures := PackedStringArray()


func _initialize() -> void:
	var definition := Catalog.FALLBACK_SETTLEMENT.duplicate(true)
	var first := Catalog.resolve(definition, 70421)
	var second := Catalog.resolve(definition, 70421)
	_check(first == second, "same world seed resolves the same settlement instance")
	_check(int(first.variant_seed) == Catalog.stable_seed(["70421", "first_hearth", "-3", "2", "251", "1"]), "resolver uses stable FNV seed")
	_check((first.position as Array).size() == 3 and int((first.anchor_chunk as Array)[0]) == -3, "fixed placement resolves an anchor and world position")
	var footprint := Catalog.footprint(first)
	_check(footprint.size == Vector2(48.0, 48.0), "settlement footprint follows bounds radius at village build scale 2.0")
	var saved := first.duplicate(true)
	saved.position = [-31.0, 2.0, 47.0]
	saved.rotation_quarters = 3
	saved.discovered = true
	var restored := Catalog.resolve(definition, 99999, saved)
	_check(restored.position == [-31.0, 2.0, 47.0] and int(restored.rotation_quarters) == 3 and bool(restored.discovered), "saved instance remains stable after world-generator changes")
	_check(Catalog.resolve({}, 1).is_empty(), "invalid settlement definition is rejected")
	_finish()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if failures.is_empty():
		print("SETTLEMENT_CATALOG_OK")
		quit(0)
	else:
		print("SETTLEMENT_CATALOG_FAILED: ", failures)
		quit(1)
