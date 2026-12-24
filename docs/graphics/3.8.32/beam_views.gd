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
	if g.vehicle_effects.has_method("project_lamps"):g.vehicle_effects.project_lamps(g)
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
	for npc in g.people:npc.hide()
	var p:=Vector3(-1.449,.0,16.38)
	var car:Node3D=g.player_car
	car.show()
	car.position=p
	car.rotation=Vector3.ZERO
	g.current_car=car
	g.player.position=p
	var traffic:Node3D=g.make_car(Vector3(1.465,.0,4.9),Color("aa1f15"),false,7)
	var next:Node3D=g.make_car(Vector3(-1.651,.0,1.58),Color("cc7842"),false,5)
	traffic.rotation=Vector3(0.,PI,0.)
	next.rotation=Vector3.ZERO
	next.hide()
	traffic.hide()
	g.vehicle_obstacles.assign([car,traffic,next])
	if not g.city.night:g.city.change_time()
	const weather:=preload("res://scripts/island_weather.gd")
	for phase:int in [weather.CLEAR,weather.MIST,weather.SQUALL,weather.BREAKS]:
		g.city.weather.select(g.city,g.camera,phase)
		var name:={1:"clear",3:"fog",6:"wet",8:"drying"}[phase] as String
		for t in 90:g.art.update_surface_weather(.0167)
		g.vehicle_effects.brake_lamps(car,true)
		g._update_headlights(car)
		await shot(name+"-low",p+Vector3(-1.304,.513,-8.721),p+Vector3(0.,.667,-1.5),29.)
		await shot(name+"-flank",p+Vector3(-4.341,.941,-5.09),p+Vector3(.23,1.,-1.644),38.)
		await shot(name+"-up",p+Vector3(3.21,4.91,-7.132),p+Vector3(.0,.39,-4.799),58.)
		await shot(name+"-tail",p+Vector3(-.676,.656,7.108),p+Vector3(0.,.36,1.989),29.)
		await shot(name+"-angle",p+Vector3(3.157,.704,6.129),p+Vector3(0.,.46,1.079),33.)
		await shot(name+"-chase",p+Vector3(.0,2.239,7.301),p+Vector3(.0,1.13,-2.013),46.)
		next.show()
		traffic.show()
		g.vehicle_effects.running_lamps(next,true,true)
		g.vehicle_effects.running_lamps(traffic,true,true)
		g.vehicle_effects.brake_lamps(next,true)
		await shot(name+"-lane",p+Vector3(.0,1.032,6.6),p+Vector3(2.127,.89,-5.945),38.)
		await shot(name+"-convoy",Vector3(-.027,.61,10.226),Vector3(-.115,.56,1.978),32.)
		next.hide()
		traffic.hide()
		if phase==weather.SQUALL:
			g.vehicle_effects.brake_lamps(car,false)
			g._update_headlights(car)
			await shot(name+"-idle",p+Vector3(-.676,.656,7.108),p+Vector3(0.,.36,1.989),29.)
			g.vehicle_effects.reverse_lamps(car,true,true)
			g._update_headlights(car)
			await shot(name+"-reverse",p+Vector3(-.676,.656,7.108),p+Vector3(0.,.36,1.989),29.)
			g.vehicle_effects.reverse_lamps(car,false)
			g.vehicle_effects.brake_lamps(car,true)
			g.bodywork.hit(car,p+Vector3(-.65,.71,2.23),26.)
			g.bodywork.hit(car,p+Vector3(-.65,.71,-2.23),26.)
			g._update_headlights(car)
			await shot(name+"-rear-hit",p+Vector3(-.676,.656,7.108),p+Vector3(0.,.36,1.989),29.)
			await shot(name+"-front-hit",p+Vector3(-1.304,.513,-8.721),p+Vector3(0.,.667,-1.5),29.)
			g.bodywork.restore(car)
	g.current_car=null
	await finish()
