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
	g._select_quality(false)
	g.pacing.automatic=false
	root.scaling_3d_scale=1.
	Engine.max_fps=0
	g.city.weather.select(g.city,g.camera,g.city.weather.CLEAR)
	g.view_lens.set_shader_parameter("aperture",.0)
	g.metro.tracks[0].reset(0,1)
	var methods:=["high","taa"]
	var repeat:=OS.get_cmdline_user_args().has("--repeat")
	if repeat:methods=["taa","high","high","taa"]
	if OS.get_cmdline_user_args().has("--standard"):methods=["high"]
	if OS.get_cmdline_user_args().has("--four"):methods=["ms4"]
	if RenderingServer.get_current_rendering_method()!="forward_plus":methods=["gl"]
	for m in methods:
		root.use_taa=(m=="taa")
		root.msaa_3d=Viewport.MSAA_DISABLED if m=="taa" else Viewport.MSAA_2X if m=="high" else Viewport.MSAA_4X
		root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED if m in ["taa","gl"] else Viewport.SCREEN_SPACE_AA_FXAA
		print("MODE ",m," ",root.size," scale ",root.scaling_3d_scale," TAA ",root.use_taa," MS ",root.msaa_3d," screen ",root.screen_space_aa)
		if not repeat:
			await pans(m)
		if OS.get_cmdline_user_args().has("--no-bench"):continue
		g.city.set_clock(840.)
		await bench(m,"day")
		g.city.set_clock(1310.)
		g.city.weather.select(g.city,g.camera,g.city.weather.STORM)
		await bench(m,"rain")
		g.city.weather.select(g.city,g.camera,g.city.weather.CLEAR)
	await finish()

func pans(m:String)->void:
	if OS.get_cmdline_user_args().has("--stays"):
		g.city.set_clock(843.)
		await pass_view(m,"hanger",Vector3(133.,6.1,105.),Vector3(138.,4.5,0.),true)
		await pass_view(m,"arch",Vector3(124.,6.33,-51.),Vector3(138.,3.,69.),true)
		await pass_view(m,"cable",Vector3(144.,8.1,225.),Vector3(138.,5.1,0.),true)
		return
	if OS.get_cmdline_user_args().has("--river"):
		g.city.set_clock(875.)
		await pass_view(m,"handrail",Vector3(119.88,1.581,8.2),Vector3(136.,.742,6.12))
		await pass_view(m,"steel",Vector3(121.,2.45,47.),Vector3(140.,2.92,0.))
		g.city.set_clock(1310.)
		await pass_view(m,"channel",Vector3(135.,3.83,96.),Vector3(139.,1.38,0.))
		return
	if OS.get_cmdline_user_args().has("--facades"):
		g.city.set_clock(1310.)
		await pass_view(m,"sky",Vector3(-18.,36.,90.),Vector3(14.,22.,-18.))
		await pass_view(m,"bay",Vector3(-103.,79.,492.),Vector3(14.,39.,-18.))
		await pass_view(m,"wall",Vector3(38.,18.,-38.),Vector3(31.,23.,-305.))
		return
	g.city.set_clock(805.)
	await pass_view(m,"line",Vector3(-23.46,10.61,18.),Vector3(-23.,8.16,-6.))
	await pass_view(m,"trestle",Vector3(-17.93,2.3,23.),Vector3(-23.55,7.4,.0))
	g.city.set_clock(1310.)
	await pass_view(m,"avenue",Vector3(-.7,1.95,13.5),Vector3(1.,4.,-21.))
	await pass_view(m,"sky",Vector3(-18.,36.,90.),Vector3(14.,22.,-18.))

# Use camera-local rotation about X or Y. No translation or parallax, so a
# single pinhole transform maps all static surfaces between samples.
func pass_view(m:String,area:String,eye:Vector3,aim:Vector3,yaw:=false)->void:
	var name:=m+"-"+area
	var cam:Camera3D=g.camera
	cam.fov=50.
	cam.position=eye
	cam.look_at(aim)
	cam.reset_physics_interpolation()
	g.city.update_weather(cam,g.wind)
	var home:=cam.basis
	var focal:=720./tan(deg_to_rad(25.))
	var file:=FileAccess.open("user://"+name+".rgb",FileAccess.WRITE)
	for i in range(-28,46):
		var t:float=clampf(i,-14.,23.)
		cam.basis=home*Basis(Vector3.UP if yaw else Vector3.RIGHT,(t-11.5)*.48/focal)
		await RenderingServer.frame_post_draw
		if i<0 or i>23 and i not in [24,27,33,45]:continue
		var frame:=root.get_texture().get_image()
		if frame.get_size()!=Vector2i(2560,1440):failed=true
		if i in [11,23,45]:frame.save_png("user://%s-%d.png"%[name,i])
		var roi:=frame.get_region(Rect2i(560,272,1440,896))
		roi.convert(Image.FORMAT_RGB8)
		file.store_buffer(roi.get_data())
	file.close()
	print("PAN ",name)

# Separate readback and wall-clock passes. Sample warmed frames only.
func bench(m:String,scene:String)->void:
	var stats:=PackedFloat64Array()
	var cam:Camera3D=g.camera
	cam.fov=56.
	for i in range(-120,300):
		var t:=float(i)/300.
		var z:=lerpf(13.5,-20.5,t)
		cam.position=Vector3(.8-2.2*sin(PI*t),3.3+.58*sin(TAU*t),z)
		cam.look_at(Vector3(2.*cos(PI*t),1.48,z-11.5))
		g.city.update_weather(cam,g.wind)
		g.vehicle_effects.project_lamps(g)
		var before:=Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		if i>=0:stats.append((Time.get_ticks_usec()-before)*.001)
	stats.sort()
	var sum:=.0
	for f in stats:sum+=f
	print("TIMING ",m," ",scene," ms mean ",sum/stats.size()," median ",stats[150]," p95 ",stats[285]," p99 ",stats[297]," over 16.67 ",stats.size()-stats.bsearch(16.6667))
