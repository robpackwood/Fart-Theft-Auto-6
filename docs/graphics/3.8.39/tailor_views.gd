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
	g.player.hide()
	g.city.set_clock(916.)
	g.game_time=1.729
	var p:=Vector3(1.52,.015,11.75)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.65)
	var wardrobe:=[[5,29,23,17,11],[13,37,7,1,19],[8,2,20,44,14],[51,21,15,33,3],[16,10,4,28,22],[0,18,12,6,30]]
	for row in wardrobe.size():
		var actors:Array[Node3D]=[]
		for k in 5:
			var id:int=wardrobe[row][k]
			var actor:Node3D=g.make_person(p+Vector3((k-2)*.796,.0,.0),[Color("917345"),Color("47709e"),Color("b7d8d5"),Color("9b5047"),Color("627761")][k],id)
			var face:MeshInstance3D=actor.get_meta("portrait")
			var player:AnimationPlayer=actor.get_meta("animation")
			player.advance(.692)
			player.pause()
			face.set_process(false)
			face.finish.set_shader_parameter("pose_time",1.975)
			actors.append(actor)
		for i in 3:await process_frame
		var tag:="cuts%d-"%row
		var aim:=p+Vector3.UP*.93
		await shot(tag+"front",aim+Vector3(0,0,-5.72),aim,21.6)
		for actor in actors:actor.rotation.y=-.99
		await shot(tag+"side",aim+Vector3(0,0,-5.72),aim,21.6)
		for actor in actors:actor.rotation.y=PI
		await shot(tag+"back",aim+Vector3(0,0,-5.72),aim,21.6)
		for actor in actors:actor.hide()
	await finish()
