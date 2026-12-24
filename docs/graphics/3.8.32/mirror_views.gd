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
	for car in g.vehicle_obstacles:car.hide()
	var p:=Vector3(1.52,0.,11.75)
	var guests:Array[Node3D]=[]
	for i in [0,2,7,9,10,11]:
		var color:Color=Color("7895a7")
		var model:Node3D=g.make_car(p,color,false,i if i<10 else 0) if i<10 else (g.player_car if i==11 else g.make_car(p,g.CORAL,false))
		model.position=p
		model.rotation=Vector3.ZERO
		model.hide()
		guests.append(model)
	var wardrobe=g.stores.wardrobe
	g.game_time=1.288
	g.player.hide()
	for id in [2]:
		if id:wardrobe.cast_lead(id)
		for i in 6:
			var model:=guests[i]
			model.show()
			var frame:="%02d-%02d-"%[id,i]
			var cab:Node3D=model.get_node("Cockpit")
			cab.set_process(false)
			g.windows_open=true
			if id:
				g.current_car=model
				g.passenger=i==3
				model.set_meta("yaw_rate",.0 if i%2==0 else -.824)
				cab._process(.986)
			else:
				g.current_car=null
				cab._process(.979)
				cab.passenger.mesh=cab.traffic_body
				cab.passenger.position.x=-.434
				cab.passenger.visible=true
				if cab.has_method("traffic_pose"):cab.traffic_pose(.274 if i%2 else -.226,9.,.5)
				cab.opened=1.
				if cab.has_method("traffic_pose"):load("res://scripts/object_values.gd").write(cab.glass,"window_travel",1.)
				else:cab.glass.set_instance_shader_parameter("window_travel",1.)
			await shot(frame+"dash",cab.to_global(Vector3(-.293,1.092,-.29)),cab.to_global(Vector3(0,1.158,-.733)),38.)
			await shot(frame+"paper",cab.to_global(Vector3(-.104,1.119,-.498)),cab.to_global(Vector3(0,1.128,-.733)),36.)
			await shot(frame+"glass",cab.to_global(Vector3(.225,1.239,-2.679)),cab.to_global(Vector3(-.077,1.062,-.545)),23.)
			if i in [0,5]:
				var eye:=cab.to_global(Vector3(-.409,1.135,-.413))
				var aim:=cab.to_global(Vector3(0.,1.217,-.725))
				await shot(frame+"driver",eye,aim,19.)
				g.city.change_time()
				await shot(frame+"night",eye,aim,19.)
				g.city.change_time()
			model.hide()
	g.current_car=null
	await finish()
