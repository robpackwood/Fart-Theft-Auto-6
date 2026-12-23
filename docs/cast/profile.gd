extends SceneTree
# Fixed camera path. Compare isolated cost changes using the same resident
# pool, weather and native pixel count. The release benchmark stays untouched.
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var base:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not OS.get_user_data_dir().simplify_path().begins_with(base+"/"):
		quit(2)
		return
	seed(127)
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.size=Vector2i(2560,1440)
	root.content_scale_size=root.size
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.game_interface.title_screen.hide()
	g.set_meta("render_benchmark",true)
	g.pacing.automatic=false
	g.pacing.resize(root)
	var street=g.get_node("RenderReport")
	street.hide()
	var env:Environment=g.city.atmosphere
	var sun:DirectionalLight3D=g.city.sun
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	g._update_headlights(g.cars[0])
	var lights=g.city.forward_lighting
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var deep:bool="cost" in OS.get_cmdline_user_args()
	var modes:=["base","ao","shadow","ssr","lod","mix","base2"]
	if deep: modes=["baseline","shadowless","noSSR","noGI","noFog","noMSAA","combo","repeat"]
	for mode in modes:
		lights._apply_quality()
		lights.update_weather()
		if mode in ["shadow","mix"]:
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			sun.light_angular_distance=.0
			sun.directional_shadow_max_distance=96.
		if mode in ["ao","mix"]:
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM,true,.5,1,18.,46.)
			RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM,true,.5,1,25.,48.)
		if mode in ["ssr","mix"]: env.ssr_max_steps=52
		root.mesh_lod_threshold=2.1 if mode in ["lod","mix"] else 1.82
		if deep:
			sun.shadow_enabled = mode not in ["shadowless","combo"]
			if mode=="noSSR":env.ssr_enabled=false
			if mode=="noGI":env.ssil_enabled=false
			if mode=="noFog":env.volumetric_fog_enabled=false
			root.msaa_3d=Viewport.MSAA_DISABLED if mode in ["noMSAA","combo"] else Viewport.MSAA_2X
		var last:int=0
		var samples:=PackedFloat64Array()
		var gpu:=.0
		var tris:=0
		for frame in range(-84,215):
			street._camera(maxf(.0,float(frame)/215.))
			var dt:=1./60.
			g.game_time+=dt
			g._update_wind()
			g._update_traffic(dt)
			g.update_people(dt)
			g.city.update_storm(dt)
			g.city.update_weather(g.camera,g.wind)
			g.art.update_surface_weather(dt)
			g.city.pose_garden_flowers(g.wind,g.game_time)
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			if frame>=0:
				samples.append((now-last)*.001)
				gpu+=RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
				tris+=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			last=now
		print("DATA ",mode," %.2f GPU %.2f M "%[gpu/samples.size(),tris*.000001/samples.size()],street.statistics(samples))
	g.sound.suspend()
	g.queue_free()
	await process_frame
	quit()
