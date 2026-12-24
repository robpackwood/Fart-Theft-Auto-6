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
	var p:=Vector3(.35,.0,11.82)
	for id in [0,3,7,10,11]:
		var car:Node3D=g.make_car(p,g.CORAL if id==10 else Color("42658d"),false,id if id<10 else 0) if id!=11 else g.player_car
		car.rotation=Vector3.ZERO
		car.position=p
		car.show()
		g.current_car=car
		var rig:RefCounted=g.vehicle_effects.control(car)
		if rig.has_method("tune"):rig.tune(id)
		var frame:="%02d-"%id
		var hub:Node3D=car.get_meta("axles")[0]
		for axle:Node3D in car.get_meta("axles"):
			if axle.position.z<.0 and axle.position.x>.0:hub=axle
		var tire:MeshInstance3D=hub.get_child(0)
		for j in 2:
			rig.steer_angle=-.28*j
			rig.pitch=-.009*j
			rig.bank=-.027*j
			rig.travel=.185*j
			g.vehicle_effects.suspension.pose(car,g.city,rig,1./60.,null,null,false)
			var foot:=tire.global_position
			foot.y=.0
			var name:=frame+("bent" if j else "still")
			await shot(name+"-contact",foot+Vector3(.938,.069,-.312),foot+Vector3(.0,.102,.0),18.8)
			await shot(name+"-corner",foot+Vector3(1.525,.291,-1.05),foot+Vector3(.0,.41,.0),35.)
		g.vehicle_effects.release_driver(car)
		car.hide()
	g.current_car=null
	await finish()
