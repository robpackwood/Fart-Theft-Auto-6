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
	g.player.position=p
	g.game_time=1.729
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.65)
	g.player.hide()
	g.city.set_clock(916.)
	for actor in g.people:actor.hide()
	print("CLOSET ",g.art.residents.builds.size())
	for j in [14,19,25,33,38,43,49,57]:
		for i in 5:
			var actor:Node3D=g.people[j+i]
			actor.position=p+Vector3((i-2)*.897,0,.092*sin(float(i+j)))
			actor.rotation.y=PI+.22*sin(i*.67+j*2.4)
			actor.show()
			var face:MeshInstance3D=actor.get_meta("portrait")
			var body:ShaderMaterial=actor.get_meta("clothing")
			var player:AnimationPlayer=actor.get_meta("animation")
			player.active=true
			player.advance(.464)
			player.pause()
			face.set_process(false)
			face.finish.set_shader_parameter("pose_time",1.975)
			print("SUBJECT ",j+i," ",face.mesh.resource_path," ",body.get_shader_parameter("wardrobe")," ",body.get_shader_parameter("pattern")," ",face.finish.get_shader_parameter("silver"))
		await shot("row%d"%j,p+Vector3(0.,1.45,6.11),p+Vector3(0,.923,0),25.)
		if j in [25,49]:
			for i in 5:
				var actor:Node3D=g.people[j+i]
				var player:AnimationPlayer=actor.get_meta("animation")
				player.active=true
				g.art.animate(actor,.42,1.27)
				player.play(&"Human Armature|Walk",0.)
				player.seek((.13+.171*i)*player.current_animation_length,true)
				for sample in 8:player.advance(.04)
				player.pause()
			await shot("walk%d"%j,p+Vector3(0.,1.45,6.11),p+Vector3(0,.923,0),25.)
		for i in 5:g.people[j+i].hide()
	await finish()
