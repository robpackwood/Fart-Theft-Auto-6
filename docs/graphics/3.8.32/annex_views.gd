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
	g.city.change_time()
	for j in 3:await process_frame
	var offices:=[
		[8,0,8,-19,4,16,-3.0541],
		[8,1,-4,-15,3,2,-2.2366],
		[9,0,-4,-15,1,24,3.3549],
		[9,1,8,-19,0,5,3.0541],
		[10,0,8,-19,4,24,3.0541],
		[10,1,8,-19,4,11,3.0541],
		[11,0,8,-19,0,8,3.0541],
		[11,1,8,-19,0,13,3.0541],
		[12,0,-4,-15,3,26,-2.2366],
		[12,1,8,-19,4,5,-3.0541],
		[13,0,-4,-15,1,9,3.3549],
		[13,1,8,-19,1,14,3.532],
		[14,0,8,-19,0,24,3.0541],
		[14,1,8,-19,4,8,-3.0541],
		[15,0,-4,-15,3,24,3.3549],
		[15,1,-4,-15,4,16,0]]
	for u in offices:
		var lot:Dictionary=g.city.island.plates[Vector2i(u[2],u[3])]
		var x_face:bool=u[4]==1 or u[4]==3
		var normal:Vector3={0:Vector3.FORWARD,1:Vector3.LEFT,3:Vector3.RIGHT,4:Vector3.BACK}[u[4]]
		var lateral:=Vector3.BACK if x_face else Vector3.RIGHT
		var h:float=lot.base.y+(u[5]+.5)*3.08
		var wall:Vector3=lot.base+Vector3.UP*(h-lot.base.y)+normal*.5*(lot.upper.x if x_face else lot.upper.z)+lateral*u[6]
		g.player.position=wall
		var tag:="annex%d-%d"%[u[0],u[1]]
		await shot(tag,wall+normal*6.02+lateral*.746+Vector3.UP*.063,wall,34.)
		if u[1]==0:
			await shot(tag+"-angled",wall+normal*7.83-lateral*3.75-Vector3.UP*.88,wall,38.)
			await shot(tag+"-street",Vector3(wall.x,lot.base.y+1.42,wall.z)+normal*7.24,Vector3(wall.x,lot.base.y+12.9,wall.z),61.)
	await finish()
