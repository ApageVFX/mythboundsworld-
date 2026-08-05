extends RefCounted

const ToonProfile = preload("res://scripts/materials/toon_material_profile.gd")

## Lekka biblioteka proceduralnych materialow pixel-art dla swiata voxelowego.
## Tekstury sa deterministyczne, maja 8/16 px i filtr nearest. Cache zapobiega
## tworzeniu osobnej kopii tekstury dla kazdego modelu.

const DEFAULT_TEXTURE_SIZE := 16
const MIN_TEXTURE_SIZE := 8
const MAX_TEXTURE_SIZE := 16

const _PALETTES := {
	"grass": [Color("#68bd54"), Color("#7fd164"), Color("#4d9f45"), Color("#a0df70")],
	"stone": [Color("#7f8990"), Color("#99a1a5"), Color("#667178"), Color("#b2b8b9")],
	"wood": [Color("#805b38"), Color("#9b7146"), Color("#60442f"), Color("#b48653")],
	"fabric": [Color("#a54f57"), Color("#c96668"), Color("#7d3c4b"), Color("#df8780")],
	"ore": [Color("#58616c"), Color("#727d88"), Color("#d6ad42"), Color("#ffe07a")]
}

static var _texture_cache: Dictionary = {}

static func supported_materials() -> PackedStringArray:
	return PackedStringArray(["grass", "stone", "wood", "fabric", "ore"])

static func create_texture(kind: String, requested_size: int = DEFAULT_TEXTURE_SIZE) -> ImageTexture:
	var normalized_kind := _normalize_kind(kind)
	var size := clampi(requested_size, MIN_TEXTURE_SIZE, MAX_TEXTURE_SIZE)
	# Tylko produkcyjne rozmiary 8 i 16 px, bez przypadkowych atlasow posrednich.
	size = MIN_TEXTURE_SIZE if size < 12 else MAX_TEXTURE_SIZE
	var cache_key := "%s_%d" % [normalized_kind, size]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as ImageTexture
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var palette: Array = _PALETTES[normalized_kind]
	for y in range(size):
		for x in range(size):
			image.set_pixel(x, y, _sample_pattern(normalized_kind, x, y, size, palette))
	var texture := ImageTexture.create_from_image(image)
	texture.resource_name = "CubeForge_%s_%dpx" % [normalized_kind, size]
	_texture_cache[cache_key] = texture
	return texture

static func create_material(kind: String, tint: Color = Color.WHITE, requested_size: int = DEFAULT_TEXTURE_SIZE) -> StandardMaterial3D:
	var normalized_kind := _normalize_kind(kind)
	var material := StandardMaterial3D.new()
	material.resource_name = "CubeForge_%s_material" % normalized_kind
	material.albedo_texture = create_texture(normalized_kind, requested_size)
	material.albedo_color = tint
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return ToonProfile.apply(material)

static func palette_color(kind: String, index: int = 0) -> Color:
	var palette: Array = _PALETTES[_normalize_kind(kind)]
	return palette[posmod(index, palette.size())]

static func clear_cache() -> void:
	_texture_cache.clear()

static func _normalize_kind(kind: String) -> String:
	var normalized := kind.strip_edges().to_lower()
	return normalized if _PALETTES.has(normalized) else "stone"

static func _sample_pattern(kind: String, x: int, y: int, size: int, palette: Array) -> Color:
	match kind:
		"grass":
			var blade := posmod(x * 3 + y * 5, 11)
			if blade == 0 or (y > size / 2 and posmod(x + y, 7) == 0):
				return palette[3]
			return palette[2] if posmod(x * 2 + y, 5) == 0 else palette[posmod(x + y, 2)]
		"stone":
			var seam := posmod(x * 5 + y * 3 + x * y, 17)
			if seam <= 1:
				return palette[2]
			return palette[3] if posmod(x * 7 + y * 11, 23) == 0 else palette[posmod(x + y * 2, 2)]
		"wood":
			if posmod(x + (y / 3), 5) == 0:
				return palette[2]
			return palette[3] if posmod(y, 7) == 0 else palette[posmod(y / 2, 2)]
		"fabric":
			var weave := posmod(x + y, 4)
			return palette[3] if weave == 0 else (palette[2] if weave == 2 else palette[posmod(x, 2)])
		"ore":
			var vein: int = absi(posmod(x * 2 - y * 3, 13))
			if vein <= 1:
				return palette[3]
			if vein == 2 or vein == 12:
				return palette[2]
			return palette[posmod(x + y, 2)]
	return palette[0]
