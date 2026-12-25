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
	for i in 12:g._process(.05)
	g.player.hide()
	g.game_interface.hide()
	var c:Node3D=g.city
	c.weather.select(c,g.camera,c.weather.CLEAR)
	c.set_clock(924.)
	var blocks:={"ware":{"tile":Vector2i(-3,-1),"side":1.},"sand":{"tile":Vector2i(0,-2),"side":1.},"ochre":{"tile":Vector2i(-2,-2),"side":1.},"granite":{"tile":Vector2i(2,-1),"side":1.},"lime":{"tile":Vector2i(-1,2),"side":1.}}
	for key in blocks:
		var tile:Vector2i=blocks[key].tile
		if not c.plates.has(tile):continue
		var block:Dictionary=c.plates[tile]
		var base:Vector3=block.base
		var side:float=blocks[key].side
		var frame:=Vector3(side*4.51,3.543,1.475)
		await shot(key+"-course",base+Vector3(side*7.24,3.33,3.32),base+frame,38.)
		await shot(key+"-flank",base+Vector3(side*9.28,2.635,-7.1),base+Vector3(side*4.52,3.65,-1.23),42.)
		if key in ["ochre","granite","ware"]:
			await shot(key+"-jamb",base+Vector3(side*5.87,3.85,1.82),base+frame,42.)
		if key in ["ware","lime","ochre"]:
			c.weather.select(c,g.camera,c.weather.DRIZZLE)
			var cornice:float=1.3+block.podium*1.55-.741
			await shot(key+"-shower",base+Vector3(side*6.315,cornice-.58,1.667),base+Vector3(side*4.49,cornice,.48),38.)
			c.weather.select(c,g.camera,c.weather.CLEAR)
	await finish()
