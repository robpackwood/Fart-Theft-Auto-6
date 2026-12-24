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
	g.vehicle_obstacles.clear()
	const Fleet=preload("res://scripts/fleet.gd")
	var center:=Vector3(1.52,0.,11.75)
	var cars:Array[Node3D]=[]
	for i in 15:
		var color:Color=Color(Fleet.COLORS[i]) if i in range(1,10) else g.CORAL if i==10 else Color("5c7f9a")
		var car:Node3D=g.make_car(center,color,false,i if i<10 else 0) if i<11 else g.player_car if i==11 else g.pursuit.team[i-12].car
		car.hide()
		car.position=center
		car.rotation=Vector3.ZERO
		cars.append(car)
	var simulated:bool=g.vehicle_effects.has_method("road_effects")
	for phase:int in [1,3,6]:
		if phase==6:g.city.change_time()
		g.city.weather.select(g.city,g.camera,phase)
		for n in 75:g.art.update_surface_weather(.0167)
		for i:int in ([0,3,6,11] if phase==1 else [1,3,4,5,6,8,9,10,11,13,14] if phase==3 else [11,12]):
			var car:Node3D=cars[i]
			car.show()
			g.current_car=car
			g.vehicle_obstacles.assign([car])
			var ratio:float=car.get_meta("length_ratio",1.)
			var point:=center+Vector3(.0,.351,ratio*2.212)
			var prefix:="p%d-%02d-"%[phase,i]
			car.set_meta("speed",.0)
			g.wind=Vector3(.473,0.,.175)
			car.position=center
			g.camera.position=center+Vector3(0.,.46,6.13)
			g.camera.look_at(point)
			g.vehicle_effects.set_running_lenses(car,g.city.night)
			g.vehicle_effects.brake_lamps(car,phase==6)
			if simulated:
				g.vehicle_effects.manifold.engines.clear()
				g.vehicle_effects.manifold.clouds.clear()
				for frame in 73:g.vehicle_effects.road_effects(g,1./60.)
			await shot(prefix+"low",center+Vector3(-1.57,.354,ratio*2.18+3.091),point,28.)
			await shot(prefix+"pipe",center+Vector3(-1.27,.299,ratio*2.18+1.644),point+Vector3(-.494,-.062,.137),27.)
			if i==11 or i==13:
				await shot(prefix+"drive",center+Vector3(-.371,1.876,6.821),center+Vector3(.0,.854,.002),39.)
				await shot(prefix+"back",center+Vector3(.0,.651,5.976),point+Vector3(.0,.181,.023),30.)
				for frame in 26:
					var speed:=9.5*(frame+1)/60.
					car.set_meta("speed",speed)
					car.position.z-=speed/60.
					if simulated:g.vehicle_effects.road_effects(g,1./60.)
				await shot(prefix+"off",center+Vector3(-3.93,.636,3.273),point+Vector3(.0,.19,-.689),28.)
			car.hide()
	g.current_car=null
	await finish()
