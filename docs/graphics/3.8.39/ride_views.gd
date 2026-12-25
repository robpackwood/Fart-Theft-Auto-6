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

# Run the cameras beside the driver's window along the actual route
# transforms. Sample more often through the two densest neighbourhoods.
func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.player.hide()
	g._select_quality(false)
	g.pacing.automatic=false
	g.camera.fov=69.
	g.city.weather.select(g.city,g.camera,g.city.weather.CLEAR)
	g.view_lens.set_shader_parameter("aperture",.0)
	for line in g.metro.tracks:
		line.reset(0,1)
		line.car.hide()
	for route in 2:
		g.city.set_clock(815. if route==0 else 1310.)
		var line=g.metro.tracks[route]
		var path:Transform3D=line.base
		var board:=Image.create(1920,1080,false,Image.FORMAT_RGB8)
		var start:float=line.ROWS[route].front()+10.
		var end:float=line.ROWS[route].back()-10.
		var at:=start
		var t:=0
		for frame in 36:
			var goal:=lerpf(start,end,float(frame)/35.)
			var turns:=maxi(1,ceili((goal-at)/4.))
			for sub in range(1,turns+1):
				var p:=lerpf(at,goal,float(sub)/turns)
				var eye:=path*Vector3(-.482,1.626,p)
				var aim:=path*Vector3(1.12,-.62,p+24.)
				g.camera.position=eye
				g.camera.look_at(aim)
				g.camera.reset_physics_interpolation()
				g.city.update_weather(g.camera,g.wind)
				await RenderingServer.frame_post_draw
				t+=1
			at=goal
			for step in 3:await RenderingServer.frame_post_draw
			var image:=root.get_texture().get_image()
			if frame in [6,9,11,15,17,18,20,21,23,26,28,30]:
				if image.save_png("user://route-%d-%02d.png"%[route,frame])!=OK:failed=true
			image.convert(Image.FORMAT_RGB8)
			image.resize(320,180,Image.INTERPOLATE_LANCZOS)
			board.blit_rect(image,Rect2i(0,0,320,180),Vector2i(frame%6*320,frame/6*180))
		print("SURVEY ",line.TITLES[route]," ",end-start," m in ",t," moves")
		if board.save_png("user://route-%d.png"%route)!=OK:failed=true
	await finish()
