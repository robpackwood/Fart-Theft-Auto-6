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
	g.city.set_clock(917.)
	for id in [1,2]:
		wardrobe.cast_lead(id)
		g.player.show()
		var root_body:Node3D=g.player
		p.x=2.82 if id==1 else -2.82
		root_body.transform=Transform3D(Basis.IDENTITY,p)
		var hero=wardrobe.hero
		hero.set_process(false)
		hero.performer.set_process(false)
		hero.face.set_process(false)
		hero.face.finish.set_shader_parameter("pose_time",.65)
		hero.clock=.0
		hero.speed=.0
		hero.turn=.0
		hero.heading=.0
		var jog=g.runner
		jog.reset()
		const DT:=1./60.
		for tick in range(-25,153):
			var frame:=float(tick)*DT
			var turn:=clampf(frame-.25,.0,1.)*.895*(1. if id==1 else -1.)
			var input:=Vector2(-sin(turn),-cos(turn))
			if tick<0 or tick>=101:input=Vector2.ZERO
			var step:Vector3=jog.travel(input,tick>=74,false,1.,DT,.0)
			root_body.position+=step
			var pavement:=maxf(.0,g.city.wet_footstep_height(root_body.position)-.023)
			jog.resolve(step,step,pavement,DT)
			if jog.velocity.length()>.3:root_body.rotation.y=atan2(-jog.velocity.x,-jog.velocity.z)
			g.art.animate(root_body,clampf(jog.speed/jog.RUN,.0,1.))
			hero._process(DT)
			hero.performer.sync()
			hero.drape(DT)
			if tick in [5,32,61,85,100,108,114,118,122,126,141]:
				var target:=root_body.position+Vector3.UP*.934
				var angle:=root_body.basis*Vector3(3.9 if id==1 else -3.9,.077,-1.181)
				var label:="plant%d-%03d"%[id,tick]
				print("STEP ",label," ",jog.speed," ",hero.feet[0].global_position," ",hero.feet[1].global_position)
				await shot(label,target+angle,target,29.5)
	await finish()
