extends SceneTree
# Developer test only. Runs against the signed game's PCK, from an isolated HOME.
# The benchmark step count is independent of frame rate and viewport size.
const SIZE:=Vector2i(2560,1440)
const RATE:=60
const STEPS:=6*RATE
const WEATHER:=["day","sunset","rain","night"]
const FLIGHTS:={
	"island":[Vector3(185.,88.,103.),Vector3(148.,62.,40.),Vector3(17.,25.,-25.),Vector3(4.,16.,-46.),41.],
	"bridge":[Vector3(143.,16.,31.),Vector3(139.,23.,10.),Vector3(117.,17.,-88.),Vector3(121.,24.,-93.),45.],
	"avenue":[Vector3(73.,15.,-40.),Vector3(76.,21.,-29.),Vector3(197.,26.,-36.),Vector3(210.,32.,-45.),53.],
	"roof":[Vector3(-121.,103.,-290.),Vector3(-99.,90.,-304.),Vector3(-80.,95.,-333.),Vector3(-82.,96.,-334.),45.]
}
var waterfront:=OS.get_cmdline_user_args().has("--waterfront")

class Driver extends "res://scripts/gas_city.gd":
	func pressed(key:Key,_button:JoyButton=JOY_BUTTON_INVALID)->bool:
		return key==KEY_W and campaign.tank.active
	func axis(_axis_id:JoyAxis)->float:return .0

var g:Node3D
var file:FileAccess
var view:RID
var train
var report
var weather:=0
var steps:=0
var draws:=0
var last_draw:=0

func submitted()->void:
	draws+=1

func present()->void:
	var now:=Time.get_ticks_usec()
	RenderingServer.force_draw(true,clampf((now-last_draw)*.000001,0.,.1))
	last_draw=now

func _initialize()->void:call_deferred("run")

func setup()->bool:
	if not "/.build-tools/graphics/profiles/" in OS.get_user_data_dir() or DisplayServer.get_name()=="headless":
		push_error("Use docs/graphics/route.sh to isolate game data")
		return false
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.gui_disable_input=true
	for k in 5:await process_frame
	root.size=SIZE
	root.content_scale_size=SIZE
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	for k in 5:await process_frame
	seed(127)
	g=Driver.new() if waterfront else load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.set_meta("render_benchmark",true)
	g.pacing.automatic=false
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	report=g.get_node("RenderReport")
	report.hide()
	report.set_process_input(false)
	view=root.get_viewport_rid()
	root.scaling_3d_scale=1.
	if waterfront:
		Engine.max_fps=0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(view,true)
	# Background windows may simulate without rendering on macOS. Require
	# a submitted frame for each interval, including the warm-up frames.
	RenderingServer.frame_post_draw.connect(submitted)
	RenderingServer.render_loop_enabled=false
	last_draw=Time.get_ticks_usec()
	process_frame.connect(present)
	train=g.metro.tracks[1]
	g.city.weather.hold=1000.
	for k in 12:await process_frame
	print("DATA BUILD ",ProjectSettings.get_setting("application/config/version")," ",RenderingServer.get_video_adapter_name()," ",root.get_texture().get_size()," ",report._driver()," ",report._quality()," vsync ",DisplayServer.window_get_vsync_mode())
	var sync:=DisplayServer.VSYNC_DISABLED if waterfront else DisplayServer.VSYNC_ENABLED
	return Vector2i(root.get_texture().get_size())==SIZE and report._quality()=="High + RT" and DisplayServer.window_get_vsync_mode()==sync

func scene(id:int)->void:
	weather=id
	if weather==1:g.city.toggle_golden_hour()
	if weather==2:
		g.city.change_time()
		g.city.toggle_rain(g.camera)
		g._update_headlights(g.cars[0])

func pose(route:String,t:float)->void:
	if route=="street":
		report._camera(t)
	elif route=="rail":
		var p:Vector3=train.car.global_position
		g.camera.fov=33.
		g.camera.global_position=p+Vector3(24.-5.*t,4.3-3.6*t,8.+7.*t)
		g.camera.look_at(p+Vector3(8.+3.*t,1.12,0.))
	elif FLIGHTS.has(route):
		var leg:Array=FLIGHTS[route]
		g.camera.fov=leg[4]
		g.camera.global_position=leg[0].lerp(leg[1],t)
		g.camera.look_at(leg[2].lerp(leg[3],t))
	elif route=="pier":
		var tank=g.campaign.tank
		var p:Vector3=tank.truck.global_position
		var angle:float=.66+t*2.56
		g.camera.fov=38.
		g.camera.global_position=p+Vector3(7.66*sin(angle),2.13+.46*sin(4.*angle),7.66*cos(angle))
		g.camera.look_at(p+Vector3.UP*(1.237+tank.hull.position.y*.84))
	g.camera.reset_physics_interpolation()

