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
		await shot(frame+"front",aim+Vector3(.126,.008,-1.48),aim,15.23)
		await shot(frame+"left",aim+Vector3(-1.262,.011,-.771),aim+Vector3(0,-.019,0),15.62)
		await shot(frame+"eyes",aim+Vector3(.206,.048,-1.111),aim+Vector3(.0,.022,.0),6.84)
		await shot(frame+"temple",aim+Vector3(-1.341,.069,.582),aim+Vector3(.0,.0,.087),16.42)
		await shot(frame+"nape",aim+Vector3(.431,-.162,1.268),aim+Vector3(0,-.055,.119),17.)
		await shot(frame+"detail",aim+Vector3(1.335,-.039,-.112),aim+Vector3(0,-.022,.051),13.79)
		await shot(frame+"hair",aim+Vector3(-.529,.941,-1.261),aim+Vector3(0,.049,.037),14.54)
		face.finish.set_shader_parameter("effort",Vector4(.0,.0,.83,.0))
		await shot(frame+"smile",aim+Vector3(.476,-.025,-1.546),aim,14.52)
		face.finish.set_shader_parameter("effort",Vector4.ZERO)
		face.finish.set_shader_parameter("speech",Vector4(.371,.031,.208,.36))
		await shot(frame+"talk",aim+Vector3(-.489,.015,-1.526),aim,15.)
		face.finish.set_shader_parameter("speech",Vector4.ZERO)
		g.city.set_clock(1240.)
		await shot(frame+"night",aim+Vector3(.467,.009,-1.655),aim,17.)
		g.city.set_clock(916.)
		g.player.hide()
	if scope not in ["everybody","locals"]:
		await finish()
		return
	for id in [2,3,5,8,9,15]:
		var actor:Node3D=g.make_person(p,Color("4e5e6d"),id)
		var face:MeshInstance3D=actor.get_meta("portrait")
		var player:AnimationPlayer=actor.get_meta("animation")
		player.advance(.692)
		player.pause()
		face.set_process(false)
		face.finish.set_shader_parameter("pose_time",1.416)
		for i in 3:await process_frame
		var aim:=face.to_global(Vector3(0.,.065,.037))
		var tag:="citizen%02d-"%id
		var direction:=face.global_basis.z.normalized()
		direction.y=.0
		await shot(tag+"front",aim+direction*1.19+Vector3(.244,.013,.0),aim,19.34)
		await shot(tag+"ears",aim+direction.rotated(Vector3.UP,1.492)*1.34,aim+Vector3(.0,-.021,.0),16.14)
		actor.hide()
	await finish()
