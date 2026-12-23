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
		if time=="night":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		for i in 12:
			var car:Node3D=lineup[i]
			var cab:Node3D=car.get_node("Cockpit")
			var frame:String=time+"%02d-"%i
			var ratio:float=car.get_meta("length_ratio")
			var h:float=cab.position.y+.742
			var aim:=p+Vector3(0.,h,.0)
			car.show()
			cab.set_process(false)
			g.vehicle_effects.set_running_lenses(car,time=="night")
			await shot(frame+"front",p+Vector3(-3.915,.87,-4.981)*ratio,aim,29.73)
			await shot(frame+"rear",p+Vector3(-3.527,1.25,4.911)*ratio,aim,30.89)
			if time=="day":
				await shot(frame+"door",p+Vector3(-3.037,h+.215,1.867),p+Vector3(-.888,h-.041,-.036),32.)
				await shot(frame+"hood",p+Vector3(-1.485,2.191,-4.227)*ratio,p+Vector3(.0,h,-1.294*ratio),31.)
				await shot(frame+"trunk",p+Vector3(.891,1.372,4.798)*ratio,p+Vector3(.0,h-.072,2.014*ratio),29.)
				await shot(frame+"belt",p+Vector3(-5.71,.657,-.103)*ratio,aim,27.13)
			else:
				await shot(frame+"drive",p+Vector3(-.32,2.396,7.968)*ratio,p+Vector3(-.16,h+.61,-.389),41.)
			car.hide()
	await finish()
