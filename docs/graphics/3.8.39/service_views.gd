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
	for i in 15:g._process(.05)
	g.player.hide()
	g.game_interface.hide()
	var c:Node3D=g.city
	var land:RefCounted=c.island
	c.weather.select(c,g.camera,c.weather.CLEAR)
	# Keep these addresses fixed so the baseline and new street render
	# the same real building from exactly the same alley position.
	if "deliveries" in land.courts:
		var checks=load("res://tests/frontages.gd")
		checks.districts(c,func(ok:bool,label:String):
			if not ok:failed=true
			print("CHECK ",ok," ",label))
	var picks:={8:Vector2i(-6,7),9:Vector2i(-7,3),10:Vector2i(3,6),12:Vector2i(-2,5),13:Vector2i(9,3),14:Vector2i(-7,2)}
	for tag:int in picks:
		var cell:Vector2i=picks[tag]
		var b:Rect2=land.lots[cell]
		var axes:=Basis(Vector3.UP,(tag%4)*PI*.5)
		var centre:=b.get_center()
		var base:=Vector3(centre.x,0.,centre.y)+axes.z*(b.size[1-tag%2]*.5+.062)
		base.y=land.Relief.ground(base)
		c.set_clock(872. if tag%4!=2 else 1270.)
		var bin:=tag<12
		var close:=Vector3(-4.485,.686,.883) if bin else Vector3(-1.78,.67,.964)
		await shot("alley"+str(tag),base+axes*Vector3(2.11,1.791,6.764),base+axes*Vector3(-1.122,1.211,.302),42.)
		await shot("dock"+str(tag),base+axes*(close+Vector3(1.34,.701,2.286)),base+axes*close,36.)
	await finish()
