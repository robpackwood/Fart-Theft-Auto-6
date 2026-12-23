extends SceneTree

# Project a 40 cm calibration target through the real shop material. A
# wrong axis sign will stretch the rear target at close viewing distances.
const SHOP:=preload("res://scripts/shop_window.gdshader")
const LIB:=preload("res://scripts/surface_library.gd")
var failures:=0

func _initialize()->void:call_deferred("run")

func target(front:bool)->Texture2DArray:
	var backing:=Image.create(256,192,false,Image.FORMAT_RGBA8)
	backing.fill(Color.BLACK)
	var glazing:=Image.create(256,192,false,Image.FORMAT_RGBA8)
	glazing.fill(Color.TRANSPARENT)
	var mask:=glazing if front else backing
	mask.fill_rect(Rect2i(115,83,26,26),Color(1.,.0,.0,1.))
	backing.generate_mipmaps()
	glazing.generate_mipmaps()
	var layers:Array[Image]=[]
	for i in 16:
		layers.append(backing)
		layers.append(glazing)
	var output:=Texture2DArray.new()
	assert(output.create_from_images(layers)==OK)
	return output

func measure(label:String)->float:
	for i in 4:await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if "--save" in OS.get_cmdline_user_args():im.save_png("user://"+label+".png")
	var bounds:=Rect2i()
	for y in im.get_height():
		for x in im.get_width():
			var c:=im.get_pixel(x,y)
			if c.r-maxf(c.g,c.b)<.35:continue
			var pixel:=Vector2i(x,y)
			if bounds.size==Vector2i.ZERO:bounds=Rect2i(pixel,Vector2i.ONE)
			else:bounds=bounds.expand(pixel)
	print("DATA calibration ",label," ",bounds)
	if bounds.size.x<22 or absf(float(bounds.size.y)/maxi(1,bounds.size.x)-1.)>.055:
		push_error("Target aspect "+label+" "+str(bounds.size))
		failures+=1
	return bounds.size.x

func spin(t:float)->Image:
	RenderingServer.global_shader_parameter_set("gas_portrait_time",t)
	for i in 4:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func compare_loads(material:ShaderMaterial)->void:
	LIB.rooms(material)
	material.set_shader_parameter("stock_layout",10.)
	material.set_shader_parameter("open_at_night",false)
	material.set_shader_parameter("night",false)
	var first:=await spin(.0)
	var second:=await spin(.728)
	var held:=await spin(.728)
	var motion:=[0,0]
	var frame:=0
	var drift:=0
	for y in range(52,452,2):
		for x in range(65,831,2):
			var a:=first.get_pixel(x,y)
			var b:=second.get_pixel(x,y)
			var c:=held.get_pixel(x,y)
			var diff:Color=a-b
			var side:=int(x>448)
			var xy:=Vector2(x,y)-Vector2(589 if side else 307,327)
			if absf(diff.r)+absf(diff.g)+absf(diff.b)>.061:
				if xy.length()<63:motion[side]+=1
				else:frame+=1
			if absf(b.r-c.r)+absf(b.g-c.g)+absf(b.b-c.b)>.028:drift+=1
	print("DATA washer motion ",motion," machine motion ",frame," paused motion ",drift)
	if mini(motion[0],motion[1])<355 or frame>6 or drift>10:
		push_error("Laundry must move only in the two drums and stop with the game clock.")
		failures+=1
	RenderingServer.global_shader_parameter_set("gas_portrait_time",-1.)

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(896,504)
	root.content_scale_size=root.size
	root.msaa_3d=Viewport.MSAA_DISABLED
	RenderingServer.global_shader_parameter_set("gas_rt",false)
	var scene:=Node3D.new()
	root.add_child(scene)
	var camera:=Camera3D.new()
	camera.fov=38.
	camera.position=Vector3(0.,1.36,3.)
	scene.add_child(camera)
	var window:=MeshInstance3D.new()
	window.mesh=BoxMesh.new()
	window.position=Vector3(0.,1.36,0.)
	var material:=ShaderMaterial.new()
	material.shader=SHOP
	LIB.glass(material)
	material.set_shader_parameter("stock_layout",11.)
	material.set_shader_parameter("open_at_night",true)
	material.set_shader_parameter("night",true)
	window.material_override=material
	scene.add_child(window)
	for wide in [true,false]:
		var tag:="wide" if wide else "side"
		window.scale=Vector3(3.2,1.69,.045) if wide else Vector3(1.88,1.075,.05)
		material.set_shader_parameter("window_sets",target(false))
		var rear:=await measure(tag+"rear")
		material.set_shader_parameter("window_sets",target(true))
		var near_size:=await measure(tag+"near")
		if near_size<rear*1.11 or near_size>rear*1.29:
			push_error("Unexpected display depth "+tag)
			failures+=1
	window.scale=Vector3(3.2,1.69,.045)
	await compare_loads(material)
	scene.queue_free()
	await process_frame
	if failures==0:print("PASS projection")
	quit(int(failures>0))