func simulate(route:String,frame:int)->void:
	const dt:=1./RATE
	while steps<frame:
		if route=="pier":
			if steps==282:g.campaign.tank.leap()
			g._process(dt)
			steps+=1
			continue
		g.game_time+=dt
		g._update_wind()
		g._update_traffic(dt)
		g.update_people(dt)
		g.metro.advance(dt)
		g.city.update_storm(dt)
		g.art.update_surface_weather(dt)
		g.city.pose_garden_flowers(g.wind,g.game_time)
		steps+=1
	pose(route,float(frame)/STEPS)
	g.city.update_weather(g.camera,g.wind)

func reset(route:String)->void:
	train.reset(2,1)
	train.advance(train.DWELL+2.86)
	steps=0
	simulate(route,0)

func pass_run(route:String)->void:
	reset(route)
	var started:=Time.get_ticks_usec()
	while Time.get_ticks_usec()-started<1500000:await process_frame
	var rows:=[]
	var times:PackedFloat64Array=[]
	var elapsed:=0
	var first_draw:=draws
	var last_submission:=draws
	var missed:=0
	var previous:=Time.get_ticks_usec()
	started=previous
	while elapsed<6000000:
		await process_frame
		if draws==last_submission:missed+=1
		last_submission=draws
		var now:=Time.get_ticks_usec()
		elapsed=now-started
		var ms:=float(now-previous)*.001
		previous=now
		times.append(ms)
		var t:=mini(STEPS,int(elapsed*RATE/1000000.))
		simulate(route,t)
		rows.append([WEATHER[weather],route,elapsed,ms,RenderingServer.viewport_get_measured_render_time_cpu(view),
			RenderingServer.viewport_get_measured_render_time_gpu(view),float(Time.get_ticks_usec()-now)*.001,
			root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
			root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
	# The OS may request extra redraws. Only time simulation steps, reject
	# any step with no draw, and never count extra redraws as extra frames.
	if missed>0:push_error("Undrawn intervals: %d"%missed)
	for row in rows:file.store_csv_line(PackedStringArray(row))
	file.flush()
	if waterfront:
		var shot:=root.get_texture().get_image()
		if shot.get_size()!=SIZE or shot.save_jpg("user://"+route+".jpg",.965)!=OK:push_error("Missing "+route+" readback")
	var data:Dictionary=report.statistics(times)
	print("DATA ",WEATHER[weather]," ",route," submitted ",draws-first_draw," ",data)

func waterside()->void:
	if not g.city.night:g.city.change_time()
	weather=3
	g.camera.cull_mask=0xfffff
	g.player.hide()
	for route:String in FLIGHTS:await pass_run(route)
	if g.city.night:g.city.change_time()
	weather=0
	g._start_run(true)
	g.game_interface.hide()
	var story=g.campaign
	story.live=true
	story.logbook.start()
	story.logbook.done={"buns":1,"copies":1}
	story.resume_streets()
	story.join("tank")
	var tank=story.tank
	if not tank.active:
		push_error("Could not start North Pier")
		return
	tank.reset(1)
	tank.truck.position.z=-10.
	tank.deck.hide()
	tank.arrows.hide()
	await pass_run("pier")
	if tank.truck.position.z> -78. or tank.air>.001 or tank.health>0:
		push_error("The tank did not complete the jump")

func run()->void:
	if not await setup():
		quit(2)
		return
	file=FileAccess.open("user://route.csv",FileAccess.WRITE)
	file.store_line("weather,route,elapsed_us,ms,render_cpu,gpu,script,draws,triangles,shadow")
	if waterfront:
		await waterside()
	else:
		for id in 3:
			scene(id)
			for route in ["street","rail"]:await pass_run(route)
	file.close()
	process_frame.disconnect(present)
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.45).timeout
	print("PASS route")
	quit()
