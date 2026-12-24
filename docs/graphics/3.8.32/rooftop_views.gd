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
	for phase:int in [0,1]:
		if phase:g.city.change_time()
		for i in 6:await process_frame
		for tile:Vector2i in [Vector2i(13,-16),Vector2i(-13,-14),Vector2i(-15,0),Vector2i(-9,-18),
			Vector2i(3,-19),Vector2i(14,-6),Vector2i(-7,-16),Vector2i(-1,-14)]:
			var plate:Dictionary=g.city.island.plates[tile]
			var point:Vector3=plate.base+plate.setback+Vector3.UP*(3.08*plate.floors+3.09)
			var type_id:=posmod(tile.y+2*tile.x+floori(tile.x*.5),4)
			if type_id==2:point.y+=1.853
			if type_id==0:point.y+=.615
			var side:=absi(hash(tile+Vector2i(-37,991)))%4
			g.player.position=point
			var name:="roof"+str(type_id)+"-"+str(tile.x)+"-"+str(phase)
			await shot(name,point+Vector3(9.4,3.3,14.6).rotated(Vector3.UP,side*PI*.5),point,48. if type_id==2 else 39.)
			if phase:
				await shot(name+"-approach",point+Vector3(-9.,-4.8,-14.).rotated(Vector3.UP,side*PI*.5),point,45. if type_id==2 else 36.)
		var p:=Vector3(-341.,51.,-433.)
		g.player.position=p
		await shot("bay"+str(phase),p,Vector3(-171.,48.6,-341.),21.)
		p=Vector3(279.,54.,-427.)
		g.player.position=p
		await shot("district"+str(phase),p,Vector3(93.,41.,-330.),23.)
	await finish()
