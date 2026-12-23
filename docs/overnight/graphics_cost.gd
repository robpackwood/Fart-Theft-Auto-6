extends "res://docs/overnight/fleet.gd"

var target:RID
var stream:FileAccess
var windows:Array
var weather:String
var spray:MultiMeshInstance3D

func select_feature(key:String,enabled:bool)->void:
	match key:
		"shadows":g.city.sun.shadow_enabled=enabled
		"reflections":g.city.atmosphere.ssr_enabled=enabled
		"tracing":g.city.island.set_tracing(enabled)
		"windows":
			for item in windows:item.visible=enabled
		"rain":g.city.rain_sheets.visible=enabled
		"spray":spray.visible=enabled
		"traffic":
			for car in g.traffic:car.visible=enabled
		"indirect":g.city.atmosphere.ssil_enabled=enabled
		"fog":g.city.atmosphere.volumetric_fog_enabled=enabled

func measure(key:String,enabled:bool)->void:
	select_feature(key,enabled)
	# The camera, city and traffic stay fixed during each ABBA comparison.
	# Throw out shader compilation and flush frames after toggling visibility.
	for i in 24:
		RenderingServer.force_draw(false,1./60.)
		await process_frame
	var samples:=[]
	var cpu:=[]
	var gpu:=[]
	var t0:=Time.get_unix_time_from_system()
	for i in 78:
		var t:=Time.get_ticks_usec()
		RenderingServer.force_draw(false,1./60.)
		await process_frame
		samples.append((Time.get_ticks_usec()-t)*.001)
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(target))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(target))
	var t1:=Time.get_unix_time_from_system()
	for a in [samples,cpu,gpu]:a.sort()
	stream.store_csv_line(PackedStringArray([weather,key,int(enabled),t0,t1,samples[39],cpu[39],gpu[39],
		root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]))
	stream.flush()

func run()->void:
	if not setup():return
	g.get_node("RenderReport")._camera(.409)
	g.camera.reset_physics_interpolation()
	for i in 10:await process_frame
	target=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(target,true)
	RenderingServer.render_loop_enabled=false
	windows=g.find_children("UpperCasements","MultiMeshInstance3D",true,false)
	spray=g.vehicle_effects.get_node("TireSpray")
	stream=FileAccess.open("user://paired.csv",FileAccess.WRITE)
	stream.store_line("weather,feature,enabled,start,end,ms,cpu,gpu,draws,triangles,shadows")
	for light in ["day","rain"]:
		weather=light
		if light=="rain":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
			g._update_headlights(g.cars[0])
			for i in 72:
				g.vehicle_effects._spray(Vector3(1.8+float(i%2)*1.6,0.,-5.+i*.057),Vector3.BACK,g.camera,.8)
			g.vehicle_effects.droplets.advance(.17)
		g.city.update_weather(g.camera,g.wind)
		var keys:=["shadows","traffic","tracing","windows","indirect","fog"] if light=="day" else ["reflections","traffic","tracing","windows","rain","spray","fog"]
		for feature in keys:
			for flag in [true,false,false,true]:
				await measure(feature,flag)
			print("DATA ",light," ",feature)
	stream.close()
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	print("PASS feature pairs")
	quit()
