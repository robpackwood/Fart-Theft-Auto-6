extends SceneTree
# Use one isolated post at each approach distance. Hold the camera while
# the circuit changes to catch unintended darkening of the metal housing.
const ASSETS:=preload("res://assets/detail/streetlights.res")
const VIEW:=Vector2i(1440,810)
var camera:Camera3D
var finish:=ShaderMaterial.new()
var lamp:MeshInstance3D
var pane:MeshInstance3D
var failures:=0

func _initialize()->void:call_deferred("run")

func sample(on:bool,raining:bool,dark:bool)->Image:
	finish.set_shader_parameter("night",dark)
	finish.set_shader_parameter("wet",raining)
	var state:=Vector4(1.,1.,1. if on else 0.,.0)
	RenderingServer.global_shader_parameter_set("gas_city_power",state)
	for j in 4:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func difference(a:Image,b:Image,inside:Rect2)->Vector2i:
	var count:=Vector2i.ZERO
	for x in range(1,VIEW.x,3):
		for y in range(1,VIEW.y,3):
			var d:=a.get_pixel(x,y)-b.get_pixel(x,y)
			if absf(d.r)+absf(d.g)+absf(d.b)<.038:continue
			if inside.has_point(Vector2(x,y)):count.x+=1
			else:count.y+=1
	return count

func examine(high:bool)->void:
	var label:="Highway" if high else "Downtown"
	lamp.mesh=ASSETS.get_meta(label)
	pane.visible=not high
	var center:=Vector3(0,5.183,1.936) if high else pane.position
	var half:=Vector3(.235,.061,.552) if high else Vector3(.172,.033,.23)
	camera.position=center+Vector3(1.372,-1.67,.79)
	camera.look_at(center)
	var box:=Rect2(camera.unproject_position(center),Vector2.ZERO)
	for i in 8:box=box.expand(camera.unproject_position(AABB(center-half,half*2.).get_endpoint(i)))
	box=box.grow(2.)
	# Warm the Metal pipeline before taking the reference frame.
	await sample(true,false,true)
	for i in 20:await RenderingServer.frame_post_draw
	var dry:=await sample(true,false,true)
	var out:=await sample(false,false,true)
	var day:=await sample(true,false,false)
	var restored:=await sample(true,false,true)
	var wet:=await sample(true,true,true)
	var voltage:=difference(dry,out,box)
	var clock:=difference(dry,day,box)
	var stable:=difference(dry,restored,box)
	var drops:=difference(dry,wet,box)
	print("DATA ",label," powered ",voltage," day ",clock," restored ",stable," rain ",drops)
	if voltage.x<200 or voltage.y>3 or clock.x<200 or clock.y>3 or stable!=Vector2i.ZERO or drops.y<20:
		push_error(label+" power, glass placement or weather")
		failures+=1
	if "--save" in OS.get_cmdline_user_args():
		dry.save_png("user://"+label+"Lit.png")
		out.save_png("user://"+label+"Off.png")
	var last:=10000
	for distance in [7.,12.,24.,48.,110.,235.]:
		camera.position=Vector3(0.,2.1,distance)
		camera.look_at(Vector3(0,2.1,0))
		for i in 4:await RenderingServer.frame_post_draw
		var count:=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		print("DATA ",label," at ",distance," m ",count," triangles")
		if count<=0 or count>last:failures+=1
		last=count
	if last>125:failures+=1

func booth()->Node3D:
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.gui_disable_input=true
	root.size=VIEW
	root.content_scale_size=VIEW
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.use_taa=false
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.mesh_lod_threshold=1.82
	var city:=Node3D.new()
	root.add_child(city)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("8495b3")
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("282d39")
	city.add_child(world)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-45,45,0)
	light.light_energy=1.65
	city.add_child(light)
	camera=Camera3D.new()
	city.add_child(camera)
	camera.fov=46.
	return city

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var city:=booth()
	lamp=MeshInstance3D.new()
	pane=MeshInstance3D.new()
	finish.shader=preload("res://scripts/streetlights.gdshader")
	preload("res://scripts/surface_library.gd").metal(finish)
	for m:MeshInstance3D in [lamp,pane]:
		m.material_override=finish
		city.add_child(m)
	pane.mesh=ASSETS.get_meta("Glass")
	pane.position=Vector3(0,3.15,.84)
	await examine(false)
	await examine(true)
	if failures==0:print("PASS lamp circuits")
	else:push_error("Lighting failed %d checks"%failures)
	quit(int(failures>0))
