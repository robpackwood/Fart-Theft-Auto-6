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

func signs_follow_sky(city: Node3D) -> bool:
	var art:RefCounted=city.boulevard
	for finish:ShaderMaterial in [art._flight_finish, art._neon_finish, art._diner_finish, art.cabinet_finish, art.cooling, city.diner_trim.finish]:
		if finish.get_shader_parameter("night")!=city.night or finish.get_shader_parameter("wet")!=city.wet:
			return false
	for finish:ShaderMaterial in [city.island.suburbs.paint,city.island.suburbs.joinery,city._frontage._attic.material]:
		if finish.get_shader_parameter("wet")!=city.wet:return false
	if city.independent_windows.cases.get_shader_parameter("wet")!=city.wet:return false
	if city.shopfronts.entrances.material.get_shader_parameter("wet")!=city.wet:return false
	for finish:ShaderMaterial in city.billboard_panels.values()+city.independent_windows.finishes.values():
		if finish.get_shader_parameter("night")!=city.night or finish.get_shader_parameter("wet")!=city.wet:return false
	for facade:ShaderMaterial in city._facade_materials.values():
		if facade.shader==preload("res://scripts/stoneware.gdshader") and facade.get_shader_parameter("wet")!=city.wet:return false
	return true

# Capture the physical lighting independently of the street lamp timers.
func exposure(city: Node3D, minute: float) -> PackedFloat32Array:
	city.set_clock(minute)
	var a: DirectionalLight3D = city.sun
	var b: DirectionalLight3D = city.fill
	var env: Environment = city.atmosphere
	var values := PackedFloat32Array([a.light_energy, b.light_energy, env.ambient_light_energy,
		env.fog_density * 1000., env.volumetric_fog_density * 1000., a.light_volumetric_fog_energy,
		env.volumetric_fog_anisotropy, env.glow_intensity, env.glow_hdr_threshold,
		env.adjustment_contrast, env.adjustment_saturation, a.shadow_opacity, a.shadow_blur])
	for tint: Color in [a.light_color, b.light_color, env.ambient_light_color, env.fog_light_color,
		city.skyline_buildings.get_shader_parameter("haze"), city.skyline_buildings.get_shader_parameter("horizon")]:
		values.append_array([tint.r, tint.g, tint.b])
	return values

func transitions(city: Node3D, camera: Camera3D) -> void:
	var weather: RefCounted = city.weather
	for phase in [weather.CLEAR, weather.STORM]:
		weather.select(city, camera, phase)
		for minute: float in [city.MORNING, city.SUNSET, city.NIGHTFALL]:
			var before := exposure(city, minute - .02)
			var after := exposure(city, minute)
			var delta := 0.
			for i in before.size():
				delta = maxf(delta, absf(before[i] - after[i]))
			check(delta < .001, "Continuous lighting at minute %d in front %d, largest step %.6f" % [minute, phase, delta])
			check(city.night == (minute == city.NIGHTFALL), "Lamp schedule follows the clock")
		var day := exposure(city, city.NIGHTFALL - 20.)
		var middle := exposure(city, city.NIGHTFALL - 10.)
		var night := exposure(city, city.NIGHTFALL)
		check(day[0] > middle[0] and middle[0] > night[0], "Key light eases through twilight")
		if city.forward_lighting.active:
			check(day[11] > middle[11] and middle[11] > night[11], "Shadow strength follows the light")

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

