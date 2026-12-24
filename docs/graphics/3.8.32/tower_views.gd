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
	if image.get_size()!=Vector2i(2560,1440) or image.save_jpg("user://"+tag+".jpg",.976)!=OK:failed=true
	print("VIEW ",tag, " ",image.get_size()," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," triangles ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func finish()->void:
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS camera")
	quit(int(failed))

func setup()->bool:
	var version:String=ProjectSettings.get_setting("application/config/version")
	print("VERSION ",version," ",RenderingServer.get_current_rendering_method())
	print("PATH ",OS.get_user_data_dir()," ",ProjectSettings.globalize_path("res://")," test-driver visible ",ResourceLoader.exists("res://tests/test_driver.gd")," release ",OS.has_feature("release"))
	if version not in ["3.8.31","3.8.32"]:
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
	if OS.get_cmdline_user_args().has("--no-rays"):g.city.island.set_tracing(false)
	g.city.change_time()
	for i in 5:await process_frame
	for tile:Vector2i in [Vector2i(-4,-15),Vector2i(8,-19),Vector2i(-2,-14),Vector2i(3,-18)]:
		if not g.city.island.plates.has(tile):continue
		var plate:Dictionary=g.city.island.plates[tile]
		print("LOT ",tile," ",plate)
		var level:int=maxi(3,plate.floors-4)
		var face:Vector3=plate.base+plate.setback+Vector3(0.,3.08*(level+.5),.5*plate.upper.z)
		g.player.position=face
		var name:="glass"+str(tile.x)
		await shot(name,face+Vector3(-2.4,.61,9.2),face,38.)
		await shot(name+"-right",face+Vector3(6.9,-.25,6.51),face,37.)
		await shot(name+"-east",face+Vector3(15.,-3.21,8.4),face+Vector3(0.,.0,-2.6),49.)
		await shot(name+"-street",Vector3(face.x+1.,1.69,face.z+8.75),Vector3(face.x,13.,face.z),57.)
	for view in [
			["sky",Vector3(169.,76.,75.),Vector3(11.,21.,-35.),40.],
			["river",Vector3(143.,22.,19.),Vector3(122.,19.,-92.),45.],
			["station",Vector3(-148.,57.,-462.),Vector3(-58.,83.,-336.),38.],
			["uptown",Vector3(-187.,103.,-231.),Vector3(-7.,72.,-382.),38.],
			["needle",Vector3(106.,42.,-578.),Vector3(198.,81.,-431.),29.],
			["downtown",Vector3(68.,31.,95.),Vector3(18.,26.,-255.),33.],
			["raked",Vector3(65.,52.,-529.),Vector3(89.,64.,-311.),20.],
			["radio",Vector3(-66.78,111.32,-300.02),Vector3(-80.78,107.06,-333.22),46.],
			["studio",Vector3(-82.415,100.08,-319.501),Vector3(-80.78,99.99,-333.22),36.]]:
		g.player.position=view[1]
		await shot(view[0],view[1],view[2],view[3])
	g.city.toggle_rain(g.camera)
	await shot("rain",Vector3(169.,76.,75.),Vector3(11.,21.,-35.),40.)
	await finish()
