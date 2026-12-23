extends "res://docs/overnight/display_check.gd"

const Shelves:=preload("res://scripts/independent_windows.gd")

func crates(cabinets:RefCounted,key:String,center:Vector3)->void:
	lamp.mesh=Shelves.Stock.get_meta(key)
	lamp.name=key
	lamp.material_override=cabinets.cases
	await ranges(center)
	camera.look_at_from_position(center+Vector3(.31,.43,1.46),center)
	for j in 12:await RenderingServer.frame_post_draw
	var view:=Rect2(Vector2.ZERO,VIEW)
	var dry:=root.get_texture().get_image()
	cabinets.weather(true)
	for j in 5:await RenderingServer.frame_post_draw
	var wet:=root.get_texture().get_image()
	cabinets.weather(false)
	for j in 5:await RenderingServer.frame_post_draw
	var restored:=root.get_texture().get_image()
	var damp:=difference(dry,wet,view).x
	var stable:=difference(dry,restored,view).x
	print("DATA ",key," rain ",damp," restored ",stable)
	if damp<40 or stable!=0:failures+=1

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	var cabinets:=Shelves.new()
	cabinets.prepare(false,false)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",6.7)
	lamp=MeshInstance3D.new()
	scene.add_child(lamp)
	await crates(cabinets,"Shipment",Vector3(.0,.43,.25))
	await crates(cabinets,"RainStop",Vector3(.0,1.,.1))
	lamp.mesh=Shelves.Stock.get_meta("Arcade")
	lamp.material_override=cabinets.finishes[0]
	lamp.name="Arcade"
	var center:=Vector3(2.733,1.216,.181)
	await ranges(center)
	camera.look_at_from_position(center+Vector3(.03,.045,2.375),center)
	for j in 10:await RenderingServer.frame_post_draw
	var view:=Rect2(Vector2.ZERO,VIEW)
	var previous:Image
	for i in cabinets.ROOMS.size():
		finish=cabinets.finishes[i]
		lamp.material_override=finish
		var lit:=await measure(true,false,true)
		var dark:=await measure(true,false,false)
		var day:=await measure(false,false,true)
		var rain:=await measure(true,true,true)
		var back:=await measure(true,false,true)
		var power:=difference(lit,dark,view).x
		var sun:=difference(lit,day,view).x
		var cycle:=difference(lit,back,view).x
		var weather:=difference(lit,rain,view).x
		print("DATA shelf ",i," power ",power," day ",sun," restored ",cycle," rain ",weather)
		if previous and difference(previous,lit,view).x<200:failures+=1
		if power<6000 or sun<500 or cycle>0 or weather<100:failures+=1
		if "--save" in OS.get_cmdline_user_args() and i in [2,7,9]:
			lit.save_png("user://Shop%dLit.png"%i)
			dark.save_png("user://Shop%dOff.png"%i)
		previous=lit
	if failures>0:push_error("Loading checks failed %d"%failures)
	else:print("PASS 24 shop displays, industrial fittings, circuits, day and rain")
	quit(int(failures>0))
