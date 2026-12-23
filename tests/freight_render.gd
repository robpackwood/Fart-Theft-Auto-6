extends SceneTree

# A white per-instance tint must preserve the printed company name and
# red oxide body on OpenGL as well as on Metal. Exercise the actual material
# in a small, isolated scene, without touching the game's save profile.
const Boxes:=preload("res://scripts/freight_cases.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	if DisplayServer.get_name()=="headless":
		push_error("Use a live renderer to read back the shipping label")
		quit(2)
		return
	var cargo:=Boxes.new(true)
	var camera:=Camera3D.new()
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(800,450)
	root.content_scale_size=root.size
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.msaa_3d=Viewport.MSAA_DISABLED
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.2,.78,.3,1.))
	RenderingServer.global_shader_parameter_set("gas_front",Vector4.ZERO)
	var light:=DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-42,-58,0)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("99ccee")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_energy=.7
	world.environment.ambient_light_color=Color("d6d5e0")
	root.add_child(world)
	root.add_child(camera)
	root.add_child(cargo)
	camera.position=Vector3(Boxes.BERTH-9.04,2.45,-18.)
	camera.look_at(Vector3(Boxes.BERTH,1.7,-21.))
	camera.fov=35.
	for i in 4:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var win:=image.get_size()
	var panel:=image.get_region(Rect2i(win.x*.31,win.y*.303,win.x*.379,win.y*.368))
	var bright:=0
	for x in panel.get_width():
		for y in panel.get_height():
			if panel.get_pixel(x,y).get_luminance()>.478:bright+=1
	panel.resize(1,1,Image.INTERPOLATE_LANCZOS)
	var color:=panel.get_pixel(0,0)
	var ok:=preload("res://tests/pier_apron.gd").casts(cargo) and cargo.multimesh.use_colors and bright>1600 and color.get_luminance()>.19
	for i in cargo.multimesh.instance_count:
		ok=ok and cargo.multimesh.get_instance_color(i)==Color.WHITE
	if ok:print("PASS freight_render ",RenderingServer.get_current_rendering_method()," ",color," bright pixels ",bright)
	else:push_error("Missing paint or wordmark. Sample %s, bright pixels %d"%[color,bright])
	quit(int(not ok))
