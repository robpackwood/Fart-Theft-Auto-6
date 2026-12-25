extends "res://tests/footwork.gd"

var camera:=Camera3D.new()

func picture(id:String)->Image:
	for i in 4:
		await process_frame
		RenderingServer.force_draw(false,1./60.)
	var image:=root.get_texture().get_image()
	if "--save" in OS.get_cmdline_user_args():image.save_png("user://"+id+".png")
	return image

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i(648,405)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size=root.content_scale_size
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.add_child(street)
	street.add_child(actor)
	actor.add_child(hero)
	hero.set_process(false)
	street.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=.192
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-36,-162,0)
	light.light_energy=.91
	street.add_child(light)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("334766")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_energy=.72
	world.environment.ambient_light_color=Color("ceddfa")
	street.add_child(world)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.12,.85,-.51,.92))
	for id in [1,2]:
		hero.choose_lead(id)
		hero.speed=.0
		hero._pose(.0)
		hero.performer.sync()
		for hand in 2:
			var anchor:Transform3D=hero.wrists[hand].global_transform
			var fore:=hero.elbows[hand].global_basis
			for axis:Vector3 in [Vector3.FORWARD,Vector3.LEFT if hand==0 else Vector3.RIGHT]:
				camera.position=anchor.origin+fore*axis*.5
				camera.look_at(anchor.origin,fore.y)
				var tag:="wrist%d-%d-%s"%[id,hand,"front" if axis.z!=0 else "side"]
				var _sample:=await picture(tag)
	street.queue_free()
	await process_frame
	await process_frame
	if not failed:print("PASS wrist_render")
	quit(failed)
