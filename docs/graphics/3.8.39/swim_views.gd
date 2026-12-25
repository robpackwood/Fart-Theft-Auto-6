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
	g.sound.voices.gain=.0
	g.game_interface.hide()
	g.player.show()
	var c=g.campaign
	c.live=true
	c.logbook.start()
	c.join("watt")
	var task=c.odd_jobs
	var j=task.job
	var m=j.crossing
	var course=j.course
	var a:Vector3=course.point(course.axis)
	var right:Vector3=course.point(course.side)
	var up:=Vector3.UP
	var last:=-1
	g.city.weather.select(g.city,g.camera,g.city.weather.CLEAR)
	g.city.set_clock(875.)
	for i in range(1800):
		var s:float=course.along(m.pos)
		if m.ready or s>223.:break
		g.keys=[KEY_SHIFT,KEY_W]
		if s>183. and s<186.:g.keys=[KEY_SHIFT,KEY_W,KEY_D]
		if s>186. and s<192.:g.keys=[KEY_SHIFT,KEY_W,KEY_A]
		if s>122. and s<156. and m.charge>=1. and m.turbo<.2:m.boost()
		if course.threat>=0 and m.dive<=.0 and s>course.crossing[course.threat]-6.3:m.duck()
		g._process(1./30.)
		var labels:=[22.,39.,99.,135.,151.,160.,166.,172.,178.,184.,187.,190.,193.,198.,212.]
		if last+1==labels.size() or s<labels[last+1]:continue
		last+=1
		var p:Vector3=course.point(m.pos,course.water.height(m.pos))
		print("COURSE ",s," pod ",m.pod.age," player ",p," heading ",m.facing," ",m.turbo)
		g.game_interface.hide()
		task.deck.hide()
		var id:=str(int(labels[last]))
		await shot("swim"+id,p+up*4.768-a*5.2+right*.68,p-a*.33,54.)
		if s>146.:
			await shot("loft"+id,p+up*14.4-a*3.223,p-a*1.94,57.)
			await shot("cross"+id,p+up*1.65-a*2.63-right*6.89,p,51.)
	g.keys=[]
	if last<13:failed=true
	g.sound.suspend()
	await physics_frame
	for player in g.find_children("*","",true,false):
		if player is AudioStreamPlayer or player is AudioStreamPlayer2D or player is AudioStreamPlayer3D:player.stop()
	await physics_frame
	await finish()
