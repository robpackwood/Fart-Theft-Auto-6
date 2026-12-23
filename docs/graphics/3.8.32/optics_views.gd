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
	const Fleet=preload("res://scripts/fleet.gd")
	var p:=Vector3(1.52,0.,11.75)
	var lineup:Array[Node3D]=[]
	for i in 11:
		var color:Color=Color(Fleet.COLORS[i]) if i in range(1,10) else g.CORAL if i==10 else Color("5c7f9a")
		var car:Node3D=g.make_car(p,color,false,i if i<10 else 0)
		car.hide()
		lineup.append(car)
	for i in 3:await process_frame
	for i in [0,1,2,5,6,7,8,9]:
		var car:Node3D=lineup[i]
		var frame:="%02d-"%i
		var front:float=car.get_meta("length_ratio")*2.274
		var rear:float=car.get_meta("length_ratio")*2.28-(.21 if i==6 else 0.)
		var h:float=[.602,.474,.399,.0,.0,.72,.96,.814,.717,.901][i]
		var r:float=[.836,.721,.74,.0,.0,.97,.966,.935,.931,.956][i]
		var nose:=p+Vector3(-.616,h,-front+.067)
		var boot:=p+Vector3(.661,r,rear-.064)
		car.show()
		await shot(frame+"profile",p+Vector3(-6.646,.968,1.653),p+Vector3(0.,r-.116,.0),25.34)
		await shot(frame+"projector",nose+Vector3(-.396,.086,-.757),nose,23.67)
		await shot(frame+"rear",boot+Vector3(.326,.094,.835),boot,25.66)
		g.vehicle_effects.brake_lamps(car,true)
		g.vehicle_effects.reverse_lamps(car,true)
		g.vehicle_effects.turn_signal(car,1.,true)
		await shot(frame+"braking",p+Vector3(.725,r+.385,rear+2.446),p+Vector3(.08,r-.17,rear-.108),31.72)
		g.vehicle_effects.set_running_lenses(car,true)
		await shot(frame+"lit",p+Vector3(.356,h+.326,-front-2.156),p+Vector3(.115,h-.077,-front+.092),30.75)
		g.vehicle_effects.turn_signal(car,-1.,true)
		var mirror:=car.to_global(Vector3(-1.004,[.987,.86,.874,.0,.0,1.124,1.275,1.231,1.079,1.307][i],[-.61,-.41,-.442,.0,.0,-.626,-.618,-.744,-.58,-.785][i]))
		await shot(frame+"mirror",mirror+Vector3(-.308,.083,-.671),mirror,26.)
		g.boarding.door.open(car,-1.)
		g.boarding.door.move(.96)
		await shot(frame+"open",p+Vector3(-2.887,h+.687,-2.275),p+Vector3(-1.049,h+.236,-.579),38.)
		g.boarding.door.release()
		car.hide()
	await finish()
