extends "res://docs/overnight/palm_motion.gd"

var foliage:=preload("res://scripts/leaf_sprays.gd").new()
var wood:=ShaderMaterial.new()
var crown:MeshInstance3D

func shot(timer:float)->Image:
	RenderingServer.global_shader_parameter_set("gas_portrait_time",timer)
	for j in 4:await RenderingServer.frame_post_draw
	primitives=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	return root.get_texture().get_image()

func test(kind:int)->void:
	var y:float=[1.62,2.,1.56,2.58,.15,.15][kind]
	var species:int=[0,1,2,1,0,2][kind]
	var finish:ShaderMaterial=foliage.finishes[species]
	crown.mesh=foliage.crowns[kind]
	crown.material_override=finish
	tree.visible=kind<4
	if tree.visible:tree.mesh=foliage.trunks[kind]
	camera.position=Vector3(0.,y,y*2.23 if kind<4 else 1.96)
	for paint in [wood,finish]:
		paint.set_shader_parameter("wet",false)
		paint.set_shader_parameter("crown_wind",Vector2(.64,.32))
	# Let Metal finish compiling both opaque and cutout pipelines before
	# comparing pixels on a fresh user profile. Keep the zero-motion test.
	if kind==0:
		for i in 24:await RenderingServer.frame_post_draw
	var a:=await shot(.1)
	var b:=await shot(1.35)
	var c:=await shot(1.35)
	var box:=Rect2i(460,0,1640,1440)
	var moving:=changes(a,b,box,4)
	var frozen:=changes(b,c,box,4)
	var collar:=changes(a,b,Rect2i(1140,1240,280,200),2) if kind<4 else 0
	for paint in [wood,finish]:paint.set_shader_parameter("wet",true)
	var soaked:=changes(b,await shot(1.35),box,4)
	print("DATA plant ",kind," moving ",moving," paused ",frozen," trunk ",collar," wet ",soaked," triangles ",primitives)
	if "--save" in OS.get_cmdline_user_args():c.save_png("user://plant%d.png"%kind)
	if frozen or collar or moving<1200 or soaked<1000:errors+=1
	for paint in [wood,finish]:paint.set_shader_parameter("wet",false)
	var last:=primitives
	var scale:=PackedInt32Array()
	for d in [9,14,20,30,40,55,75,100,140,200,250]:
		camera.position.z=d
		var view:=await shot(1.35)
		if primitives>last or primitives==0:errors+=1
		if "--save" in OS.get_cmdline_user_args() and d in [9,20,40,75]:
			view.save_png("user://plant%d-%d.png"%[kind,d])
		last=primitives
		scale.append(primitives)
	print("DATA plant ",kind," distance ",scale)
	if last>600:errors+=1

func test_flowers()->void:
	var garden:=preload("res://scripts/seaside.gd").new()
	var plant_types:Array[ArrayMesh]=garden._plants+garden.wildflowers
	tree.visible=false
	crown.material_override=garden._foliage
	for i in plant_types.size():
		crown.mesh=plant_types[i]
		var near:=1.45 if i<3 else .39
		var center:=.245 if i<3 else .16
		camera.position=Vector3(0.,center,near)
		garden.lighting(false,false)
		var a:=await shot(.3)
		var b:=await shot(1.44)
		var paused:=await shot(1.44)
		var box:=Rect2i(460,0,1640,1440)
		var moving:=changes(a,b,box,4)
		var frozen:=changes(b,paused,box,4)
		var close:=primitives
		garden.lighting(false,true)
		var rain:=changes(b,await shot(1.44),box,4)
		camera.position.z=37.
		await shot(1.44)
		print("DATA bed ",i," movement ",moving," paused ",frozen," wet ",rain," triangles ",close," to ",primitives)
		if frozen or moving<300 or rain<300 or primitives>320 or primitives==0 or primitives>=close:errors+=1

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.gui_disable_input=true
	root.size=SIZE
	root.content_scale_size=SIZE
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.use_taa=false
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.mesh_lod_threshold=1.82
	var scene:=Node3D.new()
	root.add_child(scene)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("c9d7f3")
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("efedf3")
	scene.add_child(world)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-45,-45,0)
	light.light_energy=1.45
	scene.add_child(light)
	camera=Camera3D.new()
	scene.add_child(camera)
	camera.fov=52.
	tree=MeshInstance3D.new()
	wood.shader=preload("res://scripts/tree_bark.gdshader")
	wood.set_shader_parameter("grain",preload("res://assets/materials/bark_brown_02_diff.jpg"))
	wood.set_shader_parameter("relief",preload("res://assets/materials/bark_brown_02_nor_gl.jpg"))
	tree.material_override=wood
	scene.add_child(tree)
	crown=MeshInstance3D.new()
	scene.add_child(crown)
	foliage.build()
	for i in 6:await test(i)
	await test_flowers()
	if errors==0:print("PASS broadleaf motion")
	else:push_error("Tree motion or detail checks failed")
	quit(int(errors>0))
