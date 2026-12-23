extends SceneTree

# Compare the production shader with the same window strip cleared.
# This verifies coverage in the close view, and fade at the horizon.
var surface:=ShaderMaterial.new()
var camera:Camera3D
var house:MultiMeshInstance3D
var baked:Texture2DArray
var blank:Texture2DArray
var failures:=0

func _initialize()->void:call_deferred("run")

func render(texture:Texture2DArray)->Image:
	surface.set_shader_parameter("bay_profiles",texture)
	for i in 4:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func compare(style:int,distance:float)->void:
	house.multimesh.set_instance_custom_data(0,Color(.44*style,.457,.336,(1.+4.*style)/15.))
	camera.position=Vector3(0.,7.7,4.+distance)
	var a:=await render(baked)
	var b:=await render(blank)
	var changed:=0
	var tested:=0
	for x in range(2,a.get_width(),2):
		for y in range(2,a.get_height(),2):
			var diff:=a.get_pixel(x,y)-b.get_pixel(x,y)
			if absf(diff.r)+absf(diff.g)+absf(diff.b)>.054:changed+=1
			tested+=1
	print("DATA Profile family ",style," distance ",distance," changed ",changed," of ",tested)
	if distance<100.:
		if "--save" in OS.get_cmdline_user_args():
			a.save_png("user://frame%d.png"%style)
			b.save_png("user://bare%d.png"%style)
		if changed<1800 or changed>tested*.65:failures+=1
	elif changed>0:failures+=1

func run()->void:
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(896,504)
	root.content_scale_size=root.size
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.use_taa=false
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.unfocusable=true
	root.gui_disable_input=true
	RenderingServer.global_shader_parameter_set("gas_rt",false)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.0)
	var scene:=Node3D.new()
	root.add_child(scene)
	var sun:=DirectionalLight3D.new()
	sun.light_energy=1.34
	sun.rotation_degrees=Vector3(-31.,26.,0.)
	scene.add_child(sun)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("becbd8")
	world.environment.ambient_light_energy=.53
	scene.add_child(world)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=3.88
	scene.add_child(camera)
	surface.shader=preload("res://scripts/distant_buildings.gdshader")
	preload("res://scripts/frontage.gd").new().skin_skyline(surface)
	baked=surface.get_shader_parameter("bay_profiles")
	if not baked or baked.get_layers()!=10 or baked.get_width()!=1024 or baked.get_height()!=256 or not baked.has_mipmaps():
		push_error("Missing Blender profiles")
		quit(1)
		return
	var dark:Array[Image]=[]
	for i in 10:
		var im:=Image.create(16,16,false,Image.FORMAT_RGBA8)
		im.fill(Color(0,0,0,0))
		im.generate_mipmaps()
		dark.append(im)
	blank=Texture2DArray.new()
	if blank.create_from_images(dark)!=OK:
		quit(1)
		return
	house=MultiMeshInstance3D.new()
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=BoxMesh.new()
	batch.instance_count=1
	batch.set_instance_transform(0,Transform3D(Basis.from_scale(Vector3(11.,15.5,8.)),Vector3(0.,7.65,0.)))
	house.multimesh=batch
	house.material_override=surface
	scene.add_child(house)
	for style in 3:
		await compare(style,7.)
		await compare(style,178.)
	scene.queue_free()
	await process_frame
	if not failures:print("PASS skyline profiles")
	quit(1 if failures else 0)
