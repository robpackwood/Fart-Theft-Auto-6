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
	w.select(c,g.camera,w.CLEAR)
	w.waves=.29
	w.publish()
	if c.rain_sheets:c.rain_sheets.hide()
	for k in 2:
		var label:="ferry" if k==1 else "launch"
		var t:=5.
		var turn:=0.
		var angle:=0.
		for i in range(501):
			var p:Vector3=fleet.position_at(k,0,i)
			var before:Vector3=fleet.position_at(k,0,i-42./absf(fleet.SPEED[k]))
			var ahead:Vector3=fleet.position_at(k,0,i+.4)
			var curve:float=(p-before).angle_to(ahead-p)
			if curve>angle:
				turn=i
				angle=curve
		print(label," maximum turn ",rad_to_deg(angle)," at ",turn)
		for pose in [
			["cross",-11.,25.,21.,-14.,47.,815.],
			["far",-29.,53.,9.,-21.,52.,936.],
			["bow",17.,2.31,13.,5.,52.,960.],
			["prop",-23.,4.1,-9.,-10.,55.,983.],
			["night",-24.,6.,19.,-8.,52.,1321.],
			["turn",-24.,55.,18.,-22.,59.,798.],
			["bend",-34.,25.,21.,-15.,56.,1032.]]:
			t=turn if pose[0] in ["bend","turn"] else 5.
			c.set_clock(pose[6])
			RenderingServer.global_shader_parameter_set("gas_tide_time",t)
			var p:Vector3=fleet.position_at(k,0,t)
			var x:Vector3=(fleet.position_at(k,0,t+.5)-fleet.position_at(k,0,t-.5)).normalized()
			var z:=x.cross(Vector3.UP)
			var eye:Vector3=p+(x*pose[1]+Vector3.UP*pose[2]+z*pose[3])
			fleet.track(eye,-58.,t)
			await shot(label+"-"+pose[0],eye,p+x*pose[4],pose[5])
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	await finish()
