extends "res://tests/footwork.gd"

var camera:=Camera3D.new()

func picture(id:String)->Image:
	for i in 4:
		await process_frame
		RenderingServer.force_draw(false,1./60.)
	var image:=root.get_texture().get_image()
	if "--save" in OS.get_cmdline_user_args():image.save_png("user://"+id+".png")
	return image

func studio()->bool:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return false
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
	return true

func finish_studio(suite:String)->void:
	street.queue_free()
	await process_frame
	await process_frame
	if not failed:print("PASS ",suite)
	quit(failed)