func shop_lights(city: Node3D, forward: bool) -> void:
	var spill = city.window_spill
	var corner := Vector3(57.5,2.,-51.2)
	spill.update(city,corner)
	var count := 0
	var warm := false
	var neon := false
	var ids := []
	for lamp:SpotLight3D in spill.fixtures:
		ids.append(lamp.get_instance_id())
		if not lamp.visible:continue
		count+=1
		if lamp.position.distance_to(corner)>4.:continue
		var hue:=lamp.light_color
		if hue.r>hue.g*2. and hue.b>hue.g*2.:neon=true
		if hue.r>hue.b and hue.g>hue.b:warm=true
		check(lamp.light_energy>.2 and -lamp.basis.z.z>.85 and not lamp.shadow_enabled,
			"Broad shop light reaches the sidewalk without another shadow map")
	check(neon and warm and count>=2 and count<=(24 if forward else 12),"Arcade sign and warm display cast separate pools")
	spill.supply=Vector4(1.,1.,1.,0.)
	spill.update(city,corner)
	check(spill.fixtures.all(func(lamp):return not lamp.visible),"Street circuit alone leaves store lighting off")
	check(spill.room_power(Vector3(103.22,0,119.37))==1. and spill.room_power(corner)==.0,
		"Only the deli counter is lit before the final circuit")
	spill.supply.w=.29
	check(spill.room_power(Vector3(126.,1.,115.))==1. and spill.room_power(Vector3(-145.,1.,-155.))==.0,
		"The advancing front lights nearby counters before the far districts")
	spill.supply=Vector4(0.,1.,1.,1.)
	var bay:Vector2i=city.island.courts.deliveries.keys()[0]
	var dock=spill.blocks[bay].back()
	spill.update(city,dock.at)
	var fixture:SpotLight3D=spill.fixtures[spill.nearby.find(dock)]
	check(fixture.visible and fixture.rotation.x<-1. and fixture.light_energy>2.,"Loading bay light reaches the ground from under the canopy")
	spill.update(city,Vector3(0,181,0))
	check(spill.fixtures.all(func(lamp):return not lamp.visible),"Aerial views retire the local display lights")
	spill.update(city,corner)
	check(spill.fixtures.map(func(lamp):return lamp.get_instance_id())==ids and spill.fixtures[0].visible,"Returning to the block reuses the same pool")

