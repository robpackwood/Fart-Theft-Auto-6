extends "res://docs/overnight/lighting_check.gd"
const STREET:=preload("res://scripts/boulevard.gd")
var road:RefCounted

func measure(dark:bool,wet:bool,power:bool,angle:=0.)->Image:
	finish.set_shader_parameter("night",dark)
	finish.set_shader_parameter("wet",wet)
	if lamp.name=="Neon":finish.set_shader_parameter("drum",angle)
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(1.,.0,.0,1. if power else 0.))
	for i in 6:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func check_piece(shop:String,model:ArrayMesh,center:Vector3)->void:
	lamp.name="Slider" if shop=="Slider" else "Neon"
	lamp.mesh=model
	finish=road._diner_finish if shop=="Slider" else road._neon_finish
	lamp.material_override=finish
	if shop!="Slider":
		lamp.set_instance_shader_parameter("badge_height",center.y)
		lamp.set_instance_shader_parameter("edging",Vector3(1.,.78,.25))
	camera.position=center+Vector3(.3,.44,4.76 if shop=="Slider" else 2.81)
	camera.look_at(center)
	for i in 21:await RenderingServer.frame_post_draw
	var box:=Rect2(Vector2.ZERO,VIEW)
	var lit:=await measure(true,false,true)
	var dark:=await measure(true,false,false)
	var day:=await measure(false,false,true)
	var restore:=await measure(true,false,true)
	var rain:=await measure(true,true,true)
	var on:=difference(lit,dark,box).x
	var clock:=difference(lit,day,box).x
	var cycle:=difference(lit,restore,box).x
	var drops:=difference(lit,rain,box).x
	print("DATA ",shop," power ",on," day ",clock," restored ",cycle," rain ",drops)
	if on<120 or clock<120 or cycle>0 or drops<42:failures+=1
	if shop=="SPIN308":
		var rotated:=await measure(true,false,true,PI*.5)
		var hold:=await measure(true,false,true,PI*.5)
		var axis:=Vector3(0,3.64,.475)
		var disk:=Rect2(camera.unproject_position(axis),Vector2.ZERO)
		for i in 8:
			var bounds:=AABB(axis-Vector3(.341,.341,.031),Vector3(.682,.682,.062))
			disk=disk.expand(camera.unproject_position(bounds.get_endpoint(i)))
		var rotation:=difference(lit,rotated,disk)
		var stop:=difference(rotated,hold,disk)
		print("DATA bubbles ",rotation," held ",stop)
		if rotation.x<77 or rotation.y!=0 or stop!=Vector2i.ZERO:failures+=1
	if "--save" in OS.get_cmdline_user_args():
		lit.save_png("user://"+shop+"Lit.png")
		dark.save_png("user://"+shop+"Off.png")
	var counts:=PackedInt32Array()
	var prev:=1000000
	for depth in [4.,16.,38.,65.,116.,220.]:
		camera.position=center+Vector3(.0,.0,depth)
		camera.look_at(center)
		for i in 5:await RenderingServer.frame_post_draw
		var n:=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		if n>prev or n<30:failures+=1
		prev=n
		counts.append(n)
	print("DATA ",shop," triangles ",counts)
	if prev>1150 or counts[0]<5000:failures+=1

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	road=STREET.new(scene)
	lamp=MeshInstance3D.new()
	scene.add_child(lamp)
	for key:StringName in STREET.MARQUEES.get_meta_list():
		var h:=String(key).right(3).to_int()*.01
		await check_piece(String(key),STREET.MARQUEES.get_meta(key),Vector3(.0,h+.56,.0))
	await check_piece("Slider",preload("res://assets/detail/slider.res"),Vector3.ZERO)
	if failures==0:print("PASS neon circuits")
	else:push_error("Advertising failed %d checks"%failures)
	quit(int(failures>0))
