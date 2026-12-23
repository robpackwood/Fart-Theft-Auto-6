extends "res://docs/overnight/neon_check.gd"

func ranges(center:Vector3)->void:
	var n:PackedInt32Array=[]
	for depth in [.91,2.3,6.,9.,18.,32.,48.,89.,170.]:
		camera.position=center+Vector3(.0,.0,depth)
		camera.look_at(center)
		for j in 5:await RenderingServer.frame_post_draw
		var count:=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		if n.size()>0 and count>n[-1]:failures+=1
		n.append(count)
	var stages:PackedInt32Array=lamp.mesh.get_meta("indices")
	print("DATA ",lamp.name," triangles ",n)
	for count in stages:
		if not n.has(count/3):
			push_error("Missing level on "+lamp.name)
			failures+=1

func circuit(key:String,part:ArrayMesh,paint:ShaderMaterial,center:Vector3)->void:
	lamp.mesh=part
	lamp.name=key
	finish=paint
	lamp.material_override=paint
	camera.position=center+Vector3(.0,.07,2.67)
	camera.look_at(center)
	for i in 22:await RenderingServer.frame_post_draw
	var box:=Rect2(Vector2.ZERO,VIEW)
	var lit:=await measure(true,false,true)
	var dark:=await measure(true,false,false)
	var day:=await measure(false,false,true)
	var restore:=await measure(true,false,true)
	var rain:=await measure(true,true,true)
	var on:=difference(lit,dark,box).x
	var sun:=difference(lit,day,box).x
	var cycle:=difference(lit,restore,box).x
	var drops:=difference(lit,rain,box).x
	print("DATA ",key," power ",on," day ",sun," restored ",cycle," rain ",drops)
	if on<1 or sun<1 or cycle>0 or drops<72:failures+=1
	if "--save" in OS.get_cmdline_user_args():
		lit.save_png("user://"+key+"Lit.png")
		dark.save_png("user://"+key+"Off.png")
	await ranges(center)

func motor()->void:
	camera.position=Vector3(-.131,.0,1.16)
	camera.look_at(Vector3(-.131,.0,.21))
	for j in 15:await RenderingServer.frame_post_draw
	var hub:=Vector3(-.131,0,.22)
	var bounds:=AABB(hub-Vector3(.225,.225,.03),Vector3(.45,.45,.06))
	var region:=Rect2(camera.unproject_position(hub),Vector2.ZERO)
	for k in 8:region=region.expand(camera.unproject_position(bounds.get_endpoint(k)))
	var a:=await measure(false,false,true)
	road.turn_fans(.047)
	var b:=await measure(false,false,true)
	var hold:=await measure(false,false,true)
	var stop:=await measure(false,false,false)
	road.turn_fans(.047)
	var still:=await measure(false,false,false)
	var rotate:=difference(a,b,region)
	var frozen:=difference(b,hold,region)
	var outage:=difference(stop,still,region)
	print("DATA fan ",rotate," photo ",frozen," unpowered ",outage)
	if rotate.x<600 or rotate.y!=0 or frozen!=Vector2i.ZERO or outage!=Vector2i.ZERO:failures+=1

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	road=STREET.new(scene)
	lamp=MeshInstance3D.new()
	scene.add_child(lamp)
	for key:String in STREET.CASE_NAMES:
		await circuit(key,STREET.CABINETS.get_meta(key),road.cabinet_finish,Vector3(.0,.99,.23))
	await circuit("Service",STREET.CONDENSER,road.cooling,Vector3(.0,-.38,.05))
	await motor()
	if failures>0:push_error("Display checks failed %d"%failures)
	else:print("PASS displays, cooling, lighting and detail levels")
	quit(int(failures>0))
