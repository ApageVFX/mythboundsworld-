class_name MythboundsDungeonRegionPlacer
extends RefCounted

## Adapter miedzy obecnym systemem regionow a generatorem lochow.
## Zwraca lekkie deskryptory wejsc; streaming swiata moze je pozniej traktowac
## tak samo jak inne POI, bez znajomosci algorytmu ukladu lochu.

const Rng := preload("res://scripts/world/dungeon_rng.gd")
const Layout := preload("res://scripts/world/dungeon_layout.gd")
const RunState := preload("res://scripts/world/dungeon_run_state.gd")

const DEFAULT_BOUNDS := Rect2(-128.0, -128.0, 256.0, 256.0)
const EDGE_MARGIN := 28.0
const MIN_DOUBLE_DISTANCE := 72.0


static func resolve(region_context: Dictionary, bounds: Rect2 = DEFAULT_BOUNDS,
		blocked_areas: Array[Rect2] = []) -> Dictionary:
	var region_id := str(region_context.get("region_id", "")).strip_edges()
	if region_id.is_empty() or bounds.size.x < EDGE_MARGIN * 2.0 \
			or bounds.size.y < EDGE_MARGIN * 2.0:
		return {}
	var world_seed := int(region_context.get("seed", 0))
	var tier := clampi(int(region_context.get("tier", 1)), 1, 4)
	var chooser := Rng.state(RunState.layout_seed_for(world_seed, region_id, 97), 11)
	var count := 1 if Rng.range_int(chooser, 0, 1) == 0 else 2
	var variant := "single_large" if count == 1 else "double_small"
	var entrances: Array[Dictionary] = []
	for index in range(count):
		var layout_seed := RunState.layout_seed_for(world_seed, region_id, index)
		var position := _choose_position(layout_seed, index, bounds, blocked_areas, entrances)
		var budget_scale := 1.0
		if count == 2:
			var scale_rng := Rng.state(layout_seed, 23)
			budget_scale = float(Rng.range_int(scale_rng, 55, 60)) / 100.0
		var tier_spec: Dictionary = Layout.TIERS[tier]
		var base_budget := roundi((int(tier_spec.min) + int(tier_spec.max)) * 0.5)
		entrances.append({
			"dungeon_id": "%s_dungeon_%d" % [region_id, index + 1],
			"region_id": region_id,
			"biome_id": str(region_context.get("biome_id", "unknown")),
			"tier": tier,
			"layout_seed": layout_seed,
			"budget_scale": budget_scale,
			"budget_override": clampi(roundi(float(base_budget) * budget_scale), 3, Layout.HARD_SEGMENT_LIMIT),
			"position": [position.x, 0.0, position.y],
		})
	return {
		"region_id": region_id,
		"variant": variant,
		"dungeon_count": entrances.size(),
		"entrances": entrances,
	}


static func _choose_position(layout_seed: int, index: int, bounds: Rect2,
		blocked_areas: Array[Rect2], placed: Array[Dictionary]) -> Vector2:
	var inner := bounds.grow(-EDGE_MARGIN)
	var rng := Rng.state(layout_seed, 41 + index)
	for _attempt in range(32):
		var px := lerpf(inner.position.x, inner.end.x,
			float(Rng.range_int(rng, 0, 10000)) / 10000.0)
		var py := lerpf(inner.position.y, inner.end.y,
			float(Rng.range_int(rng, 0, 10000)) / 10000.0)
		var candidate := Vector2(px, py)
		if _position_is_clear(candidate, blocked_areas, placed):
			return candidate
	var fallback := inner.get_center() + Vector2(-MIN_DOUBLE_DISTANCE * 0.55, 0.0) \
		if index == 0 else inner.get_center() + Vector2(MIN_DOUBLE_DISTANCE * 0.55, 0.0)
	return Vector2(clampf(fallback.x, inner.position.x, inner.end.x),
		clampf(fallback.y, inner.position.y, inner.end.y))


static func _position_is_clear(candidate: Vector2, blocked_areas: Array[Rect2],
		placed: Array[Dictionary]) -> bool:
	for area in blocked_areas:
		if area.grow(16.0).has_point(candidate):
			return false
	for descriptor in placed:
		var raw: Array = descriptor.get("position", [])
		if raw.size() >= 3 and candidate.distance_to(Vector2(float(raw[0]), float(raw[2]))) \
				< MIN_DOUBLE_DISTANCE:
			return false
	return true
