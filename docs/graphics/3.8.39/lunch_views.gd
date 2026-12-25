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
	if "pavement_service" in g.city and g.city.pavement_service.has_method("attend"):g.city.pavement_service.attend(g.city,g.camera,g.game_time)
	for i in 6:
		await process_frame
		RenderingServer.force_draw(false,1./30.)
	var image:=root.get_texture().get_image()
	if image.get_size()!=Vector2i(2560,1440) or image.save_png("user://"+tag+".png")!=OK:failed=true
	print("VIEW ",tag, " ",image.get_size()," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," triangles ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func finish()->void:
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS preview")
	quit(int(failed))

func setup()->bool:
	var version:String=ProjectSettings.get_setting("application/config/version")
	print("VERSION ",version," ",RenderingServer.get_current_rendering_method())
	print("PATH ",OS.get_user_data_dir()," ",ProjectSettings.globalize_path("res://")," test-driver visible ",ResourceLoader.exists("res://tests/test_driver.gd")," release ",OS.has_feature("release"))
	if version not in ["3.8.38","3.8.39"]:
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
	g.player.hide()
	for car in g.vehicle_obstacles:car.hide()
	for actor in g.people:actor.hide()
	g.city.set_clock(762.)
	var list:=[Vector3(-34.5,0,34.5),Vector3(34.5,0,-11.5),Vector3(-11.5,0,333.5),Vector3(-11.5,0,-34.5),Vector3(34.5,0,-34.5)]
	for j in list.size():
		var p:Vector3=list[j]
		g.player.position=p+Vector3(.2,0.,7.3)
		if "pavement_service" in g.city and g.city.pavement_service.has_method("attend"):
			var service=g.city.pavement_service
			g.camera.position=p+Vector3(-1.73,1.53,9.1)
			var at:int=service.LOTS.find(Vector2i(floori(p.x/23.),floori(p.z/23.)))
			for k in 34:
				g.game_time=15.314-fposmod(.23*at+.17,1.)*13.-(33-k)*.044
				g.Attention.now=g.game_time
				service.attend(g.city,g.camera,g.game_time)
			var group=service.groups[service.CREW[at]]
			print("GUESTS ",j," ",group.address," ",group.served," ",group.drink.lift)
		await shot("table%d"%j,p+Vector3(-2.6,1.54,11.74),p+Vector3(-.27,1.45,5.1),49.)
		await shot("lunch%d"%j,p+Vector3(-1.41,1.31,7.75),p+Vector3(-1.98,1.14,5.02),35.)
		if "pavement_service" in g.city and "orders" in g.city.pavement_service:
			var centre:=p+Vector3(-1.99,.97,5.18)
			await shot("food%d"%j,centre+Vector3(.108,.397,.565),centre,34.)
	await finish()
