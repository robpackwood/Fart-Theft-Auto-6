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
	var p:=Vector3(1.51,.0,11.683)
	g.player.position=p
	var dt:=1./90.
	var models:Array[Node3D]=[]
	for id in [0,2,7,9]:
		var body:Node3D=g.make_car(p,Color("3c6073"),false,id)
		body.hide()
		models.append(body)
	for patrol in g.pursuit.team:
		models.append(patrol.car)
		patrol.car.hide()
	for idx in models.size():
		var car:=models[idx]
		var cab:Node3D=car.get_node("Cockpit")
		cab.set_process(false)
		cab.passenger.mesh=cab.traffic_body
		cab.passenger.position.x=-.434
		cab.passenger.visible=true
		car.show()
		var ratio:float=car.get_meta("length_ratio",1.)
		for curve in [-1.,1.]:
			var frame:="%d-%s-"%[idx,("right" if curve<.0 else "left")]
			var speed:=11.03
			for tick in 77:
				var yaw:float=float(tick-76)*curve*1.087*dt
				car.rotation.y=yaw
				car.position=p+Vector3(cos(yaw)-1.,.0,-sin(yaw))*float(curve)*speed/1.087
				var steer:float=curve*.652
				car.set_meta("road_speed",speed)
				g.game_time=2.207+tick*dt
				g._animate_wheels(car,speed*dt,-steer,dt)
				if idx>=4:cab.patrol_pose(steer,.0,dt)
				elif cab.has_method("traffic_pose"):cab.traffic_pose(steer,speed,dt)
			print("TRAVEL ",frame," ",car.get_meta("body_roll",.0))
			await shot(frame+"front",p+Vector3(-.31,.662,-6.11)*ratio,p+Vector3(.0,.765,.0),24.8)
			await shot(frame+"turn",p+Vector3(2.59*curve,.68,-4.857)*ratio,p+Vector3(.0,.69,-.14),31.4)
			await shot(frame+"side",p+Vector3(-2.74,.88,2.767)*ratio,p+Vector3(-.27,.683,.795),39.6)
		car.hide()
	await finish()
