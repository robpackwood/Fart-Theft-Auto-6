extends "res://docs/overnight/crossing_check.gd"

const Walk:=preload("res://scripts/river_walk.gd")
const VIEWS:={
	"Beacon":[Vector3(.0,1.223,.03),Vector3(.59,.248,1.11)],
	"Walk":[Vector3(.0,.517,.03),Vector3(1.267,.221,.36)],
	"Fender":[Vector3(.18,-1.269,.0),Vector3(1.098,.267,.388)],
	"Steps":[Vector3(.18,-1.241,.0),Vector3(1.721,.268,.324)],
	"Tender":[Vector3(.0,.431,.0),Vector3(3.97,1.08,1.98)],
	"Landing":[Vector3(.0,.421,.0),Vector3(3.81,1.371,2.821)]
}

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	var walk:=Walk.new()
	finish=walk.finish
	lamp=MeshInstance3D.new()
	scene.add_child(lamp)
	lamp.material_override=finish
	var full:=Rect2(Vector2.ZERO,VIEW)
	for key:String in VIEWS:
		lamp.name=key
		lamp.mesh=Walk.KIT.get_meta(key)
		lamp.set_instance_shader_parameter("afloat",key=="Tender")
		lamp.set_instance_shader_parameter("breakaway",key in ["Walk","Beacon"])
		var center:Vector3=VIEWS[key][0]
		await ranges(center)
		camera.look_at_from_position(center+VIEWS[key][1],center)
		var lit:=await capture(false,true,.0)
		var dark:=await capture(false,false,.0)
		var day:=await capture(false,true,1.)
		var wet:=await capture(true,true,.0)
		finish.set_shader_parameter("breach",Vector3(0.,0.,3.6))
		var broken:=await capture(false,true,.0)
		finish.set_shader_parameter("breach",Vector3.ZERO)
		var reset:=await capture(false,true,.0)
		walk.advance(.714)
		var moved:=await capture(false,true,.0)
		var held:=await capture(false,true,.0)
		var power:=difference(lit,dark,full).x
		var rain:=difference(lit,wet,full).x
		var damage:=difference(lit,broken,full).x
		var swell:=difference(lit,moved,full).x
		var stable:=difference(moved,held,full).x
		print("DATA ",key," power ",power," rain ",rain," breached ",damage," swell ",swell," photo ",stable)
		if (power>0)!=(key=="Beacon") or rain<80:failures+=1
		if difference(day,dark,full).x>0 or difference(lit,reset,full).x>0:failures+=1
		if (damage>0)!=(key in ["Walk","Beacon"]):failures+=1
		if (swell>0)!=(key=="Tender") or stable>0:failures+=1
		if "--save" in OS.get_cmdline_user_args():lit.save_png("user://"+key+"Lit.png")
	if failures==0:print("PASS moorings, lighting, rain, breach, wave motion, pause and detail levels")
	else:push_error("Failed mooring checks "+str(failures))
	quit(int(failures>0))
