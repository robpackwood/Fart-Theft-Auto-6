extends "res://docs/overnight/entrance_check.gd"

const District:=preload("res://scripts/neighborhoods.gd")

func fixture(key:StringName,x:float)->void:
	var center:=Vector3(x,2.181,4.188)
	lamp.name=key
	lamp.mesh=District.PORCHES.get_meta(key)
	await ranges(center)
	camera.look_at_from_position(center+Vector3(.09,-.16,.912),center)
	for j in 9:await RenderingServer.frame_post_draw
	var lit:=await capture(false,true,.0)
	var outage:=await capture(false,false,.0)
	var restore:=await capture(false,true,.0)
	var sun:=await capture(false,true,1.)
	var rain:=await capture(true,true,1.)
	var field:=Rect2(Vector2.ZERO,VIEW)
	var power:=difference(lit,outage,field).x
	var restored:=difference(lit,restore,field).x
	var daylight:=difference(lit,sun,field).x
	var damp:=difference(sun,rain,field).x
	print("DATA ",key," lamp power ",power," daylight ",daylight," restored ",restored," rain ",damp)
	if power<300 or daylight<300 or restored!=0 or damp<10:failures+=1
	if "--save" in OS.get_cmdline_user_args():
		lit.save_png("user://"+String(key)+"Lit.png")
		outage.save_png("user://"+String(key)+"Off.png")

func numbers(scene:Node3D)->void:
	lamp.hide()
	var carrier:=MultiMeshInstance3D.new()
	var instances:=MultiMesh.new()
	instances.mesh=lamp.mesh
	instances.transform_format=MultiMesh.TRANSFORM_3D
	instances.use_colors=true
	instances.use_custom_data=true
	instances.instance_count=1
	instances.set_instance_transform(0,Transform3D.IDENTITY)
	instances.set_instance_color(0,Color.WHITE)
	carrier.multimesh=instances
	carrier.material_override=finish
	scene.add_child(carrier)
	var center:=Vector3(-2.154,1.162,6.237)
	camera.look_at_from_position(center+Vector3(.0,.0,.41),center)
	instances.set_instance_custom_data(0,District.plate(District.ADDRESS))
	for i in 16:await RenderingServer.frame_post_draw
	var empty:=await capture(false,true,1.)
	var xyz:=Rect2(camera.unproject_position(center+Vector3(-.181,.062,0.)),Vector2.ZERO)
	xyz=xyz.expand(camera.unproject_position(center+Vector3(.181,-.062,0.)))
	var previous:Array[Image]=[]
	var least:=VIEW.x*VIEW.y
	for n in [700,777,3419,3851,1624,1205,1010,804,546,314,123,135]:
		var cell:=Vector2i((n-100)/80-40,(n-100)%80-40)
		instances.set_instance_custom_data(0,District.plate(cell))
		var numbered:=await capture(false,true,1.)
		var changed:=difference(empty,numbered,xyz)
		if changed.y!=0 or changed.x<700:failures+=1
		for image:Image in previous:
			least=mini(least,difference(image,numbered,xyz).x)
		if "--save" in OS.get_cmdline_user_args():numbered.save_png("user://plate%d.png"%n)
		previous.append(numbered)
	print("DATA plate differences ",least," samples across ",previous.size()," house numbers")
	if least<140:failures+=1

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	var district:=District.new()
	district.prepare()
	finish=district.joinery
	lamp=MeshInstance3D.new()
	lamp.material_override=finish
	scene.add_child(lamp)
	for key:StringName in District.FITTINGS:await fixture(key,1.128 if key==&"SunBreaks" else 1.244)
	await numbers(scene)
	if failures:push_error("House lighting or lettering failed %d checks"%failures)
	else:print("PASS four light fixtures, all LODs, weather, circuit and lettering")
	quit(int(failures>0))
