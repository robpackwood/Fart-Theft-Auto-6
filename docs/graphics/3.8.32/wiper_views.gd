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
	for car in g.vehicle_obstacles:car.hide()
	g.vehicle_obstacles.clear()
	const Fleet=preload("res://scripts/fleet.gd")
	var p:=Vector3(1.52,0.,11.75)
	g.city.weather.select(g.city,g.camera,6)
	for n in 180:g.art.update_surface_weather(1./60.)
	var bases:=[.96,.83,.84,.94,.94,1.1,1.32,1.22,1.05,1.31,.92,.97,.98,1.25,.85]
	var across:=[.81,.66,.80,.943,.959,.871,.83,.96,.865,.906,.64,.85,.84,.97,.682]
	var lifts:=[.21,.17,.16,.26,.28,.24,.24,.23,.197,.234,.254,.195,.19,.23,.16]
	for i:int in [11,6,1,3,4,10,14,0,2,5,7,8,9,12,13]:
		var color:Color=Color(Fleet.COLORS[i]) if i in range(1,10) else g.CORAL if i==10 else Color("5c7f9a")
		var car:Node3D=g.make_car(p,color,false,i if i<10 else 0) if i<11 else g.player_car if i==11 else g.pursuit.team[i-12].car
		g.current_car=car
		g.wiper_cycle=.0
		g.vehicle_obstacles.assign([car])
		car.position=p
		car.rotation=Vector3.ZERO
		car.show()
		var focus:=p+Vector3(0.,bases[i]+lifts[i],-across[i])
		var ratio:=float(car.get_meta("length_ratio",1.))
		var eye:=focus+Vector3(-.381,.803,-2.728)
		var tag:="car%02d-"%i
		g.camera.position=eye
		g.camera.look_at(focus)
		for n in 71:
			g._update_wagon_wipers(1./60.)
			if n==0 and i in [11,6,3,10]:await shot(tag+"park",eye,focus,22.)
			if n==12 and i in [11,6,0,10,14]:
				await shot(tag+"half",eye,focus,22.)
				await shot(tag+"angle",focus+Vector3(-1.586,.311,-.783),focus+Vector3(-.28,.0,.0),32.)
			if n==40 and i==11:await shot(tag+"return",eye,focus,22.)
			if n==25:
				await shot(tag+"top",eye,focus,22.)
				if i in [11,6,1,3,10]:
					await shot(tag+"ride",p+Vector3(-2.73,1.24,-4.406)*ratio,focus+Vector3(0.,-.212,.0),33.)
					await shot(tag+"lip",focus+Vector3(.0,.276,-1.74),focus,24.)
		car.hide()
	g.current_car=null
	await finish()
