extends "res://docs/overnight/display_check.gd"

const Doors:=preload("res://scripts/entrances.gd")

func capture(wet:bool,power:bool,sun:float)->Image:
	finish.set_shader_parameter("wet",wet)
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(1.,.0,.0,1. if power else .0))
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.441,.755,.484,sun))
	for i in 6:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func verify(mesh:ArrayMesh,center:Vector3,style:int,stock:int)->void:
	lamp.mesh=mesh
	lamp.name=mesh.resource_name
	lamp.set_instance_shader_parameter("residence",style)
	lamp.set_instance_shader_parameter("doorway_bay",float(stock))
	lamp.set_instance_shader_parameter("paint",Color("7c4a32"))
	lamp.set_instance_shader_parameter("accent",Color("e2c27d"))
	await ranges(center)
	camera.look_at_from_position(center+Vector3(.224,-.032,2.87),center)
	for j in 13:await RenderingServer.frame_post_draw
	var viewport:=Rect2(Vector2.ZERO,VIEW)
	var lit:=await capture(false,true,.0)
	var outage:=await capture(false,false,.0)
	var rain:=await capture(true,true,.0)
	var back:=await capture(false,true,.0)
	var day:=await capture(false,true,1.)
	var power:=difference(lit,outage,viewport).x
	var drops:=difference(lit,rain,viewport).x
	var restored:=difference(lit,back,viewport).x
	print("DATA ",lamp.name," power ",power," rain ",drops," restored ",restored)
	if power<24 or drops<120 or restored>0:failures+=1
	if stock<0:return
	lamp.set_instance_shader_parameter("doorway_bay",float((stock+3)%16))
	var changed:=await capture(false,true,1.)
	var center_y:=1.31 if style==0 else 1.484
	var half:=Vector3(.731,.609,.018) if style==0 else Vector3(.535,.371,.018)
	var mid:=Vector3(.81,center_y,.061)
	var pane:=Rect2(camera.unproject_position(mid),Vector2.ZERO)
	for k in 8:pane=pane.expand(camera.unproject_position(AABB(mid-half,half*2.).get_endpoint(k)))
	var visible:=difference(day,changed,pane)
	camera.look_at_from_position(center+Vector3(.224,-.032,-2.87),center)
	var rear:=await capture(false,true,1.)
	lamp.set_instance_shader_parameter("doorway_bay",float(stock))
	var fixed:=await capture(false,true,1.)
	var blind:=difference(rear,fixed,viewport).x
	print("DATA ",lamp.name," shelves ",visible," inside ",blind)
	if visible.x<1600 or visible.y!=0 or blind!=0:failures+=1
	if "--save" in OS.get_cmdline_user_args():
		lit.save_png("user://"+lamp.name+"Lit.png")
		day.save_png("user://"+lamp.name+"Front.png")
		fixed.save_png("user://"+lamp.name+"Back.png")

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	var doors:=Doors.new()
	lamp=MeshInstance3D.new()
	scene.add_child(lamp)
	finish=doors.material
	lamp.material_override=finish
	var center:=Vector3(.81,.994,.084)
	await verify(doors.leaf,center,0,13)
	await verify(doors.porch,center,2,0)
	await verify(doors.flat,center,1,1)
	await verify(doors.surround,Vector3(.01,1.07,.316),0,-1)
	await verify(doors.veranda,Vector3(.01,1.154,.318),2,-1)
	if failures:push_error("Door checks failed %d"%failures)
	else:print("PASS five entrance models, 3 detail levels, wet finishes, power and paired glass")
	quit(int(failures>0))
