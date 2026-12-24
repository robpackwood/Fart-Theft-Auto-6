extends SceneTree

# Run against the export or an isolated development project. These
# checks use game cameras, vehicles, street surfaces and city lighting.
class Driver extends "res://scripts/gas_city.gd":
	var keys:Array=[]
	func pressed(key:Key,_button:JoyButton=JOY_BUTTON_INVALID)->bool:
		return keys.has(key)
	func axis(_axis_id:JoyAxis)->float:
		return .0

var g:Node3D
var failed:=false
func _initialize()->void:call_deferred("run")

func shot(tag:String,eye:Vector3,aim:Vector3,fov:float,bank:=.0)->void:
	g.camera.position=eye
	g.camera.look_at(aim)
	g.camera.fov=fov
	g.camera.rotate_object_local(Vector3.BACK,bank)
	g.view_lens.set_shader_parameter("aperture",.0)
	g.camera.reset_physics_interpolation()
	g.city.update_weather(g.camera,g.wind)
	for i in 6:
		await process_frame
		RenderingServer.force_draw(false,1./30.)
	var image:=root.get_texture().get_image()
	if image.get_size()!=Vector2i(2560,1440) or image.save_jpg("user://"+tag+".jpg",.976)!=OK:failed=true
	print("VIEW ",tag, " ",image.get_size()," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," triangles ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func finish()->void:
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS camera")
	quit(int(failed))

func setup()->bool:
	var version:String=ProjectSettings.get_setting("application/config/version")
	print("VERSION ",version," ",RenderingServer.get_current_rendering_method())
	print("PATH ",OS.get_user_data_dir()," ",ProjectSettings.globalize_path("res://")," test-driver visible ",ResourceLoader.exists("res://tests/test_driver.gd")," release ",OS.has_feature("release"))
	if version not in ["3.8.31","3.8.32"]:
		quit(2)
		return false
	if not '/.build-tools/test-runs/' in OS.get_user_data_dir().simplify_path().replace("\\","/") or DisplayServer.get_name()=="headless":
		quit(2)
		return false
	seed(9673)
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.gui_disable_input=true
	root.size=Vector2i(2560,1440)
	root.content_scale_size=root.size
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	print('Creating test controls')
	g=Driver.new()
	root.add_child(g)
	if not g.has_node("RenderReport"):
		push_error("Game startup failed")
		quit(1)
		return false
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.get_node("RenderReport").set_process_input(false)
	g.get_node("RenderReport").hide()
	g.pacing.automatic=false
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.camera.cull_mask=0xfffff
	g.player.hide()
	return true



func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	for other in g.vehicle_obstacles:other.hide()
	g.player.hide()
	g.windows_open=true
	g.passenger=false
	var model:Node3D=g.make_car(Vector3(1.52,0.,11.75),Color("687d91"),false,0)
	var cab:Node3D=model.get_node("Cockpit")
	cab.set_process(false)
	model.rotation=Vector3.ZERO
	var dt:=1./60.
	for id in [0,1,2]:
		if id:
			g.current_car=model
			g.stores.wardrobe.cast_lead(id)
		else:
			cab.passenger.mesh=cab.traffic_body
			cab.passenger.position.x=-.434
			cab.passenger.visible=true
			cab.opened=1.
			if cab.has_method("traffic_pose"):load("res://scripts/object_values.gd").write(cab.glass,"window_travel",1.)
			else:cab.glass.set_instance_shader_parameter("window_travel",1.)
		for pose:String in ["steady","left","right","check","brake"]:
			for i in 48:
				var turn:float=.94 if pose=="left" else (-.94 if pose=="right" else .0)
				var speed:float=14.-minf(2.75,maxf(.0,float(i-31)*.18)) if pose=="brake" else (-3. if pose=="check" else 14.)
				g.game_time=1.12+dt*i
				model.set_meta("speed",speed)
				model.set_meta("yaw_rate",turn)
				if id:cab._process(dt)
				elif cab.has_method("traffic_pose"):cab.traffic_pose(turn,speed,dt)
			var frame:="%d-"%id+pose
			var eye:=cab.to_global(Vector3(-.429,1.168,-.887))
			var mark:=cab.to_global(Vector3(-.434,1.128,-.354))
			await shot(frame+"-face",eye,mark,33.)
			if pose in ["steady","left","check"]:
				await shot(frame+"-rim",cab.to_global(Vector3(.077,1.128,-.71)),cab.to_global(Vector3(-.441,1.022,-.454)),48.)
			if pose in ["steady","left","right"]:
				await shot(frame+"-hood",cab.to_global(Vector3(-.543,1.271,-2.071)),cab.to_global(Vector3(-.434,1.078,-.378)),17.)
	if cab.has_method("_guest_pose"):
		g.passenger=true
		model.set_meta("yaw_rate",.0)
		model.set_meta("speed",.0)
		for pose:String in ["quiet","talk","air"]:
			cab.rider.finish.set_shader_parameter("speech",Vector4(.31,.22,.08,.21) if pose=="talk" else Vector4.ZERO)
			g.cabin=84. if pose=="air" else .0
			for i in 64:
				g.game_time+=dt
				cab._process(dt)
			await shot("guest-"+pose,cab.to_global(Vector3(.019,1.161,-.897)),cab.to_global(Vector3(.129,1.083,-.326)),66.)
			await shot("guest-"+pose+"-hood",cab.to_global(Vector3(.104,1.268,-2.109)),cab.to_global(Vector3(.0,1.066,-.31)),26.)
	g.current_car=null
	await finish()
