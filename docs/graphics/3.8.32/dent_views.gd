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
	for person in g.people:person.hide()
	var p:=Vector3(.88,0.,13.5)
	for i in [1,0,4,7,11,13]:
		var car:Node3D
		if i==11:car=g.player_car
		elif i==13:car=g.pursuit.team[1].car
		else:car=g.make_car(p,Color("526f99") if i!=4 else Color("b04125"),false,i)
		car.position=p
		car.rotation=Vector3.ZERO
		car.show()
		var tag:="%02d-"%i
		var length:float=car.get_meta("length_ratio",1.)
		g.vehicle_effects.set_running_lenses(car,true)
		g.vehicle_effects.brake_lamps(car,true)
		var aim:=p+Vector3(.0,.86,.02)
		for side:int in [1,-1]:
			var name:=tag+("aft" if side>0 else "nose")
			var at:=p+Vector3(-.619,.687,2.19*side*length)
			if i==1 and side>0:at=p+Vector3(.345,.58,2.20)
			var eye:=p+Vector3(-3.437,1.38,5.221*side)*length
			var close:=p+Vector3(-.921,1.029,4.271*side)*length
			var down:=p+Vector3(.0,.729,2.15*side*length)
			await shot(name+"-intact",close,down,31.4)
			for speed in [9.,13.,24.]:
				g.bodywork.hit(car,at,speed)
				var step:=name+str(roundi(speed))
				await shot(step,close,down,31.4)
				if speed>23.:
					await shot(step+"-view",eye,aim,32.)
					await shot(step+"-high",p+Vector3(-1.352,2.833,3.941*side)*length,p+Vector3(.0,.761,1.65*side*length),36.)
					print("DAMAGE ",step," ",car.get_meta("crush_zones")," ",car.get_meta("broken_lenses",-1))
			g.bodywork.restore(car)
		car.hide()
	await finish()
