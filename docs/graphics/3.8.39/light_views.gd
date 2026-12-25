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
	for i in 20:g._process(.05)
	g.game_interface.hide()
	var c:Node3D=g.city
	c.weather.select(c,g.camera,c.weather.CLEAR)
	print("Player and car ",g.player.position," ",g.player_car.position)
	for hour in [8,12,17,18,22]:
		c.set_clock(hour*60.)
		await shot("crossing-%02d"%hour,Vector3(3.68,2.05,10.9),Vector3(-1,3.,-9),59.)
		await shot("roofs-%02d"%hour,Vector3(12.,19.,27.),Vector3(-6.,4.,-6.),57.)
		if RenderingServer.get_current_rendering_method()=="gl_compatibility" and hour<19 and "atlas" in c.street_shadows:
			check_elevation(c)
	await finish()

# Compare projected points on real roofs to the live Compatibility depth
# pass. Centring each probe on a large roof avoids rasterisation tolerances.
func check_elevation(c:Node3D)->void:
	var atlas:Image=c.street_shadows.atlas.get_image()
	var axis:Vector3=c.sun.global_basis.z
	var count:=0
	var hits:=0
	for box:AABB in c.street_shadows.volumes:
		if box.size.x<8. or box.size.z<8.:continue
		var centre:=box.get_center()
		var p:=Vector2(centre.x,centre.z)-Vector2(axis.x,axis.z)*box.end.y/maxf(axis.y,.18)
		var uv:=p/270.+Vector2(.5,.5)
		if uv.x<=0. or uv.y<=0. or uv.x>=1. or uv.y>=1.:continue
		var value:=atlas.get_pixelv(Vector2i(uv*Vector2(atlas.get_size())))
		count+=1
		if value.g>.95 and value.r*64.-24.>=minf(box.end.y,40.)-.25:hits+=1
	print("Projected roofs ",hits," / ",count)
	if count<12 or hits<.99*count:failed=true
