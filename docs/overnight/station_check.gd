extends "res://docs/overnight/display_check.gd"
const Kit:=preload("res://scripts/rail_civil.gd")
const FOCUS:={
	"WindwardLift":Vector3(.0,1.886,1.22),
	"CrosstownLift":Vector3(.0,1.886,1.22),
	"Seats":Vector3(3.789,.48,.0),
	"StationBoard":Vector3(0.,.0,.06),
	"Guard":Vector3(-.051,.52,.112),
	"Platform":Vector3(4.47,-.185,1.64),
	"CanopyPost":Vector3(2.733,2.717,.0),
	"WeatherRoof":Vector3(1.785,2.989,.0)
}

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	lamp=MeshInstance3D.new()
	scene.add_child(lamp)
	finish=Kit.station_paint(Color("05938d"))
	lamp.material_override=finish
	var full:=Rect2(Vector2.ZERO,VIEW)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.1,-.7,.25,.0))
	for key:String in FOCUS:
		lamp.name=key
		lamp.mesh=Kit.STATIONS.get_meta(key)
		lamp.rotation.y=PI*.5 if key in ["Seats","Guard","WeatherRoof"] else -PI*.5 if key=="Platform" else .0
		var focus:Vector3=lamp.basis*FOCUS[key]
		await ranges(focus)
		camera.position=focus+Vector3(.0,-.41 if key=="CanopyPost" else .21,1.549)
		camera.look_at(focus)
		for k in 9:await RenderingServer.frame_post_draw
		var normal:=await measure(true,false,true)
		var off:=await measure(true,false,false)
		var wet:=await measure(true,true,true)
		var back:=await measure(true,false,true)
		var power:=difference(normal,off,full)
		var water:=difference(wet,normal,full)
		var dry:=difference(normal,back,full)
		print("DATA ",key," wet ",water.x," blackout ",power.x," restored ",dry.x)
		if (power.x>0)!=(key not in ["Seats","Guard"]) or water.x<45 or dry.x!=0:failures+=1
		if "--save" in OS.get_cmdline_user_args():
			normal.save_png("user://"+key+"Dry.png")
			wet.save_png("user://"+key+"Wet.png")
	if failures>0:push_error("Station checks failed %d"%failures)
	else:print("PASS station detail levels, blackout and wet surfaces")
	quit(int(failures>0))
