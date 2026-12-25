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
	g.campaign.start_as(2)
	g.campaign.close_phone()
	for i in 20:g._process(.05)
	g.game_interface.hide()
	var c:Node3D=g.city
	c.weather.select(c,g.camera,c.weather.CLEAR)
	c.set_clock(1320.)
	for car in g.vehicle_obstacles:car.hide()
	var blue:Node3D=g.player_car
	blue.show()
	var at:=Vector3(-1.55,0.,4.)
	blue.position=at
	blue.rotation=Vector3.ZERO
	var hero=g.stores.wardrobe.hero
	g.player.show()
	g.player.position=at+Vector3(-.69,.0,3.21)
	g.player.rotation.y=.6
	g.art.animate(g.player,.0)
	hero.set_process(false)
	for i in 20:hero._process(.02)
	var fx:Node3D=g.vehicle_effects
	fx.running_lamps(blue,true,true)
	var eye:=at+Vector3(-3.66,1.16,3.71)
	var target:=at+Vector3(-.48,.831,2.29)
	g.camera.position=eye
	g.camera.look_at(target)
	for mode in ["idle","footbrake","indicator"]:
		fx.brake_lamps(blue,mode=="footbrake")
		fx.turn_signal(blue,-1.,mode=="indicator")
		fx.project_lamps(g)
		await shot(mode,eye,target,39.)
	fx.turn_signal(blue,-1.,false)
	g.player.hide()
	var van:Node3D=g.make_car(at+Vector3(.16,.0,5.91),Color("eae7de"),false,7)
	van.rotation=Vector3.ZERO
	g.vehicle_obstacles.append(van)
	eye=at+Vector3(-3.3,.886,1.62)
	target=at+Vector3(.0,.82,3.16)
	for mode in ["follow","queue","fog","rain-stop"]:
		var front:int=c.weather.MIST if mode=="fog" else c.weather.STORM if mode=="rain-stop" else c.weather.CLEAR
		c.weather.select(c,g.camera,front)
		fx.brake_lamps(blue,mode!="follow")
		g.camera.position=eye
		g.camera.look_at(target)
		fx.project_lamps(g)
		await shot(mode,eye,target,35.)
	await finish()
