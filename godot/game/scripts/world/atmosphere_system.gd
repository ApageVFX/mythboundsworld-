class_name MythboundsAtmosphere
extends RefCounted

## Lekki profil nieba i mgly dla renderera Compatibility.
##
## ProceduralSkyMaterial nie wymaga tekstur ani dodatkowych plikow, a jedna
## instancja Environment obsluguje otwarty swiat, osady, obozy i dungeon.

const DAY_TOP := Color("#1b5d8a")
const DAY_HORIZON := Color("#6498b3")
const DAY_GROUND := Color("#42646c")
const DAY_FOG := Color("#6498b3")
const NIGHT_TOP := Color("#061325")
const NIGHT_HORIZON := Color("#263c58")
const NIGHT_GROUND := Color("#08121a")
const NIGHT_FOG := Color("#172b40")
const TWILIGHT := Color("#c56f58")
const DUNGEON_TINT := Color("#25313b")
const DAY_HORIZON_FOG_DENSITY := 0.0045
const NIGHT_HORIZON_FOG_DENSITY := 0.012
const DAY_AMBIENT_ENERGY := 0.64
const NIGHT_AMBIENT_ENERGY := 0.22


static func create_environment() -> Environment:
	var environment := Environment.new()
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = DAY_TOP
	material.sky_horizon_color = DAY_HORIZON
	# Dolna polkula nieba musi pozostac niebieska. Zielono-szary kolor gruntu
	# tworzyl za horyzontem szeroki ciemny pas, szczegolnie gdy kamera patrzyla
	# w dol z wysokosci.
	material.ground_horizon_color = DAY_HORIZON
	material.ground_bottom_color = DAY_HORIZON
	material.sun_angle_max = 18.0
	material.sun_curve = 0.12
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.sky_material = material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.background_energy_multiplier = 1.0
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b4c3bc")
	environment.ambient_light_energy = DAY_AMBIENT_ENERGY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	# ACES chroni jasna trawe i dachy przed wypaleniem do prawie bialego,
	# zachowujac nasycone kolory voxelowego swiata.
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 0.98
	environment.fog_enabled = true
	environment.fog_light_color = DAY_FOG
	environment.fog_light_energy = 0.90
	environment.fog_density = DAY_HORIZON_FOG_DENSITY
	environment.fog_height = 0.0
	environment.fog_height_density = 0.0
	environment.fog_aerial_perspective = 0.28
	environment.fog_sky_affect = 0.60
	environment.fog_sun_scatter = 0.16
	return environment


static func sky_material(environment: Environment) -> ProceduralSkyMaterial:
	if environment == null or environment.sky == null:
		return null
	return environment.sky.sky_material as ProceduralSkyMaterial


static func apply_time(environment: Environment, snapshot: Dictionary, dungeon_blend: float = 0.0) -> void:
	if environment == null:
		return
	var material := sky_material(environment)
	if material == null:
		return
	var minute := float(snapshot.get("minute_of_day", 480.0))
	var daylight := clampf(sin((minute - 360.0) / 720.0 * PI), 0.0, 1.0)
	var phase := str(snapshot.get("phase", "day"))
	var twilight := 0.34 if phase in ["dawn", "dusk"] else 0.0
	var region := clampf(dungeon_blend, 0.0, 1.0)
	var top := NIGHT_TOP.lerp(DAY_TOP, daylight)
	var horizon := NIGHT_HORIZON.lerp(DAY_HORIZON, daylight)
	var ground := NIGHT_GROUND.lerp(DAY_GROUND, daylight)
	var fog_color := NIGHT_FOG.lerp(DAY_FOG, daylight)
	if twilight > 0.0:
		horizon = horizon.lerp(TWILIGHT, twilight)
		fog_color = fog_color.lerp(TWILIGHT, twilight * 0.45)
	top = top.lerp(DUNGEON_TINT.darkened(0.36), region * 0.62)
	horizon = horizon.lerp(DUNGEON_TINT, region * 0.68)
	ground = ground.lerp(DUNGEON_TINT.darkened(0.46), region * 0.78)
	fog_color = fog_color.lerp(DUNGEON_TINT, region * 0.72)
	material.sky_top_color = top
	material.sky_horizon_color = horizon
	# Z obu stron horyzontu niebo schodzi w ten sam kolor. `ground` kontroluje
	# tylko dolna polkule i nigdy nie moze tworzyc osobnej szarej sciany.
	material.ground_horizon_color = horizon
	material.ground_bottom_color = horizon
	environment.fog_light_color = fog_color
	environment.fog_density = lerpf(NIGHT_HORIZON_FOG_DENSITY, DAY_HORIZON_FOG_DENSITY, daylight) + region * 0.012
	environment.fog_height_density = lerpf(0.028, 0.0, daylight) + region * 0.022
	environment.fog_aerial_perspective = lerpf(0.32, 0.28, daylight)
	environment.fog_sky_affect = lerpf(0.76, 0.60, daylight)
	environment.ambient_light_color = NIGHT_HORIZON.lightened(0.12).lerp(Color("#b4c3bc"), daylight)
	environment.ambient_light_energy = lerpf(NIGHT_AMBIENT_ENERGY, DAY_AMBIENT_ENERGY, daylight) * lerpf(1.0, 0.72, region)
	environment.background_energy_multiplier = lerpf(0.38, 0.95, daylight) * lerpf(1.0, 0.68, region)


static func dungeon_blend_for_position(position: Vector3, dungeon_origin: Vector3) -> float:
	var distance := Vector2(position.x - dungeon_origin.x, position.z - dungeon_origin.z).length()
	return clampf((28.0 - distance) / 14.0, 0.0, 1.0)
