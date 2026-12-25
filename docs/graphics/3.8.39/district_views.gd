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
	g.campaign.start_as(2)
	g.campaign.close_phone()
	for i in 20:g._process(.05)
	g.game_interface.hide()
	g.player.hide()
	var c:Node3D=g.city
	c.weather.select(c,g.camera,c.weather.CLEAR)
	if "districts" in c.boulevard:
		var checks:=load("res://tests/frontages.gd")
		checks.districts(c,func(ok:bool,label:String):
			if not ok:failed=true
			print("CHECK ",ok," ",label))
	var styles:={"mill":Vector2i(-3,-1),"coffee":Vector2i(-2,1),"seaside":Vector2i(0,-2),
		"brick":Vector2i(-2,-2),"mansard":Vector2i(-1,2),"wharf":Vector2i(0,4),"tower":Vector2i(3,-1),"office":Vector2i(2,-1),"spin":Vector2i(-1,-1)}
	var selected:=PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--blocks="):selected=arg.trim_prefix("--blocks=").split(",")
	for key in styles:
		if not selected.is_empty() and key not in selected:continue
		var tile:Vector2i=styles[key]
		var at:=Vector3((tile.x+.5)*23.,0,(tile.y+.5)*23.)
		if not c.plates.has(tile):
			print("No building ",key)
			continue
		var plan:Dictionary=c.plates[tile]
		print("PLAN ",key," ",tile," ",plan.podium," floors, tower ",plan.tower)
		var aim:=at+Vector3(1.,1.28+plan.podium*.818,1.)
		c.set_clock(958.)
		await shot(key,at+Vector3(11.,3.56,12.41),aim,47.5)
		await shot(key+"-side",at+Vector3(11.95,3.17,2.82),at+Vector3(4.7,3.143,.0),42.)
		await shot(key+"-back",at+Vector3(8.81,3.72,-12.49),at+Vector3(.0,2.63,-3.27),42.)
		if key in ["mill","brick","tower","coffee","mansard"]:
			await shot(key+"-close",at+Vector3(7.54,3.79,3.29),at+Vector3(4.65,3.23,.0),46.)
			c.set_clock(1240.)
			await shot(key+"-night",at+Vector3(11.,3.56,12.41),aim,47.5)
	await finish()
