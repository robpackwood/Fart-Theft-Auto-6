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
	root.content_scale_size=Vector2i(1280,720)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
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
	var c:Node=g.campaign
	var f:Node3D=c.finale
	var b:RefCounted=c.logbook
	var cam:Camera3D=g.camera
	b.start()
	for k in f.Book.ORDER:
		if k=="signal":continue
		b.begin(k)
		b.complete(k)
	c.play()
	g.sound.voices.adjust(.0)
	c.join("signal")
	f.take.reset()
	for note in f.take.notes:
		f.take.update(note.x)
		f.take.hit(note.y)
	f._wrap()
	f._confirm()
	f._confirm()
	f.timer=.4
	f._confirm()
	if f.phase!=f.CODA or f.rating!=87:
		push_error("Failed premiere "+str(f.rating))
		quit(1)
		return
	f.mix.stop()
	for reel in ["prime","late","gold"]:
		if reel!="prime":
			f.side=2 if reel=="gold" else 1
			f.cameos[1]=["FLO","Gas City just set a record for most people opening a window at once."] if reel=="late" else ["BARRY","They’re playing it at Fart Club. Upstairs. Nobody’s made it downstairs yet."]
			f.cameos[2]=["DOT","My extractor fan took off. The space program wants the recipe." if reel=="gold" else "The school band wants the sheet music. I sent them a can opener."]
			b.choices.signal=f.side
			c.bonus.install(g)
			f._other()
			f.mix.stop()
		var frames:Array=[11,16,20,21,22,27,30,33,45] if reel=="prime" else ([11,16,21,22,27,33] if reel=="late" else [22,27,33])
		for i in range(0,46*4):
			f.mix.clock=f.Mix.CUT+i*.25
			f.step(.12)
			if i%4==0 and i/4 in frames:
				print("REEL ",reel," ",i/4," ",f.voice," ",cam.position)
				await shot(reel+str(i/4),cam.position,cam.position-cam.basis.z,cam.fov)
		f._confirm()
		for i in 30:f.step(.12)
		if reel!="late":await shot(reel+"-end",cam.position,cam.position-cam.basis.z,cam.fov)
	f.retire()
	await finish()
