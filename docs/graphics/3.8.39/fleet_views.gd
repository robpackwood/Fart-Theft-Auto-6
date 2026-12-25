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
	var fleet=c.island.ocean.shipping
	var w=c.weather
	var t:=5.
	w.select(c,g.camera,w.CLEAR)
	w.waves=.29
	w.publish()
	RenderingServer.global_shader_parameter_set("gas_tide_time",t)
	for k in 2:
		var p:Vector3=fleet.position_at(k,0,t)
		var x:Vector3=(fleet.position_at(k,0,t+.5)-fleet.position_at(k,0,t-.5)).normalized()
		var z:=x.cross(Vector3.UP)
		var scale:=1. if k==1 else .673
		var label:="ferry" if k==1 else "launch"
		for pose in [
			["stern",-21.,3.9,16.,-4.,.0,47.,815.],
			["bow",18.,5.6,15.,2.,2.5,43.,933.],
			["beam",3.,1.82,-27.,.0,2.45,36.,1054.],
			["rails",-12.,7.87,-6.,-4.,4.58,48.,826.],
			["fore",14.,5.,-3.,5.,3.82,56.,917.],
			["stairs",-15.,3.7,3.,-9.,3.74,50.,790.],
			["dusk",13.,2.43,20.,2.,2.19,37.,1129.],
			["port",-11.,4.94,-15.,-2.,2.43,42.,1380.],
			["bridge",5.,5.3,12.,2.,4.21,33.,1375.],
			["pilot",6.2,5.38,6.1,3.82,5.21,23.,1389.] if k==1 else ["pilot",4.7,3.88,-6.,2.,3.54,27.,1374.],
			["through",-2.3,3.74,6.7,-5.33,3.02,32.,1389.],
			["loft",-9.,38.,9.,-.42,.0,28.,931.]]:
			c.set_clock(pose[7])
			var eye:Vector3=p+(x*pose[1]+Vector3.UP*pose[2]+z*pose[3])*scale
			var center:Vector3=p+(x*pose[4]+Vector3.UP*pose[5])*scale
			fleet.track(eye,-86.,t)
			await shot(label+"-"+pose[0],eye,center,pose[6])
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	await finish()
