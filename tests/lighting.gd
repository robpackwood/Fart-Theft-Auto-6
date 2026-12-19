extends SceneTree

# Run against both rendering methods. This checks the live scene resources
# and material switches. A headless run cannot measure GPU output or timing.
const Driver := preload("res://tests/test_driver.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ", label)
	else:
		failures += 1
		push_error("FAIL " + label)

func casters(node: Node) -> int:
	var count := 0
	if node is GeometryInstance3D and node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		count += 1
	for child in node.get_children():
		count += casters(child)
	return count

func matches_reflections(city: Node3D, expected: bool) -> bool:
	for surface: ShaderMaterial in [city.asphalt, city.lot_asphalt]:
		# An unmodified material uses the shader's false default.
		if (surface.get_shader_parameter("live_reflections") == true) != expected:
			return false
	return city.atmosphere.ssr_enabled == expected

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var method := RenderingServer.get_current_rendering_method()
	print("Lighting method ", method)
	var requested := method
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--expected-renderer="):
			requested = option.trim_prefix("--expected-renderer=")
	check(method == requested and method in ["forward_plus", "gl_compatibility"], "Requested rendering method is active")
	var forward := method == "forward_plus"
	seed(127)
	var game := Driver.new()
	root.add_child(game)
	game.set_process(false)
	var toggle := InputEventKey.new()
	toggle.keycode = KEY_Q
	toggle.pressed = true
	if forward:
		check(game.get_meta("quality_name","") == "High" and root.msaa_3d == Viewport.MSAA_2X, "A new Forward+ profile starts with the High preset")
		toggle.meta_pressed = true
		game._unhandled_input(toggle)
		check(not game.city.forward_lighting.balanced, "Command-Q never toggles the quality preset")
		toggle.meta_pressed = false
		game._unhandled_input(toggle)
		var prefs := ConfigFile.new()
		check(game.city.forward_lighting.balanced and root.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(root.scaling_3d_scale,0.78), "Q switches the lighting and internal 3D resolution together")
		check(prefs.load("user://graphics.cfg") == OK and prefs.get_value("graphics","balanced",false), "Quality is persisted outside campaign files")
		game._unhandled_input(toggle)
		check(not game.city.forward_lighting.balanced and is_equal_approx(root.scaling_3d_scale,1.0), "A second Q restores native 3D resolution")
	else:
		game._unhandled_input(toggle)
		check(not FileAccess.file_exists("user://graphics.cfg"), "GL keeps its existing quality settings")
	game._start_tour()
	var city := game.city
	var lights = city.forward_lighting
	var sky: Environment = city.atmosphere
	var sun: DirectionalLight3D = city.sun
	var stage = game.wedding.tour.show_art
	lights.set_balanced(false)
	check(lights.active == forward, "City lighting follows the active renderer")
	check(sun.shadow_enabled == forward and not city.fill.shadow_enabled, "Only the Forward+ sun needs real shadow cascades")
	check(sky.ssao_enabled == forward and sky.volumetric_fog_enabled == forward,
		"Full atmosphere and contact occlusion respect renderer support")
	check(city.street_shadows.prints.is_empty() == forward, "Only Compatibility bakes a street shadow map")
	var visible_stage := casters(stage.stage)
	var radio := casters(stage.stereo)
	check((visible_stage > 4 and radio > 0) if forward else (visible_stage == 0 and radio == 0),
		"Stage and car stereo use the selected shadow path")
	check(casters(game.player) > 0 and casters(game.cars[0]) > 0, "Runner and car have shadow casting geometry")
	check(matches_reflections(city, false), "Dry streets skip screen space reflections")
	var panoramas: ShaderMaterial = sky.sky.sky_material
	var clear: Texture2D = panoramas.get_shader_parameter("plate")
	check(clear != null and clear.get_width() == 4096,"A full-resolution HDR sky feeds the reflection environment")
	var daylight: float = sun.light_energy
	var high_distance := sun.directional_shadow_max_distance
	var dry_haze := sky.fog_density
	if forward:
		check(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			and sun.directional_shadow_blend_splits, "Full shadows use four blended cascades")
		check(sky.volumetric_fog_length <= high_distance and city.fill.light_volumetric_fog_energy == 0.0,
			"The sun lights the near fog volume inside the shadow range")
	city.toggle_rain(game.camera)
	check(panoramas.get_shader_parameter("plate") != clear, "Storm panorama follows the weather")
	check(city.wet and sky.fog_density > dry_haze and sun.light_energy < daylight, "Rain thickens haze and softens direct sun")
	check(matches_reflections(city, forward), "Reflections and wet pavement agree on the full quality path")
	if forward:
		var p: RefCounted = game.pacing
		for i in 18:p.review(100.,115.)
		p.apply(root,lights)
		check(lights.lighter and not lights.balanced and matches_reflections(city,true)
			and sky.ssil_enabled and sky.volumetric_fog_enabled and sky.ssr_max_steps==64
			and sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			and sky.volumetric_fog_length<=sun.directional_shadow_max_distance,
			"Auto eases shadow and SSR cost while keeping live rain reflections and indirect light")
		game._toggle_scaling()
		check(not lights.lighter and sky.ssr_max_steps==112 and matches_reflections(city,true)
			and is_equal_approx(root.scaling_3d_scale,1.) and is_equal_approx(sun.directional_shadow_max_distance,high_distance),
			"Fixed High restores full shadows, reflections and resolution together")
		game._toggle_scaling()
		for i in 18:p.review(100.,115.)
		p.apply(root,lights)
	else:
		lights.set_lighter(true)
		check(not lights.lighter,"A fallback to GL ignores Forward+ adaptation")
	lights.set_balanced(true)
	check(not lights.lighter and not sky.volumetric_fog_enabled and matches_reflections(city, false),
		"Balanced rain restores material reflections and simpler fog")
	if forward:
		check(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			and sun.directional_shadow_max_distance < high_distance,
			"Balanced shadows cover a shorter range in two cascades")
	city.change_time()
	check(city.night and not sky.volumetric_fog_enabled and matches_reflections(city, false),
		"Changing to night preserves balanced effects")
	lights.set_balanced(false)
	check(matches_reflections(city, forward) and sky.volumetric_fog_enabled == forward
		and is_equal_approx(sun.directional_shadow_max_distance, high_distance),
		"Switching back to full recovers wet night settings")
	city.toggle_rain(game.camera)
	var moon := sun.rotation
	city.toggle_golden_hour()
	check(city.golden_hour and not city.night and not city.wet and sun.rotation != moon
		and matches_reflections(city, false), "Sunset moves the sun and restores dry materials")
	# A temporary flash must not turn expensive effects back on or leave
	# the sky at its peak exposure when the storm ends.
	for cycle in 2:
		lights.set_balanced(true)
		city.toggle_rain(game.camera)
		city.update_storm(16.04)
		lights.set_balanced(false)
		city.update_storm(0.16)
		city.toggle_rain(game.camera)
	city.toggle_golden_hour()
	check(matches_reflections(city, false) and sky.volumetric_fog_enabled == forward
		and sky.ssao_enabled == forward and is_equal_approx(sun.light_energy, daylight),
		"Weather and quality switches leave no stale storm effects")
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	if failures == 0:
		print("PASS lighting")
	quit(failures)
