extends "res://docs/overnight/display_check.gd"

const STOCK:=preload("res://scripts/metro_stock.gd").STOCK
const ROUTES:=preload("res://scripts/metro_line.gd").PAINT
const PARTS:={
	"Cab":[0.,Vector3(.0,.795,.3)],
	"Leaf":[-PI*.5,Vector3(.0,.788,.0)],
	"Bench":[PI*.5,Vector3(.924,.746,.691)],
	"Ceiling":[.0,Vector3(.0,2.099,4.989)],
	"Bogie":[-PI*.5,Vector3(.949,-.584,.355)],
	"Cooler":[.0,Vector3(.0,2.811,.94)],
	"Bay":[PI*.5,Vector3(1.271,1.312,-.932)],
	"Gangway":[.0,Vector3(.0,.938,.281)]
}

func still(route:int,tail:bool,rain:bool)->Image:
	var color:Color=ROUTES[route]
	lamp.set_instance_shader_parameter("line_color",Vector3(color.r,color.g,color.b))
	finish.set_shader_parameter("tail",tail)
	finish.set_shader_parameter("wet",rain)
	for j in 6:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	lamp=MeshInstance3D.new()
	scene.add_child(lamp)
	finish.shader=preload("res://scripts/rail_finish.gdshader")
	finish.set_shader_parameter("concrete",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	finish.set_shader_parameter("texture_fleck",preload("res://assets/materials/gravel_concrete_03_diff.jpg"))
	finish.set_shader_parameter("fabric",preload("res://assets/materials/denim_fabric_diff.jpg"))
	preload("res://scripts/surface_library.gd").metal(finish)
	lamp.material_override=finish
	var full:=Rect2(Vector2.ZERO,VIEW)
	for key:String in PARTS:
		lamp.name=key
		lamp.mesh=STOCK.get_meta(key)
		lamp.rotation.y=PARTS[key][0]
		var center:Vector3=lamp.basis*PARTS[key][1]
		await ranges(center)
		camera.position=center+Vector3(.23,1.62 if key=="Cooler" else (-.84 if key=="Ceiling" else .46),2.4)
		camera.look_at(center)
		var a:=await still(0,false,false)
		var b:=await still(1,false,false)
		var red:=await still(0,true,false)
		var wet:=await still(0,false,true)
		var back:=await still(0,false,false)
		if key=="Cab" or key=="Cooler":
			var rainy_tail:=await still(0,true,true)
			finish.set_shader_parameter("motion",Vector4(cos(.163),sin(.163),cos(.696),sin(.696)))
			var step:=await still(0,false,true)
			var hold:=await still(0,false,true)
			var dry:=await still(0,false,false)
			var parked:=await still(0,true,true)
			var moving:=difference(step,wet,full).x
			var still_count:=difference(step,hold,full).x
			var clear:=difference(a,dry,full).x
			var rear:=difference(rainy_tail,parked,full).x
			print("DATA ",key," motion ",moving," frozen ",still_count," dry ",clear," rear ",rear)
			if moving<25 or still_count>0 or (clear>0)!=(key=="Cooler") or (rear>0)!=(key=="Cooler"):failures+=1
			if "--save" in OS.get_cmdline_user_args():step.save_png("user://"+key+"Motion.png")
			finish.set_shader_parameter("motion",Vector4(1,0,1,0))
		var route:=difference(a,b,full).x
		var tail:=difference(a,red,full).x
		var drops:=difference(a,wet,full).x
		var reset:=difference(a,back,full).x
		print("DATA ",key," livery ",route," tail lamps ",tail," wet ",drops," reset ",reset)
		if (route>0)!=(key in ["Cab","Leaf","Ceiling","Bench"]):failures+=1
		if (tail>0)!=(key=="Cab") or drops==0 or reset>0:failures+=1
		if "--save" in OS.get_cmdline_user_args():a.save_png("user://"+key+"Assembly.png")
	if failures>0:push_error("Train tests failed %d checks"%failures)
	else:print("PASS rolling stock LOD, route paint, weather, wipers, fans and reversible lamps")
	quit(int(failures>0))
