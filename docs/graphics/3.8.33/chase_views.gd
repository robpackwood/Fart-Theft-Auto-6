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
	if version not in ["3.8.31","3.8.32","3.8.33"]:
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



# Distance approaching a right-hand turn. Two seconds of acceleration,
# one second of cruise and a 1.5 second braking zone ending at 8 m/s.
func drive_sample(car:Node3D,t:float)->void:
	var speed:=.0
	var length_m:=.0
	var heading:=.0
	var rate:=.0
	var pitch:=.0
	var corner:=1.3
	var lane:=1.53
	var radius:=8.*corner/(PI*.5)
	var base:=Vector3(lane,0,lane+radius)
	if t<2.:
		speed=t*13.
		length_m=t*t*6.5
		pitch=.031*smoothstep(.0,.19,t)*(1.-smoothstep(1.85,2.,t))
	elif t<3.:
		speed=26.
		length_m=26.+(t-2.)*26.
	elif t<4.5:
		var u:=t-3.
		speed=26.-u*12.
		length_m=52.+26.*u-6.*u*u
		pitch=-.042*smoothstep(.0,.16,u)*(1.-smoothstep(1.275,1.5,u))
	else:
		speed=8.
		heading=-PI*.5*clampf((t-4.5)/corner,.0,1.)
		rate=-8./radius*smoothstep(4.5,4.62,t)*(1.-smoothstep(5.68,5.8,t))
		base+=Vector3(radius*(1.-cos(heading)),0,radius*sin(heading))
		length_m=77.5
		if t>5.8:
			var u:=t-5.8
			base.x+=8.*u+4.*u*u
			speed+=8.*u
	car.position=base+Vector3.BACK*(77.5-length_m)
	car.rotation=Vector3(0,heading,0)
	car.set_meta("yaw_rate",rate)
	car.set_meta("body_pitch",pitch)
	car.set_meta("body_roll",-rate*.033)
	car.set_meta("side_speed",rate*.58)
	car.set_meta("speed",speed)

func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.player.hide()
	g.passenger=false
	g.current_car=g.player_car
	var car:Node3D=g.player_car
	g.close_camera=true
	var cabin:Node3D=car.get_node("Cockpit")
	cabin.set_process(false)
	for other:Node3D in g.vehicle_obstacles:
		if other!=car and (absf(other.position.x-1.53)<3.15 or absf(other.position.z-1.53)<3.15):other.hide()
	car.show()
	var angles:={30:"start",150:"fast",232:"brake",277:"turn-in",314:"apex",343:"turn-out",388:"away"}
	for light in 2:
		if light:
			if not g.city.night:g.city.change_time()
			g.city.weather.select(g.city,g.camera,6)
		for i in 422:
			var t:=float(i)/60.
			g.game_time=t
			drive_sample(car,t)
			g.player.position=car.position
			cabin._process(1./60.)
			g.vehicle_effects.brake_lamps(car,t>3. and t<4.5)
			g.update_camera(1. if i==0 else 1./60.)
			if not angles.has(i):continue
			var tag:String=angles[i]+("-wet" if light else "")
			var c:Camera3D=g.camera
			print("EYE ",tag," ",car.to_local(c.position)," fov ",c.fov," roll ",g.chase_roll)
			# Save the actual chase frame with its roll and field of view.
			var before:=c.transform
			await shot(tag,c.position,c.position-c.basis.z,c.fov,g.chase_roll)
			c.transform=before
	await finish()
