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
	g.player.hide()
	var c:Node3D=g.city
	c.weather.select(c,g.camera,c.weather.CLEAR)
	c.set_clock(14.*60.)
	for car in g.vehicle_obstacles:car.hide()
	var blue:Node3D=g.player_car
	blue.show()
	var at:=Vector3(-1.55,0.,4.)
	blue.position=at
	blue.rotation=Vector3.ZERO
	g.player.position=at
	var door:Node3D=g.boarding.door
	var eye:=at+Vector3(-3.15,.56,-1.33)
	var target:=at+Vector3(-.88,.46,-.43)
	await shot("sill-clean",eye,target,23.)
	await shot("tread-clean",at+Vector3(-2.5,.415,-.99),at+Vector3(-.92,.35,-1.32),31.)
	var finish:RefCounted=blue.get_meta("road_finish") if blue.has_meta("road_finish") else null
	if finish:
		for i in 160:
			var p:Vector2=c.island.shore(.89+.26*i/160.,12.)
			finish.sample(c,Vector3(p.x,.0,p.y),.1)
		print("After coast ",finish.uploaded)
	await shot("sill-dust",eye,target,23.)
	await shot("tread-sand",at+Vector3(-2.5,.415,-.99),at+Vector3(-.92,.35,-1.32),31.)
	await shot("coast-car",at+Vector3(-4.68,1.16,4.32),at+Vector3(0.,.72,.0),29.)
	door.open(blue,-1.,false)
	door.move(.69)
	await shot("sill-door",at+Vector3(-3.6,.54,-1.3),at+Vector3(-1.,.64,-.04),29.)
	door.release()
	if finish:
		c.weather.select(c,g.camera,c.weather.STORM)
		for i in 30:finish.sample(c,at,.1)
		c.weather.select(c,g.camera,c.weather.CLEAR)
		for i in 100:finish.sample(c,at,.1)
		print("After 10 s ",finish.uploaded)
	await shot("sill-wet",eye,target,23.)
	await shot("bonnet",at+Vector3(-1.21,1.2,-1.66),at+Vector3(.02,.903,-1.82),17.)
	if finish:
		for i in 500:finish.sample(c,at,.1)
		print("After 60 s ",finish.uploaded)
	await shot("bonnet-dry",at+Vector3(-1.21,1.2,-1.66),at+Vector3(.02,.903,-1.82),17.)
	g.bodywork.restore(blue)
	await shot("sill-serviced",eye,target,23.)
	await finish()