func check_car_materials(game:Node3D) -> void:
	var paint:ShaderMaterial = game.art.vehicle_paint(Color("486ade"))
	var source := preload("res://scripts/object_values.gd").Source.new(paint)
	var copy := paint.duplicate() as ShaderMaterial
	source.copies[copy] = {&"body_finish":Vector4.ONE}
	var original:Dictionary = {}
	for key:StringName in source.keys:
		original[key] = paint.get_shader_parameter(key)
	game.city.toggle_rain(game.camera)
	game.city.change_time()
	source.sync()
	var same := true
	for key:StringName in source.keys:
		if key!=&"body_finish" and copy.get_shader_parameter(key)!=paint.get_shader_parameter(key):
			same=false
	check(same and copy.get_shader_parameter("wet")!=original[&"wet"] and copy.get_shader_parameter("night")!=original[&"night"],"Paint copies follow weather and night lighting")
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		check(source.watched.size()==6 and source.keys.size()>source.watched.size(),"GL polls only the live fleet paint values")
	game.city.change_time()
	game.city.toggle_rain(game.camera)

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
		check(game.get_meta("quality_name","") == "High" and root.msaa_3d == Viewport.MSAA_4X,
			"A new Forward+ profile starts with four samples on High")
		check(root.screen_space_aa==Viewport.SCREEN_SPACE_AA_FXAA and not root.use_taa,"Filter thin specular edges without temporal history")
		check(root.anisotropic_filtering_level == Viewport.ANISOTROPY_16X and root.texture_mipmap_bias < 0.,
			"Native High retains finer mip levels and filters oblique street surfaces")
		var output: RefCounted = game.pacing
		check(is_equal_approx(output.render_scale(Vector2i(3840,2160)),2./3.) and
			is_equal_approx(output.render_scale(Vector2i(2560,1440)),1.) and
			is_equal_approx(output.render_scale(Vector2i(1600,900)),1.),"Auto targets 1440p on a large output and preserves smaller windows")
		var retina:Vector2i=output.fit_canvas(Vector2i(3024,1896),Vector2i(1280,720))
		check(retina==Vector2i(3024,1701) and output.fit_canvas(Vector2i(3440,1440),Vector2i(1280,720))==Vector2i(2560,1440),
			"Remove letterbox and pillarbox bars from the world pixel budget")
		check(Vector2i((Vector2(retina)*output.render_scale(retina)).round())==Vector2i(2560,1440),
			"A letterboxed Retina canvas reaches the full 1440p budget")
		output.automatic = false
		check(is_equal_approx(output.render_scale(Vector2i(3840,2160)),1.),"Fixed High is native at 4K")
		output.automatic = true
		toggle.meta_pressed = true
		game._unhandled_input(toggle)
		check(not game.city.forward_lighting.balanced, "Command-Q never toggles the quality preset")
		toggle.meta_pressed = false
		game._unhandled_input(toggle)
		var prefs := ConfigFile.new()
		check(game.city.forward_lighting.balanced and root.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(root.scaling_3d_scale,0.78), "Q switches the lighting and internal 3D resolution together")
		check(root.anisotropic_filtering_level == Viewport.ANISOTROPY_4X and is_zero_approx(root.texture_mipmap_bias),
			"Balanced restores the lighter filter and leaves mip selection to FSR")
		check(prefs.load("user://graphics.cfg") == OK and prefs.get_value("graphics","balanced",false), "Quality is persisted outside campaign files")
		game._unhandled_input(toggle)
		check(not game.city.forward_lighting.balanced and is_equal_approx(root.scaling_3d_scale,1.0)
			and root.msaa_3d == Viewport.MSAA_4X, "A second Q restores native 3D resolution and four samples")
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
	check((city.street_shadows.atlas == null) == forward, "Only Compatibility needs a projected elevation pass")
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
	var high_steps := sky.ssr_max_steps
	if forward:
		check(high_steps==52 and sky.ssr_depth_tolerance<.25,"High uses short screen rays with tighter object intersections")
	var dry_haze := sky.fog_density
	if forward:
		check(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			and sun.directional_shadow_blend_splits, "Full shadows use four blended cascades")
		check(sky.volumetric_fog_length <= high_distance and city.fill.light_volumetric_fog_energy == 0.0,
			"The sun lights the near fog volume inside the shadow range")
	city.toggle_rain(game.camera)
	for paint:ShaderMaterial in game.metro.station_paints:
		check(paint.get_shader_parameter("wet")==true,"Both lines have wet station materials")
	check(game.metro.ironwork.get_shader_parameter("wet")==true,"Rain wets the elevated track and supports")
	check(panoramas.get_shader_parameter("plate") != clear, "Storm panorama follows the weather")
	check(city.wet and sky.fog_density > dry_haze and sun.light_energy < daylight, "Rain thickens haze and softens direct sun")
	check(matches_reflections(city, forward), "Reflections and wet pavement agree on the full quality path")
	if forward:
		var p: RefCounted = game.pacing
		for i in 18:p.review(100.,115.)
		p.apply(root,lights)
		check(is_zero_approx(root.texture_mipmap_bias), "Auto scaling avoids a second mip adjustment during upscaling")
		check(lights.lighter and not lights.balanced and matches_reflections(city,true)
			and sky.ssil_enabled and sky.volumetric_fog_enabled and sky.ssr_max_steps==36
			and sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			and sky.volumetric_fog_length<=sun.directional_shadow_max_distance,
			"Auto eases shadow and SSR cost while keeping live rain reflections and indirect light")
		game._toggle_scaling()
		check(root.texture_mipmap_bias < 0., "Fixed High restores native texture detail")
		check(not lights.lighter and sky.ssr_max_steps==high_steps and matches_reflections(city,true)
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
	shop_lights(city,forward)
	check(signs_follow_sky(city), "Shop signs, rooftop sculptures and The Draft follow the storm at night")
	check(city.night and not sky.volumetric_fog_enabled and matches_reflections(city, false),
		"Changing to night preserves balanced effects")
	lights.set_balanced(false)
	check(matches_reflections(city, forward) and sky.volumetric_fog_enabled == forward
		and is_equal_approx(sun.directional_shadow_max_distance, high_distance),
		"Switching back to full recovers wet night settings")
	if forward:
		check(not sky.ssil_enabled and not sun.shadow_enabled and sky.ssr_max_steps==44,
			"Overcast night keeps reflections and removes the occluded moon")

	city.toggle_rain(game.camera)
	if forward:check(sun.shadow_enabled and sky.ssil_enabled and sky.ssr_max_steps==high_steps,"Clear skies restore moon and bounce light")
	for paint:ShaderMaterial in game.metro.station_paints:
		check(paint.get_shader_parameter("wet")==false,"Both lines return to dry station materials")
	check(game.metro.ironwork.get_shader_parameter("wet")==false,"The railway returns to its dry finish")
	var moon := sun.rotation
	city.toggle_golden_hour()
	check(signs_follow_sky(city), "The Draft and the streets below return to dry sunset finishes")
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
		check(city.weather.discharge.visible,"Quality switch preserves a live flash")
		city.toggle_rain(game.camera)
	city.toggle_golden_hour()
	check(matches_reflections(city, false) and sky.volumetric_fog_enabled == forward
		and sky.ssao_enabled == forward and is_equal_approx(sun.light_energy, daylight),
		"Weather and quality switches leave no stale storm effects")
	check(not city.weather.discharge.visible,"Manual weather changes interrupt the flash")
	transitions(city, game.camera)
	check_car_materials(game)
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	if failures == 0:
		print("PASS lighting")
	quit(failures)
