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
	g.campaign.start_as(2)
	g.campaign.close_phone()
	for i in 15:g._process(.05)
	g.game_interface.hide()
	g.player.hide()
	g.city.weather.select(g.city,g.camera,g.city.weather.CLEAR)
	var places:={}
	for door in g.city.shops_open:
		if door.kind in ["coffee","laundry","bell","pizza"] and not places.has(door.kind):
			places[door.kind]=door
	for kind in places:
		var place:Dictionary=places[kind]
		var at:Vector3=place.lot.position
		g.player.position=at+Vector3(3.24,0.,7.5)
		g.city.set_clock(840. if kind in ["laundry","coffee"] else 1254.)
		g.stores.outside(.05)
		var eye:=at+Vector3(2.74,1.57,6.)
		var look:=at+Vector3(.0,1.39,-.48)
		g.camera.position=eye
		g.camera.look_at(look)
		g.city.shopfronts.warm(place.step)
		for k in 13:
			g.city.update_weather(g.camera,g.wind)
			await process_frame
		if "crew" in g.stores:
			g.stores.crew.phase=.0
			g.game_time=19.3
			g.stores.crew.time=g.game_time
			g.stores.crew._stage(.0,true)
		var offsets:=[.0,4.21,6.3,11.9] if kind in ["coffee","laundry"] else [.0]
		for j in offsets.size():
			while g.game_time+.011<19.3+offsets[j]:
				g.game_time+=.03
				g.city.update_weather(g.camera,g.wind)
			g.game_time=19.3+offsets[j]
			g.Attention.now=g.game_time
			if "crew" in g.stores:
				print("SHIFT ",kind," ",j," ",g.stores.crew.phase," ",g.stores.crew.clerk.position)
			await shot("%s-work%d"%[kind,j],eye,look,25.)
	await finish()
