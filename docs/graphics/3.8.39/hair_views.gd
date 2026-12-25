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
	for car in g.vehicle_obstacles:car.hide()
	var p:=Vector3(1.52,0.,11.75)
	var wardrobe=g.stores.wardrobe
	g.player.position=p
	g.player.rotation.y=.0
	g.game_time=1.729
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.65)
	var scope:="everybody"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cast="):scope=arg.trim_prefix("--cast=")
	var people:Array[int]=[1,2]
	if scope=="locals":people.clear()
	g.city.set_clock(916.)
	for id in people:
		if scope in ["1","2"] and id!=int(scope):continue
		wardrobe.cast_lead(id)
		g.player.show()
		var hero=wardrobe.hero
		hero.set_process(false)
		hero.clock=.0
		g.art.animate(g.player,.0)
		for i in 25:hero._process(.016)
		var face:MeshInstance3D=hero.face
		face.set_process(false)
		face.finish.set_shader_parameter("pose_time",.65)
		face.finish.set_shader_parameter("attention",Vector2(.00007,-.00013))
		face.finish.set_shader_parameter("effort",Vector4.ZERO)
		var aim:=face.to_global(Vector3(0.,.089,.067))
		var frame:="cast%d-"%id
		var brow:=aim+Vector3(.0,.067,.0)
		await shot(frame+"roots",brow+Vector3(-.41,.253,-1.018),brow,8.04)
		await shot(frame+"sweep",brow+Vector3(.94,.481,-.691),brow,10.86)
		await shot(frame+"back",aim+Vector3(.0,.32,1.12),aim+Vector3(.0,.0,.117),16.9)
		await shot(frame+"locks",aim+Vector3(-.778,.024,-1.314),aim,15.)
		g.city.set_clock(1087.)
		await shot(frame+"edge",aim+Vector3(1.156,.028,-.932),aim,16.85)
		await shot(frame+"sun",aim+Vector3(.668,.091,1.295),aim+Vector3(.0,-.02,.067),17.1)
		g.city.set_clock(1234.)
		await shot(frame+"late",aim+Vector3(.18,.065,-1.41),aim,15.94)
		await shot(frame+"tail",aim+Vector3(-1.06,.149,1.009),aim+Vector3(.0,-.019,.093),17.)
		face.finish.set_shader_parameter("reaction",Vector3(.0,.0,1.))
		await shot(frame+"wet",aim+Vector3(.18,.065,-1.41),aim,15.94)
		g.city.set_clock(916.)
		g.player.hide()
	await finish()
