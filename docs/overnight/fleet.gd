extends SceneTree

# Capture every series on the same section of road at production lighting
# and camera settings. Inspect vehicle assembly and wheel pivots separately.
var g:Node3D
var requests:=OS.get_cmdline_user_args()
var failed:=false
func _initialize()->void:call_deferred("run")

func frame(tag:String,eye:Vector3,focus:Vector3,fov:float)->void:
	g.camera.fov=fov
	g.camera.position=eye
	g.camera.look_at(focus)
	g.camera.reset_physics_interpolation()
	for i in 8:
		await process_frame
		RenderingServer.force_draw(false)
	var image:=root.get_texture().get_image()
	if image.get_size()!=Vector2i(2560,1440) or image.save_png("user://"+tag+".png")!=OK:
		push_error("Could not capture "+tag)
		failed=true
	print("VIEW ",tag)

func setup()->bool:
	var base:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not OS.get_user_data_dir().simplify_path().begins_with(base+"/") or DisplayServer.get_name()=="headless":
		quit(2)
		return false
	seed(127)
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.gui_disable_input=true
	root.size=Vector2i(2560,1440)
	root.content_scale_size=root.size
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	g=load("res://main.tscn").instantiate()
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
	var types:={}
	for car:Node3D in g.vehicle_obstacles:
		var id:=10 if car.has_meta("wagon") else int(car.get_meta("series"))
		if not types.has(id):types[id]=car
		car.hide()
	if types.size()!=11:
		push_error("Missing body type")
		quit(1)
		return
	var spot:=Vector3(1.83,0.,10.)
	if "rain" in requests:
		g.city.change_time()
		g.city.toggle_rain(g.camera)
	for i in 4:await process_frame
	for id in 11:
		if "v12" in requests and id!=2:continue
		if "sample" in requests and id not in [0,2,6,7,9]:continue
		if "heritage" in requests and id not in [3,4,10]:continue
		var car:Node3D=types[id]
		car.position=spot
		car.rotation=Vector3.ZERO
		car.show()
		if "rain" in requests:
			g._update_headlights(car)
			g.vehicle_effects.set_running_lenses(car,true)
			g.vehicle_effects.turn_signal(car,1.,true)
			g.vehicle_effects.brake_lamps(car,true)
			g._animate_wheels(car,1.2,.4,.25)
		var label:="body%02d"%id
		var right:Node3D
		for hub:Node3D in car.get_meta("axles"):
			if hub.position.x>.0 and hub.position.z<.0:right=hub
		var wheel:MeshInstance3D=right.get_child(0)
		var centre:=right.global_position
		var ratio:float=car.get_meta("length_ratio",1.)
		print("DATA ",label,"  ",car.get_meta("handling").name," hub ",right.position," wheel ",wheel.mesh.get_aabb()," surfaces ",wheel.mesh.get_surface_count())
		if not "rims" in requests:
			await frame(label,spot+Vector3(3.88,1.306,-4.68)*maxf(1.,ratio),spot+Vector3(0,.77,0),34.)
		if not "bodies" in requests:
			await frame("rim%02d"%id,centre+Vector3(1.72,.252,-.86),centre+Vector3(0,.023,0),34.)
		if "v12" in requests:
			var nose:=Vector3(.787,.391,-1.842)
			await frame("guide",spot+nose+Vector3(.274,.063,-.433),spot+nose,39.)
			await frame("lights",spot+Vector3(0.,.719,-3.511),spot+Vector3(.0,.411,-1.86),45.)
		if "nose" in requests:
			await frame("nose%02d"%id,spot+Vector3(1.64,1.016,-2.30*ratio-1.68),spot+Vector3(.42,.70 if id not in [6,7,9] else .872,-2.21*ratio),32.)
		if "rear" in requests:
			await frame("rear%02d"%id,spot+Vector3(-3.64,1.35,4.61)*maxf(1.,ratio),spot+Vector3(0,.81,0),36.)
		if "rain" in requests:g._hide_headlights(car)
		car.hide()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS fleet_views")
	quit(int(failed))
