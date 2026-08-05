extends SceneTree

const Atmosphere := preload("res://scripts/world/atmosphere_system.gd")

var checks := 0
var failures: Array[String] = []


func _initialize() -> void:
	var environment := Atmosphere.create_environment()
	_check(environment.background_mode == Environment.BG_SKY, "world uses a procedural sky background")
	_check(environment.sky != null and Atmosphere.sky_material(environment) != null, "sky has a procedural material")
	_check(environment.sky.radiance_size == Sky.RADIANCE_SIZE_128, "sky keeps the lightweight 128 radiance budget")
	_check(environment.fog_enabled and environment.fog_density > 0.0, "distance fog is enabled")
	_check(environment.ambient_light_energy >= 0.62, "day profile keeps voxel shadows readable")
	_check(environment.tonemap_exposure >= 0.96, "day exposure no longer crushes dark midtones")
	Atmosphere.apply_time(environment, {"minute_of_day": 12.0 * 60.0, "phase": "day"})
	var material := Atmosphere.sky_material(environment)
	var day_top := material.sky_top_color
	var day_fog := environment.fog_light_color
	var day_density := environment.fog_density
	_check(day_density <= 0.0121, "day fog stays light until the streamed horizon")
	_check(day_density >= 0.004 and day_density <= 0.005,
		"day haze stays subtle near the player")
	_check(material.ground_horizon_color == material.ground_bottom_color,
		"lower sky stays seamless below the distant terrain")
	_check(material.sky_horizon_color.is_equal_approx(day_fog),
		"terrain fog fades into the exact sky-horizon colour")
	_check(environment.ambient_light_energy >= 0.62, "dynamic noon keeps the brighter ambient profile")
	Atmosphere.apply_time(environment, {"minute_of_day": 23.0 * 60.0, "phase": "night"})
	_check(material.sky_top_color != day_top, "night changes the skybox palette")
	_check(environment.fog_light_color != day_fog, "night changes the horizon fog palette")
	_check(environment.fog_density > day_density, "night fog is denser than day fog")
	var before_dungeon := environment.fog_density
	Atmosphere.apply_time(environment, {"minute_of_day": 23.0 * 60.0, "phase": "night"}, 1.0)
	_check(environment.fog_density > before_dungeon, "dungeon atmosphere increases local fog")
	_check(is_equal_approx(Atmosphere.dungeon_blend_for_position(Vector3(38, 0, -14), Vector3(38, 0, -14)), 1.0), "dungeon center receives its full atmosphere")
	_check(is_zero_approx(Atmosphere.dungeon_blend_for_position(Vector3.ZERO, Vector3(38, 0, -14))), "trailhead stays on the open-world profile")
	if failures.is_empty():
		print("MYTHBOUNDS_ATMOSPHERE_OK checks=%d" % checks)
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures.append(label)
