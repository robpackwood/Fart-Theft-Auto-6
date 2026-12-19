extends RefCounted

# Only change the live renderer. An unsupported GPU can fall back to GL even
# when the project requested Forward+ at startup.
var active := RenderingServer.get_current_rendering_method() == "forward_plus"
var balanced := false
var lighter := false
var _city: Node3D

func configure(city: Node3D) -> void:
	_city = city
	# On Parallels GL enabling directional shadow maps can discard the
	# entire opaque pass. The compatibility lens traces short shadows.
	if not active:
		return
	var sun: DirectionalLight3D = city.sun
	sun.shadow_enabled = true
	sun.shadow_bias = 0.075
	sun.shadow_normal_bias = 1.65
	sun.directional_shadow_pancake_size = 35.0
	sun.directional_shadow_fade_start = 0.74
	city.fill.light_volumetric_fog_energy = 0.0

	var env: Environment = city.atmosphere
	env.ssao_enabled = true
	env.ssao_radius = 0.78
	env.ssao_intensity = 2.05
	env.ssao_power = 1.36
	env.ssao_detail = 0.59
	env.ssao_light_affect = 0.19
	env.ssao_sharpness = 0.94
	env.ssil_radius = 3.0
	env.ssil_intensity = 1.08
	env.ssil_sharpness = 0.96
	env.ssil_normal_rejection = 1.2
	env.ssr_depth_tolerance = 0.31
	env.ssr_fade_in = 0.16
	env.ssr_fade_out = 1.65
	# Keep the near volume inside the shadowed area. Distant haze comes from
	# the height-independent fog, and doesn't blur the panoramic sky.
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_detail_spread = 1.66
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_ambient_inject = 0.22
	env.volumetric_fog_temporal_reprojection_amount = 0.69
	env.volumetric_fog_albedo = Color("f9f8ff")
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 0.94
	env.glow_hdr_scale = 1.38
	env.glow_hdr_luminance_cap = 4.0
	_apply_quality()

func set_balanced(enabled: bool) -> void:
	if balanced == enabled and not lighter:
		return
	lighter = false
	balanced = enabled
	if active and is_instance_valid(_city):
		_apply_quality()
		update_weather()

# A transient Auto state within High. Leave the player's choice of rays,
# draw distance, shadow casters, wet SSR, skin lighting and fog intact.
func set_lighter(enabled: bool) -> void:
	if not active or balanced or lighter==enabled or not is_instance_valid(_city):
		return
	lighter = enabled
	_apply_quality()
	update_weather()

func _apply_quality() -> void:
	var two_splits := balanced or lighter
	var sun: DirectionalLight3D = _city.sun
	# Place the first split beyond the chase camera's subject. Blending
	# prevents the runner and front wheels from crossing a hard filter seam.
	sun.directional_shadow_mode = (DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if two_splits
		else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	sun.directional_shadow_max_distance = 46.0 if balanced else (94.0 if lighter else 144.0)
	sun.directional_shadow_split_1 = 0.35 if balanced else (0.18 if lighter else 0.115)
	sun.directional_shadow_split_2 = 0.28
	sun.directional_shadow_split_3 = 0.60
	sun.directional_shadow_blend_splits = true
	RenderingServer.directional_shadow_atlas_set_size(2048 if balanced else (4096 if lighter else 8192), true)
	var shadows := RenderingServer.SHADOW_QUALITY_SOFT_LOW if two_splits else RenderingServer.SHADOW_QUALITY_SOFT_HIGH
	RenderingServer.directional_soft_shadow_filter_set_quality(shadows)
	var ao := RenderingServer.ENV_SSAO_QUALITY_LOW if balanced else (RenderingServer.ENV_SSAO_QUALITY_MEDIUM if lighter else RenderingServer.ENV_SSAO_QUALITY_HIGH)
	RenderingServer.environment_set_ssao_quality(ao, two_splits, 0.5, 1 if two_splits else 3, 19.0, 36.0 if balanced else 74.0)
	_city.atmosphere.ssr_max_steps = 64 if lighter else 112
	_city.atmosphere.ssil_enabled = not balanced
	_city.atmosphere.volumetric_fog_enabled = not balanced

func update_weather() -> void:
	var sun: DirectionalLight3D = _city.sun
	var env: Environment = _city.atmosphere
	var dark: bool = _city.night
	var dusk: bool = _city.golden_hour and not dark
	sun.light_angular_distance = 0.0 if balanced or lighter else (0.64 if dusk else 0.45)
	sun.light_volumetric_fog_energy = 0.72 if dark else (1.55 if dusk else 0.93)
	env.volumetric_fog_anisotropy = 0.52 if dusk else 0.31
	_city.weather.lighting(_city)
	env.glow_intensity = 0.31 if dark else (0.21 if dusk else 0.15)
	reflections()

func reflections()->void:
	if not active:return
	var env:Environment=_city.atmosphere
	env.ssr_enabled = (_city.wet or _city.weather.film>.131) and not balanced
	# Setup occurs before paving is built. Dry asphalt needs no override.
	if _city.lot_asphalt != null:
		_city.asphalt.set_shader_parameter("live_reflections", env.ssr_enabled)
		_city.lot_asphalt.set_shader_parameter("live_reflections", env.ssr_enabled)
