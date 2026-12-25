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
	g._start_run(true)
	g.game_interface.hide()
	g.player.hide()
	var c:Node3D=g.city
	c.weather.select(c,g.camera,c.weather.CLEAR)
	c.set_clock(730.)
	for car in g.vehicle_obstacles:car.hide()
	var blue:Node3D=g.player_car
	blue.show()
	var at:=Vector3(-1.55,.0,4.)
	blue.position=at
	blue.rotation=Vector3.ZERO
	g.player.position=at
	var cabin:Node3D=blue.get_node("Cockpit")
	g.current_car=blue
	cabin._process(.1)
	cabin.set_process(false)
	g.destination_map._set_pin("Custom",Vector3(23.,.0,-23.))
	g.destination_map.refresh_route(at)
	cabin._gauges(21.,2420.,3,true)
	var head:Node3D=cabin.head
	var pivot:Vector3=cabin.steering_rim.position
	print("Hub ",pivot," head ",head.position)
	for angle:float in [.0,-.43,.43]:
		cabin._hands(cabin.driver,angle,.0)
		var key:="straight" if angle==.0 else "left" if angle>.0 else "right"
		await shot(key+"-spoke",at+Vector3(-.197,1.172,-.313),at+pivot,36.)
		await shot(key+"-grip",at+Vector3(-.774,1.08,-.634),at+pivot+Vector3(-.12,.053,.0),39.)
		cabin.head.hide()
		if cabin.hat:cabin.hat.hide()
		if cabin.shades:cabin.shades.hide()
		await shot(key+"-view",at+Vector3(-.424,1.18,-.381),at+pivot+Vector3(.0,.023,.0),46.)
		cabin.head.show()
	cabin._hands(cabin.driver,.0,.0)
	c.set_clock(1310.)
	await shot("night-spoke",at+Vector3(-.191,1.17,-.298),at+pivot,39.)
	await shot("layout",at+Vector3(-.187,1.148,.018),at+Vector3(-.197,.821,-.91),37.)
	await finish()
