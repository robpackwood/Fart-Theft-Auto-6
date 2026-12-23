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
	for i in 3:
		var bay:Dictionary=g.depot.bays[i]
		var car:Node3D=bay.car
		var where:Vector3=car.position
		car.show()
		await shot("precinct"+str(i),where+Vector3(-3.85,1.393,-5.58),where+Vector3(.13,1.07,.0),33.)
	for car in g.vehicle_obstacles:car.hide()
	var p:=Vector3(1.46,0.,10.)
	for i in 4:await process_frame
	for night in [false,true]:
		if night:
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		for i in 3:
			var u:RefCounted=g.pursuit.team[i]
			var car:Node3D=u.car
			var scale:float=car.get_meta("length_ratio")
			car.position=p
			car.rotation=Vector3.ZERO
			car.show()
			var h:float=[.74,.88,.65][i]
			var frame:=["cruiser","utility","interceptor"][i] as String
			g.vehicle_effects.set_running_lenses(car,night)
			g.vehicle_effects.brake_lamps(car,night)
			u.flash.update(night,.052-u.flash.offset,true)
			var aim:=p+Vector3(0.,h,-.24)
			if not night:
				await shot(frame,p+Vector3(3.36,1.235,-4.76)*scale,aim,31.)
				await shot(frame+"-rear",p+Vector3(-3.33,1.4,4.77)*scale,p+Vector3(0,h,.218),31.)
				await shot(frame+"-side",p+Vector3(-6.3*scale,1.212,.08),p+Vector3(0.,h,0.),27.)
				await shot(frame+"-roof",p+Vector3(1.17,h+1.332,-1.69),p+Vector3(0.,h*2,.072),32.)
				g.boarding.door.open(car,-1.)
				g.boarding.door.move(.987)
				await shot(frame+"-open",p+Vector3(-3.01,h+.754,1.689)*scale,p+Vector3(-.618,h,-.411),44.)
				await shot(frame+"-cab",p+Vector3(-1.925,h+.596,.102)*scale,p+Vector3(-.101,h+.158,-.536),43.)
				g.boarding.door.release()
			else:
				await shot(frame+"-night",p+Vector3(-3.03,.926,-5.115)*scale,aim,30.)
				u.flash.update(true,.386-u.flash.offset,true)
				await shot(frame+"-blue",p+Vector3(3.09,1.42,5.07)*scale,p+Vector3(0,h,.219),31.)
			u.flash.update(false,0.,true)
			car.hide()
	# A line of units using the real pursuit steering and rolling wheels.
	for i in 3:
		var unit:RefCounted=g.pursuit.team[i]
		var police:Node3D=unit.car
		police.show()
		police.transform=Transform3D(Basis.IDENTITY,Vector3(-2.46+i*2.44,0.,16.37+4.1*abs(i-1)))
		police.set_meta("road_speed",11.)
		for j in 34:
			g.pursuit._drive(g,unit,Vector3(-2.46+i*2.44,0.,-44.),17.,1./60.)
		g.vehicle_effects.set_running_lenses(police,true)
		unit.flash.update(true,(.04 if i!=1 else .392)-unit.flash.offset,true)
	var centre:Vector3=g.pursuit.team[1].car.position
	await shot("convoy",centre+Vector3(3.,.664,-10.),centre+Vector3(0.,.87,1.94),28.,-.038)
	await finish()
