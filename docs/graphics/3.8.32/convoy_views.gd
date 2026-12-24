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
	g.player.hide()
	g.stores.wardrobe.cast_lead(2)
	for person in g.people:person.position=Vector3(65.,0.,65.)
	var hz:=60
	var offset:=false
	var gang:RefCounted=g.pursuit
	var dt:=1./hz
	var target:Node3D=g.player_car
	var start:=Vector3(1.46,.0,45.)
	target.transform=Transform3D(Basis.IDENTITY,start)
	target.show()
	g.current_car=target
	g.heat=5.5
	g.vehicle_obstacles.assign([target])
	for i in 3:
		var u:RefCounted=gang.team[i]
		gang._park(g,u)
		u.showing=true
		u.arriving=false
		u.seen=true
		u.car.show()
		u.car.transform=target.transform
		u.car.position.z+=12.+10.*i
		if offset and i==2:u.car.position.x=-1.447
		u.car.set_meta("road_speed",22.+i)
		g.vehicle_obstacles.append(u.car)
	var last:=18.
	for i in hz*7:
		var t:float=float(i)/hz
		var speed:=maxf(.0,18.-maxf(.0,t-2.35)*13.)
		target.position.z-=(speed+last)*.5*dt
		last=speed
		target.set_meta("speed",speed)
		target.set_meta("wake_velocity",Vector3.FORWARD*speed)
		g.player.position=target.position
		g.game_time+=dt
		gang.age+=dt
		for k in 3:
			var u:RefCounted=gang.team[k]
			gang._chase(g,u,k,target,dt)
		g._animate_wheels(target,speed*dt,.0,dt)
		g.vehicle_effects.brake_lamps(target,t>2.35)
		if i not in [100,152,242,345]:continue
		var centre:=target.position
		for unit in gang.team:
			unit.flash.update(true,(.044 if unit==gang.team[1] else .392)-unit.flash.offset,true)
		print("CHASE ",i," ",gang.team[0].car.position-centre," ",gang.team[1].car.position-centre," ",gang.team[2].car.position-centre)
		await shot("pass"+str(i),centre+Vector3(-4.,4.05,-7.11),centre+Vector3(-.68,1.,5.7),35.,-.03)
		await shot("road"+str(i),centre+Vector3(-1.65,23.,14.),centre+Vector3(-1.54,.1,12.),65.,-PI*.5)
		await shot("lead"+str(i),centre+Vector3(-3.57,1.32,-7.46),centre+Vector3(-1.,.93,2.14),24.,-.052)
	await finish()
