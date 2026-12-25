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
	for id in [23,39,25,37,16,18]:
		var actor:Node3D=g.people[id]
		var hand:Node
		if actor.has_meta("shoulder_transfer") and "carry" in actor.get_meta("shoulder_transfer"):
			hand=actor.get_meta("shoulder_transfer").carry
		actor.position=p
		actor.rotation.y=PI
		actor.show()
		var face:MeshInstance3D=actor.get_meta("portrait")
		var player:AnimationPlayer=actor.get_meta("animation")
		player.active=true
		player.play(&"Human Armature|Idle",0.)
		player.seek(.54,true)
		player.speed_scale=.0
		face.set_process(false)
		face.finish.set_shader_parameter("pose_time",1.975)
		var tag:="hand%d"%id
		if hand:print("BIND ",id," ",hand.unit," ",hand.span)
		for stage in 3:
			if stage==2:
				player.play(&"Human Armature|Walk",.0)
				player.seek(.21,true)
			if hand:
				for i in 32:
					hand.follow(actor,player,.041,(2.34 if stage==1 else 9.)-hand.phase*13.+13.)
			for i in 4:await process_frame
			var label:=tag+"-"+str(stage)
			await shot(label,p+Vector3(-1.23,1.24,2.43),p+Vector3(0,.95,0),43.)
			if not hand:continue
			var q:Vector3=hand.item.global_position
			print("ITEM ",label," ",hand.item.name," ",q-p," wrist ",hand.wrist.origin," glance ",hand.lift)
			if stage==1 and hand.kind==0:
				var slot:Vector3=hand.item.to_global(hand.SLOT)
				var lip:Vector3=face.to_global(hand.mouth)
				print("SLOT ",id," ",slot-lip)
				await shot(label+"-profile",lip+Vector3(.61,.015,.1),lip,26.)
			if stage==1 and hand.kind==1:
				await shot(label+"-screen",q+Vector3(-.232,.229,-.39),q,28.)
			if stage==1 or stage==0 and id in [23,39,25]:
				if hand.kind==2:q.y-=.15
				await shot(label+"-detail",q+Vector3(-.57,.21,.55),q,37.)
		actor.hide()
	await finish()
