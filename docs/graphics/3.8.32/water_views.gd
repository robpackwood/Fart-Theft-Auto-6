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
	var fx:Node3D=g.vehicle_effects
	var ride:Node3D=g.player_car
	g.current_car=ride
	ride.rotation=Vector3.ZERO
	ride.show()
	var tire:Vector3
	for axle:Node3D in ride.get_meta("axles"):
		if axle.position.x>.0 and axle.position.z>.0:tire=Vector3(axle.position.x,0,axle.position.z)
	print("TRACK ",tire)
	for example:int in [0,1,2,3,4,5]:
		if example==4:g.city.change_time()
		g.city.weather.select(g.city,g.camera,8 if example==5 else 4 if example==2 else 7)
		var speed:=10. if example==2 else -12. if example==3 else 23.
		var p:=Vector3(1.546,.0,10.08)
		if example==1:p=Vector3(2.686,.0,10.67)
		if example==3:p=Vector3(2.143,.0,12.27)
		for n in 180:g.art.update_surface_weather(1./60.)
		g.camera.position=p+Vector3(2.,1.,5.)
		ride.position=p
		ride.set_meta("speed",speed)
		ride.remove_meta("tire_sample")
		g._update_headlights(ride)
		fx.brake_lamps(ride,example==4)
		fx.droplets.clear()
		for n in 57:
			var before:=p+Vector3.BACK*speed*(57-n)/60.
			var after:=p+Vector3.BACK*speed*(56-n)/60.
			ride.position=after
			fx.advance(1./60.)
			g._animate_wheels(ride,speed/60.,.0,1./60.)
			if fx.has_method("wet_trail"):
				fx.update_trail(ride,before,after,true,false,g.camera,absf(speed),g.city.weather.film)
			else:fx.update_trail(ride,before,after,g.city.wet,false,g.camera,absf(speed))
		var tag:="splash%d-"%example
		var axle:=p+tire
		var rear:=axle+Vector3(.31,.167,.99)
		if example==3:
			rear=p+Vector3(tire.x,.167,-tire.z-.61)
			await shot(tag+"reverse",p+Vector3(3.714,.578,-4.),rear,35.)
			continue
		await shot(tag+"tire",axle+Vector3(2.03,.452,1.84),rear,34.)
		await shot(tag+"track",p+Vector3(2.83,1.218,6.219),p+Vector3(.438,.471,1.54),41.)
		if example in [0,1,4]:
			await shot(tag+"side",p+Vector3(-5.6,.803,.3),p+Vector3(.37,.447,.73),35.)
			await shot(tag+"drive",p+Vector3(.264,2.618,7.24),p+Vector3(.0,.571,.39),52.)
	await finish()
