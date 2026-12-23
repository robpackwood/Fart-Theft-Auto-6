extends "res://docs/overnight/display_check.gd"

const River:=preload("res://scripts/river.gd")
const Finish:=preload("res://scripts/surface_library.gd")
# Center and camera offset in the original model’s axes.
const TESTS:={
	"Rail":[Vector3(.687,.571,.038),Vector3(.19,.288,1.093)],
	"Lantern":[Vector3(.0,4.008,.03),Vector3(.116,.24,1.467)],
	"Tower":[Vector3(.0,10.96,.03),Vector3(.612,.583,2.963)],
	"Cutwater":[Vector3(.0,.448,.24),Vector3(.349,.629,2.348)],
	"Arch":[Vector3(.0,4.964,.03),Vector3(.312,.661,1.587)],
	"Suspension":[Vector3(.0,4.246,.03),Vector3(.175,.337,1.49)],
	"Lintel":[Vector3(.0,10.439,.11),Vector3(.277,1.318,2.217)],
	"Soffit":[Vector3(.0,-.775,.3),Vector3(.451,-.903,2.74)]
}

func capture(wet:bool,lit:bool,sun:float)->Image:
	finish.set_shader_parameter("storm",wet)
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(1.,.0,1. if lit else .0,.0))
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.46,.64,.62,sun))
	for i in 7:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	finish.shader=preload("res://scripts/bridge_metal.gdshader")
	Finish.stone(finish)
	Finish.metal(finish)
	lamp=MeshInstance3D.new()
	scene.add_child(lamp)
	lamp.material_override=finish
	var full:=Rect2(Vector2.ZERO,VIEW)
	for key:String in TESTS:
		lamp.name=key
		lamp.mesh=River.BRIDGES.get_meta(key)
		var center:Vector3=TESTS[key][0]
		await ranges(center)
		camera.look_at_from_position(center+TESTS[key][1],center)
		var lit:=await capture(false,true,.0)
		var dark:=await capture(false,false,.0)
		var restore:=await capture(false,true,.0)
		var wet:=await capture(true,true,.0)
		var day:=await capture(false,true,1.)
		var power:=difference(lit,dark,full).x
		var reset:=difference(lit,restore,full).x
		var rain:=difference(lit,wet,full).x
		var daylight:=difference(day,dark,full).x
		print("DATA ",key," outage ",power," restored ",reset," rain ",rain," daylight ",daylight)
		if (power>0)!=(key not in ["Cutwater","Soffit"]) or reset>0 or daylight>0 or rain<80:failures+=1
		if "--save" in OS.get_cmdline_user_args():lit.save_png("user://"+key+"Lit.png")
	if failures==0:print("PASS river bridge levels, rain, lighting and restoration")
	else:push_error("Failed bridge checks "+str(failures))
	quit(int(failures>0))
