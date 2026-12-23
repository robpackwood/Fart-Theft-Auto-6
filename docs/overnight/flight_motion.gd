extends "res://docs/overnight/palm_motion.gd"

var ship:MeshInstance3D
var paint:ShaderMaterial

func draw(clock:float)->Image:
	paint.set_shader_parameter("flight",clock)
	for i in 5:await RenderingServer.frame_post_draw
	primitives=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	return root.get_texture().get_image()

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.gui_disable_input=true
	root.size=SIZE
	root.content_scale_size=SIZE
	root.use_taa=false
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.mesh_lod_threshold=1.82
	var scene:=Node3D.new()
	root.add_child(scene)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("bfcde4")
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("8daacc")
	scene.add_child(world)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-43,-76,0)
	light.light_energy=1.67
	scene.add_child(light)
	camera=Camera3D.new()
	scene.add_child(camera)
	camera.fov=44.
	boulevard=STREET.new(scene)
	boulevard.broadcast_blimp()
	ship=scene.get_node("DraftAirship/Broadcast")
	paint=ship.material_override
	var anchor:Transform3D=ship.global_transform
	RenderingServer.global_shader_parameter_set("gas_rt",false)
	for side:float in [-1.,1.]:
		var hub:=Vector3(-1.275,-3.31,1.739*side)
		camera.position=anchor*(hub+Vector3(-2.46,.0,.0))
		camera.look_at(anchor*hub)
		for i in 21:await RenderingServer.frame_post_draw
		var a:=await draw(.343)
		var b:=await draw(.375)
		var paused:=await draw(.375)
		var center:=Rect2i(886,331,788,778)
		var hold:=changes(b,paused,center,3)
		var motion:=changes(a,b,center,3)
		# At this focal length and distance the shroud projects 492..560
		# pixels from the hub. Stay clear of the blades and their bevels.
		var shell:=0
		for i in 16:
			var pos:=Vector2i(Vector2(1280,720)+Vector2.from_angle(i*TAU/16.)*527.)
			shell+=changes(a,b,Rect2i(pos-Vector2i(10,10),Vector2i(20,20)),2)
		print("DATA rotor ",side," changes ",motion," paused ",hold," duct ",shell)
		if motion<300 or hold!=0 or shell>7:errors+=1
		camera.position=anchor*Vector3(.57,0,16.*side)
		camera.look_at(anchor*Vector3(.57,0,0))
		var day:=await draw(.34)
		paint.set_shader_parameter("night",true)
		var night:=await draw(.34)
		paint.set_shader_parameter("wet",true)
		var wet:=await draw(.34)
		var night_pixels:=changes(day,night,center,4)
		var wet_pixels:=changes(night,wet,center,4)
		if "--save" in OS.get_cmdline_user_args():
			b.save_png("user://rotor%d.png"%int(side))
			day.save_png("user://lettering%d.png"%int(side))
		print("DATA skin ",side," illumination ",night_pixels," wet ",wet_pixels)
		if wet_pixels<200 or night_pixels<1200:errors+=1
		paint.set_shader_parameter("wet",false)
		paint.set_shader_parameter("night",false)
	var previous:=100000
	for dist in [15,35,69,92,150,320]:
		camera.position=anchor*Vector3(0.,0.,dist)
		camera.look_at(anchor.origin)
		await draw(.4)
		if primitives>previous or primitives<100 or (dist==320 and primitives>1800):errors+=1
		print("DATA blimp ",dist," m, triangles ",primitives)
		previous=primitives
	if errors>0:push_error("Propeller, weather or distance check failed")
	else:print("PASS airship motion")
	quit(int(errors>0))
