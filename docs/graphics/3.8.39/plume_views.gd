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
	for i in 16:g._process(.05)
	g.game_interface.hide()
	var c:Node3D=g.city
	c.weather.select(c,g.camera,c.weather.CLEAR)
	g.player.show()
	g.player.rotation.y=.0
	g.gas=100.
	var start:Vector3=g.player.position
	var eyes:=[Vector3(-3.36,1.42,1.75),Vector3(.28,2.08,4.86),Vector3(2.69,2.83,2.64)]
	if "--time" in OS.get_cmdline_user_args():
		await bench(start)
		await finish()
		return
	for hour in [12,22]:
		c.set_clock(hour*60.)
		for i in 4:c.update_weather(g.camera,g.wind)
		g.clear_clouds()
		g.fart_cooldown=.0
		g.toot()
		if g.clouds.is_empty():
			failed=true
			break
		var plume=g.clouds.back()
		print("Source ",g.player.position," cloud ",plume.position," at ",hour)
		for j in range(1,154):
			plume.drift(1./60.,Vector3(.41,.0,-.16),c,g.camera)
			if j not in [7,21,39,65,96,131]:continue
			for k in range(3 if j in [21,65] else 1):
				var eye:Vector3=start+eyes[k]
				var aim:=start+Vector3(.0,.98,.83)
				g.camera.position=eye
				g.camera.look_at(aim)
				plume.drift(.0,Vector3.ZERO,c,g.camera)
				await shot("cloud%d_%d_%d"%[hour,j,k],eye,aim,44.)
	g.clear_clouds()
	g.sound.suspend()
	await physics_frame
	for player in g.find_children("*","",true,false):
		if player is AudioStreamPlayer or player is AudioStreamPlayer2D or player is AudioStreamPlayer3D:player.stop()
	await physics_frame
	await finish()

func bench(start:Vector3)->void:
	g._select_quality(false)
	g.pacing.automatic=false
	root.scaling_3d_scale=1.
	Engine.max_fps=0
	g.camera.fov=56.
	g.city.set_clock(845.)
	var paired:bool="--paired" in OS.get_cmdline_user_args()
	var tests:=["one","repeat","sprint","close"] if paired else ["clear","one","repeat","sprint","close","clear"]
	for test in tests:
		var stats:=PackedFloat64Array()
		var count:int={"clear":0,"one":1,"repeat":5,"sprint":2,"close":1}[test]
		var sprint:bool=test=="sprint"
		g.clear_clouds()
		for k in count:
			var gas=g.acquire_cloud()
			gas.position=start+Vector3.BACK*(.48+k*(4.4 if sprint else .0))
			gas.visual_only=sprint
			gas.strength=.55 if sprint else 1.
			gas.release_velocity=Vector3.BACK*(1.9 if sprint else 1.35)
			gas.drift(.36+k*(.85 if sprint else .55),g.wind,g.city,g.camera,1.8 if sprint else 1.)
		var eye:=start+(Vector3(-1.21,1.22,1.91) if test=="close" else Vector3(.75,2.143,4.92))
		if paired:
			await compare(test,eye,start+Vector3.UP*1.14)
			continue
		for i in range(-88,240):
			var t:=float(i)/240.
			g.camera.position=eye+Vector3.RIGHT*(.37*sin(TAU*t))
			g.camera.look_at(start+Vector3.UP*1.14)
			g.city.update_weather(g.camera,g.wind)
			g.vehicle_effects.project_lamps(g)
			var before:=Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			if i>=0:stats.append((Time.get_ticks_usec()-before)*.001)
		stats.sort()
		print("TIMING ",test," median ",stats[120]," p95 ",stats[228]," p99 ",stats[237]," over 16.67 ",stats.size()-stats.bsearch(16.6667))

# Alternate order to limit clock or thermal changes during comparison.
func compare(label:String,eye:Vector3,aim:Vector3)->void:
	var costs:=[PackedFloat64Array(),PackedFloat64Array()]
	for j in range(-1,6):
		for part in 2:
			var show_cloud:bool=posmod(j+part,2)==1
			for gas in g.clouds:gas.visible=show_cloud
			for i in range(-6,32):
				var t:=(j*32.+i)/192.
				g.camera.position=eye+Vector3.RIGHT*(.37*sin(TAU*t))
				g.camera.look_at(aim)
				g.city.update_weather(g.camera,g.wind)
				g.vehicle_effects.project_lamps(g)
				var before:=Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				if j>=0 and i>=0:costs[int(show_cloud)].append((Time.get_ticks_usec()-before)*.001)
	for points in costs:points.sort()
	print("TIMING ",label," control ",costs[0][96]," on ",costs[1][96]," delta ",costs[1][96]-costs[0][96]," p95s ",costs[0][182]," ",costs[1][182])
