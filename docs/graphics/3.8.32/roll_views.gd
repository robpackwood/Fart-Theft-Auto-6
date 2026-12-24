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
	g._start_run(true)
	g.game_interface.hide()
	for other in g.vehicle_obstacles:other.hide()
	for person in g.people:person.hide()
	g.player.hide()
	var p:=Vector3(.0,.0,15.87)
	var driver:Node3D=g.player_car
	g.current_car=driver
	var dt:=1./120.
	for id in [0,1,7,10]:
		var car:Node3D=g.make_car(p,g.CORAL if id==10 else Color("526f99"),false,id if id<10 else 0)
		g.vehicle_obstacles.assign([car])
		car.rotation.y=.0 if id==1 else PI*.5
		var frame:="%02d-"%id
		var pace:=32. if id==7 else 26.
		var point:=p+Vector3.BACK*(2.2 if id==1 else 1.)+Vector3.RIGHT*.345
		g.bodywork.hit(car,point,pace)
		if not g.rollovers.hit(g,car,Vector3.FORWARD,point,pace,Vector3.FORWARD*pace):
			failed=true
			continue
		var roll:RefCounted=g.rollovers.active[car]
		var peak:=.0
		var gap:=.0
		var land:=.0
		var elapsed:=.0
		for i in 660:
			var old:float=roll.angle
			g.rollovers.advance(g,dt)
			if not g.rollovers.is_active(car):break
			elapsed+=dt
			peak=maxf(peak,roll.height-.63)
			gap=maxf(gap,roll.lift)
			var tag:=""
			if i==39:tag="third"
			if i==79:tag="apex"
			if old<.91 and roll.angle>=.91:tag="tip"
			if old<3.0 and roll.angle>=3.:tag="roof"
			if old<4.71 and roll.angle>=4.71:tag="side"
			if land==.0 and roll.landed:
				land=elapsed
				tag="land"
			if tag!="":
				var at:=car.position
				await shot(frame+tag,at+Vector3(-4.24,1.34,6.74),at+Vector3(.0,1.658,.0),33. if tag not in ["third","apex"] else 53.)
		print("ROLL ",id," peak rise %.3f air %.3f landed %.3f stopped %.3f distance %.2f"%[peak,gap,land,elapsed,p.distance_to(car.position)])
		g.rollovers.reset(car)
		car.hide()
	g.current_car=null
	await finish()
