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


func motion(tag:String,base:Vector3,aim:Vector3,step:Vector3,lens:float)->void:
	g.camera.position=base
	g.camera.look_at(aim)
	g.camera.fov=lens
	g.player.position=base
	g.view_lens.set_shader_parameter("aperture",.0)
	g.camera.reset_physics_interpolation()
	g.city.update_weather(g.camera,g.wind)
	for i in 10:await process_frame
	var stamps:=PackedFloat32Array()
	var last:=PackedFloat32Array()
	var recent:=PackedFloat32Array()
	var flashes:=0
	var peak:=.0
	var worst:=.0
	for i in 66:
		g.camera.position=base+step*i
		g.camera.reset_physics_interpolation()
		await process_frame
		RenderingServer.force_draw(false,1./60.)
		var shot:=root.get_texture().get_image()
		if shot.get_size()!=Vector2i(2560,1440):failed=true
		if i in [0,33,65]:shot.save_jpg("user://"+tag+str(i)+".jpg",.962)
		shot.resize(192,108,Image.INTERPOLATE_LANCZOS)
		var sample:=PackedFloat32Array()
		var level:=.0
		for y in range(9,99):
			for x in range(11,181):
				var luma:=shot.get_pixel(x,y).get_luminance()
				level+=luma
				sample.append(luma)
		level/=sample.size()
		if i>0:peak=maxf(peak,absf(level-stamps[-1]))
		stamps.append(level)
		if i>1:
			for j in sample.size():
				var change:=minf(absf(last[j]-sample[j]),absf(last[j]-recent[j]))
				if (last[j]-sample[j])*(last[j]-recent[j])<=.0:continue
				worst=maxf(worst,change)
				if change>.25:flashes+=1
		recent=last
		last=sample
	print("MEASURE ",tag," 979200 comparisons, changes above .25 ",flashes," max return ",snappedf(worst,.001)," max average step ",snappedf(peak,.00001))
	if peak>.026:failed=true

func run()->void:
	if not setup():return
	g.city.change_time()
	await motion("canopy",Vector3(193.,1.47,-411.381),Vector3(195.18,14.61,-419.513),Vector3.RIGHT*.048,59.)
	await motion("glide",Vector3(65.,52.,-529.),Vector3(89.,64.,-311.),Vector3.RIGHT*.132,20.)
	await motion("floor",Vector3(188.81,72.3,-412.11),Vector3(195.,75.8,-419.471),Vector3.RIGHT*.103,44.)
	await motion("hold",Vector3(191.81,72.3,-412.11),Vector3(198.,75.8,-419.471),Vector3.ZERO,44.)
	await motion("slow",Vector3(191.81,72.3,-412.11),Vector3(198.,75.8,-419.471),Vector3.RIGHT*.007,44.)
	await finish()
