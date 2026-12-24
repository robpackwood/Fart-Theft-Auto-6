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



# Keep the camera and location fixed to compare attitudes at the
# same speed. Drive the actual handling and suspension integrators.
func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	for other in g.vehicle_obstacles:other.hide()
	g.player.hide()
	g.stores.wardrobe.cast_lead(1)
	g.passenger=false
	g.game_time=1.32
	var p:=Vector3(1.55,.0,11.82)
	var dt:=1./120.
	for id in [0,2,7,10,11]:
		var car:Node3D=g.make_car(p,g.CORAL if id==10 else Color("42658d"),false,id if id<10 else 0) if id!=11 else g.player_car
		car.rotation=Vector3.ZERO
		car.position=p
		car.show()
		var cabin:Node3D=car.get_node("Cockpit")
		cabin.set_process(false)
		g.current_car=car
		var frame:="%02d-"%id
		var ratio:float=car.get_meta("length_ratio",1.)
		for mode:String in ["straight","brake","arc","curb"]:
			car.position=p
			var drive:RefCounted=g.vehicle_effects.control(car)
			var upright:RefCounted=g.vehicle_effects.suspension
			drive.handling=car.get_meta("handling")
			drive.wagon=id==10
			drive.wheelbase=2.58 if id==10 else 2.636*ratio
			if drive.has_method("tune"):drive.tune(id)
			drive.speed=19.
			for i in 72:
				g.game_time+=dt
				drive.steering=.59 if mode=="arc" else .0
				drive.brake=1. if mode=="brake" and i>=39 else .0
				drive.throttle=.12 if mode=="arc" else .0
				drive.turn_distance=drive.advance(dt)
				if mode=="curb":
					car.position.x=2.88+.789*float(i)/71.
					drive.speed=1.28
					drive.steer_angle=-.096
				elif mode=="straight":drive.speed=.0
				drive.travel=drive.speed*dt
				car.set_meta("speed",drive.speed)
				car.set_meta("yaw_rate",drive.yaw_rate)
				upright.pose(car,g.city,drive,dt,null,null,false)
				cabin._process(dt)
			g.vehicle_effects.brake_lamps(car,mode=="brake")
			print("ATTITUDE ",frame,mode," pitch ",car.get_meta("body_pitch")," roll ",car.get_meta("body_roll"))
			var spot:=car.position
			var at:=spot+Vector3(.0,.79,.0)
			if mode in ["straight","brake"]:
				await shot(frame+mode+"-side",spot+Vector3(-5.57,.596,.08)*ratio,at,29.7)
			if mode in ["straight","arc","curb"]:
				await shot(frame+mode+"-front",spot+Vector3(-.37,.662,-5.75)*ratio,at,28.4)
				await shot(frame+mode+"-rear",spot+Vector3(-.38,1.085,6.56)*ratio,at,25.)
			if mode=="curb":
				await shot(frame+mode+"-rubber",spot+Vector3(1.89,.421,-2.356)*ratio,spot+Vector3(.832,.394,-1.32*ratio),43.)
			g.vehicle_effects.release_driver(car)
		car.hide()
	g.current_car=null
	await finish()
