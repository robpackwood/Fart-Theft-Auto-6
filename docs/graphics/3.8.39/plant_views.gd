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
	for i in 15:g._process(.05)
	g.player.hide()
	g.game_interface.hide()
	var c:Node3D=g.city
	c.weather.select(c,g.camera,c.weather.CLEAR)
	c.set_clock(862.)
	var a:Vector3=c.plates[Vector2i(-3,-1)].base+Vector3(0,4.755,0)
	var tower:Dictionary=c.plates[Vector2i(2,-1)]
	var b:Vector3=tower.base+Vector3.UP*(1.655+tower.podium*1.55)
	var d:=Vector3.ZERO
	for site:Dictionary in c.shops_open:
		if site.kind=="bell":
			d=site.lot.position+Vector3.UP*3.205
			break
	await shot("boiler",a+Vector3(7.1,6.92,7.28),a+Vector3.UP*.67,44.)
	await shot("flues",a+Vector3(5.03,3.54,1.32),a+Vector3(2.55,1.422,-1.38),41.)
	await shot("stove",d+Vector3(5.28,2.69,4.72),d+Vector3(2.53,.296,2.41),37.)
	await shot("radio",b+Vector3(.723,2.84,2.96),b+Vector3(-2.56,1.09,-2.67),31.)
	c.set_clock(1177.)
	await shot("roofs-pm",b+Vector3(8.48,5.27,7.71),b+Vector3.UP*.66,47.)
	await shot("west-bank-pm",a+Vector3(10.,1.39,12.),a+Vector3(1.4,-1.1,-1.24),43.)
	await finish()
