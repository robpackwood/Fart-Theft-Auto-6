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
	for car in g.vehicle_obstacles:car.hide()
	const Fleet=preload("res://scripts/fleet.gd")
	var p:=Vector3(1.52,0.,11.75)
	var lineup:Array[Node3D]=[]
	for i in 12:
		var color:Color=Color(Fleet.COLORS[i]) if i in range(1,10) else g.CORAL if i==10 else Color("5c7f9a")
		var car:Node3D=g.make_car(p,color,false,i if i<10 else 0) if i<11 else g.player_car
		car.hide()
		car.position=p
		car.rotation=Vector3.ZERO
		lineup.append(car)
	for i in 3:await process_frame
	for time in ["day","night"]:
		if time=="night":g.city.change_time()
		for i:int in [0,1,2,3,4,5,6,7,8,9,10,11]:
			var car:Node3D=lineup[i]
			var cab:Node3D=car.get_node("Cockpit")
			var frame:String=time+"%02d-"%i
			var ratio:float=car.get_meta("length_ratio")
			var h:float=cab.position.y+.742
			var aim:=p+Vector3(0.,h,-.13)
			car.show()
			cab.set_process(false)
			g.vehicle_effects.set_running_lenses(car,time=="night")
			if time=="day":
				await shot(frame+"front",p+Vector3(-3.246,1.188,-5.134)*ratio,aim,31.)
				if i==10:await shot(frame+"hatch",p+Vector3(2.217,1.762,4.5),p+Vector3(.0,h,.897),32.)
				g.boarding.door.open(car,-1.)
				g.boarding.door.move(.994)
				await shot(frame+"door",p+Vector3(-2.86,h+.769,1.453)*ratio,p+Vector3(-.577,h+.04,-.289),43.)
				await shot(frame+"sill",p+Vector3(-1.664,h+.439,.033),cab.to_global(Vector3(.247,.881,-.584)),44.)
				await shot(frame+"row",cab.to_global(Vector3(-.338,1.076,-.592)),cab.to_global(Vector3(.381,.894,.526)),68.)
				g.boarding.door.release()
			elif i not in [2,3,4,7,9,10]:car.hide();continue
			if cab.has_method("traffic_pose"):cab.traffic_pose(.0,18.26,1.)
			await shot(frame+"dash",cab.to_global(Vector3(-.064,1.131,-.371)),cab.to_global(Vector3(-.172,.828,-.947)),75.)
			if time=="day" and i in [0,1,7,9,10,11]:
				g.current_car=car
				car.set_meta("yaw_rate",-.794)
				cab._process(.722)
				g.windows_open=true
				cab._process(.95)
				await shot(frame+"hands",cab.to_global(Vector3(.07,1.166,-.381)),cab.to_global(Vector3(-.443,.886,-.719)),60.)
				await shot(frame+"driver",cab.to_global(Vector3(-1.476,1.063,-.524)),cab.to_global(Vector3(-.31,1.,-.56)),43.)
				g.current_car=null
				g.windows_open=false
				cab._process(.98)
			car.hide()
	await finish()
