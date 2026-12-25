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
	for car in g.vehicle_obstacles:car.hide()
	var blue:Node3D=g.player_car
	blue.show()
	var at:=Vector3(-1.55,0.,4.)
	blue.position=at
	blue.rotation=Vector3.ZERO
	g.current_car=blue
	g.player.position=at
	var cabin:Node3D=blue.get_node("Cockpit")
	var lamp:Node3D=g.boarding.lighting if "lighting" in g.boarding else null
	var door:Node3D=g.boarding.door
	if lamp:lamp.set_process(false)
	g.camera.position=at+Vector3(-1.,2.,-2.)
	for hour in [13,22]:
		c.set_clock(hour*60.)
		print("Lighting hour ",hour)
		for i in 18:
			cabin._process(.037)
			if lamp:lamp.update(.037)
		await shot("behind-wheel-%d"%hour,at+Vector3(-1.957,1.385,-1.45),at+Vector3(-.429,1.07,-.334),27.)
		await shot("at-wheel-%d"%hour,at+Vector3(-1.083,1.379,-3.432),at+Vector3(-.36,1.034,-.30),18.)
		await shot("side-wheel-%d"%hour,at+Vector3(-2.53,1.241,-.412),at+Vector3(-.446,1.108,-.221),21.)
	door.open(blue,1.,true)
	door.move(1.)
	if lamp:
		for i in 18:lamp.update(.03)
	await shot("open-door",at+Vector3(3.346,1.241,.489),at+Vector3(.174,.753,-.299),32.)
	await shot("board",at+Vector3(3.31,1.133,-.05),at+Vector3(.183,.838,-.29),39.)
	await shot("reading",at+Vector3(1.139,1.013,-.249),at+Vector3(-.219,1.186,-.291),25.)
	door.release()
	for i in 34:
		if lamp:lamp.update(.034)
	g.stores.wardrobe.cast_lead(2)
	cabin.fit_driver()
	await shot("driver-2",at+Vector3(-1.084,1.326,-3.447),at+Vector3(-.36,1.037,-.3),16.)
	g.current_car=null
	await finish()
