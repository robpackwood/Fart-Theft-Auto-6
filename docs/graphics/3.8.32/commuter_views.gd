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
	var p:=Vector3(1.61,.0,11.75)
	var dt:=1./60.
	for k:int in [0,1,2,12]:
		var car:Node3D=g.make_car(p,Color("687d91"),false,0) if k<12 else g.pursuit.team[0].car
		car.rotation=Vector3.ZERO
		car.position=p
		car.show()
		var cab:Node3D=car.get_node("Cockpit")
		cab.set_process(false)
		var tag:="seat%02d-"%k
		if k<12:
			g.current_car=car
			g.passenger=true
			g.stores.wardrobe.cast_lead(2)
			for n in 42:
				g.game_time=1.21+dt*n
				cab._process(dt)
			if k<6 or k==10:
				await shot(tag+"lap",cab.to_global(Vector3(-.012,1.091,-.989)),cab.to_global(Vector3(.387,.981,-.317)),45.)
				await shot(tag+"detail",cab.to_global(Vector3(.23,1.016,-.735)),cab.to_global(Vector3(.442,.987,-.339)),45.)
				await shot(tag+"hood",cab.to_global(Vector3(.104,1.268,-2.109)),cab.to_global(Vector3(.0,1.066,-.31)),26.)
			cab.driver.hide()
			if cab.head:cab.head.hide()
			g.current_car=null
		cab.passenger.mesh=cab.traffic_body
		cab.passenger.position.x=-.434
		cab.passenger.visible=true
		cab.opened=1.
		if cab.has_method("traffic_pose"):
			load("res://scripts/object_values.gd").write(cab.glass,"window_travel",1.)
			for n in 40:cab.traffic_pose(.45,13.,dt)
		else:cab.glass.set_instance_shader_parameter("window_travel",1.)
		await shot(tag+"traffic",cab.to_global(Vector3(-.556,1.164,-1.022)),cab.to_global(Vector3(-.434,1.022,-.354)),39.)
		if k in [0,1,2,3,4,5,12]:
			await shot(tag+"drive",cab.to_global(Vector3(.112,1.111,-.786)),cab.to_global(Vector3(-.429,1.002,-.391)),51.)
			await shot(tag+"side",cab.to_global(Vector3(-1.242,1.181,-.588)),cab.to_global(Vector3(-.434,1.004,-.316)),37.)
		car.hide()
	g.current_car=null
	await finish()
