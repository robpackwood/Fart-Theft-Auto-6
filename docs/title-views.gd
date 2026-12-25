extends SceneTree
# Render the menu backgrounds from actual game geometry in a disposable profile.
const Driver:=preload("res://tests/test_driver.gd")
const Menu:=preload("res://scripts/title_backdrop.gd")
var g:Driver
var failed:=false
var preview:="--proof" in OS.get_cmdline_user_args()

func _initialize()->void:call_deferred("run")

func shot(id:int,eye:Vector3,target:Vector3,lens:float,roll:=.0)->void:
	var camera:=g.camera
	camera.position=eye
	camera.look_at(target)
	camera.rotate_object_local(Vector3.BACK,roll)
	camera.fov=lens
	camera.reset_physics_interpolation()
	g.city.update_weather(camera,g.wind)
	g.city.island.ocean.track(g)
	g.stores.windows.update(eye,{})
	# Use the driving camera's light projections on the wet street.
	g.vehicle_effects.project_lamps(g)
	for i in 8:
		g.art.update_surface_weather(.06)
		g.city.signals.update(g.city,.03)
		await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var name:String=Menu.VIEWS[id].get_file()
	print("PLATE ",name," ",image.get_size()," ",eye," ",target)
	if image.get_size()!=root.content_scale_size or image.save_png("user://"+name)!=OK:failed=true

func edge_light(color:Color,p:Vector3,power:float)->OmniLight3D:
	var lamp:=OmniLight3D.new()
	g.add_child(lamp)
	lamp.position=p
	lamp.light_color=color
	lamp.light_energy=power
	lamp.omni_range=7.
	return lamp

func place(car:Node3D,p:Vector3,heading:float)->void:
	car.position=p
	car.rotation.y=heading
	car.show()
	g.player.position=p
	g.current_car=car
	g._update_headlights(car)
	g.vehicle_effects.set_running_lenses(car,true)
	car.reset_physics_interpolation()

func run()->void:
	var path:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not OS.get_user_data_dir().simplify_path().begins_with(path+"/") or DisplayServer.get_name()=="headless":
		push_error("Use a disposable renderer profile under .build-tools/test-runs")
		quit(2)
		return
	seed(9673)
	root.unfocusable=true
	root.position=Vector2i(60,80)
	root.gui_disable_input=true
	root.content_scale_size=Vector2i(1280,720) if preview else Vector2i(3840,2160)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.pacing.automatic=false
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.player.hide()
	g.player_car.hide()
	g.camera.cull_mask=0xfffff
	g.camera.far=3600.
	g.view_lens.set_shader_parameter("aperture",0.)
	root.scaling_3d_scale=1.
	root.msaa_3d=Viewport.MSAA_4X
	var c:=g.city
	var line=g.metro.tracks[1]
	c.set_lighting(true,false)
	c.toggle_rain(g.camera)
	for i in 14:g.art.update_surface_weather(.08)
	await shot(0,Vector3(199,1.56,-46),Vector3(224,13,-76),64.,-.018)
	var coupe:=g.player_car
	var p:=Vector3(46,0,-2)
	place(coupe,p,-.29)
	var cop:=g.police
	cop.position=p+Vector3(-.64,0,7.34)
	cop.rotation.y=.18
	cop.show()
	g.patrol_effects.update(true,.271,true)
	g._update_headlights(cop)
	var rim:=edge_light(Color("ffab66"),p+Vector3(-2.74,2.125,2.22),4.4)
	var neon:=edge_light(Color("51d6ff"),p+Vector3(2.8,2.898,-1.82),5.65)
	await shot(1,p+Vector3(3.61,.48,-6.04),Vector3(46.835,.46,-1.52),34.,-.041)
	rim.hide()
	neon.hide()
	cop.hide()
	coupe.hide()
	g.current_car=null
	c.toggle_rain(g.camera)
	c.set_lighting(false,true)
	line.frame_train(137.,0.)
	await shot(2,Vector3(152,19,-21),Vector3(128,12,-89),42.)
	c.set_lighting(true,false)
	var fair:=g.midway
	g.player.position=fair.MOUTH
	g.camera.position=fair.MOUTH
	fair.crowd.complete()
	fair.advance(.09)
	line.frame_train(184.,0.)
	await shot(4,Vector3(171.269,10.68,-74.53),Vector3(178.1375,7.1,-105.6216),49.,-.027)
	c.toggle_rain(g.camera)
	line.reset(3,-1)
	line.frame_train(182.,0.)
	await shot(6,Vector3(157,16.81,-63.63),Vector3(180.4317,14.,-80.87299),44.,.022)
	var red:=g.make_car(Vector3.ZERO,Color("ff3825"),false,1)
	for entry in g.stores.registry.fronts:
		if entry.title!="FLATULENT RECORDS":continue
		var n:Vector3=entry.normal
		var side:=Vector3.UP.cross(n)
		var edge:Vector3=entry.edge
		edge.y=0.
		place(red,edge+side*.36+n*3.31,atan2(n.x,n.z)+2.03)
		rim.position=red.position+side*2.5+Vector3.UP*2.
		neon.position=red.position-side*3.+Vector3.UP*1.67
		rim.show()
		neon.show()
		await shot(3,edge+Vector3.UP*.58+n*10.5-side*2.12,edge+Vector3.UP*1.41-side*1.31,36.,-.017)
		neon.hide()
		rim.hide()
		break
	red.hide()
	var diner:Vector3=c.castle_stops[0]
	p=diner+Vector3(4.,0.,3.8)
	place(coupe,p,1.25)
	g.vehicle_effects.running_lamps(coupe,true,true)
	g.vehicle_effects.brake_lamps(coupe,true)
	await shot(5,p+Vector3(5.44,.92,3.63),p+Vector3(-2.17,1.22,.32),40.,-.012)
	coupe.hide()
	place(red,Vector3(143,0,-68),-1.518)
	rim.position=red.position+Vector3(2.65,1.99,2.28)
	neon.position=red.position+Vector3(-3.1,1.41,-1.55)
	rim.show()
	neon.show()
	await shot(7,Vector3(149.4,.57,-71.95),Vector3(143.97,.54,-66.71),35.,-.022)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	for plate in Menu.VIEWS:
		if not FileAccess.file_exists("user://"+plate.get_file()):failed=true
	if not failed:print("PASS title plates")
	quit(int(failed))
