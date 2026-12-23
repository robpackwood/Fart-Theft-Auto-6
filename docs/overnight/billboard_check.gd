extends "res://docs/overnight/display_check.gd"

const Street:=preload("res://scripts/city.gd")

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var stage:=booth()
	lamp=MeshInstance3D.new()
	stage.add_child(lamp)
	lamp.name="Cabinet"
	lamp.mesh=Street.BILLBOARD
	finish.shader=preload("res://scripts/billboard_print.gdshader")
	finish.set_shader_parameter("accent",Color("ffb843"))
	finish.set_shader_parameter("ink",Color("ea4259"))
	preload("res://scripts/surface_library.gd").metal(finish)
	lamp.material_override=finish
	var center:=Vector3(0.,1.88,.082)
	finish.set_shader_parameter("studio",lamp.mesh.get_meta("print00"))
	await ranges(center)
	camera.look_at_from_position(Vector3(.053,1.54,2.04),center)
	for i in 15:await RenderingServer.frame_post_draw
	var poster:=Rect2(camera.unproject_position(Vector3(-1.138,2.236,.081)),Vector2.ZERO)
	poster=poster.expand(camera.unproject_position(Vector3(1.138,1.52,.081))).grow(-13.)
	var base:=Rect2(camera.unproject_position(Vector3(-.167,1.416,.066)),Vector2.ZERO)
	base=base.expand(camera.unproject_position(Vector3(.146,1.123,.066)))
	var lens:=Rect2(camera.unproject_position(Vector3(.619,2.293,.258)),Vector2.ZERO)
	lens=lens.expand(camera.unproject_position(Vector3(.822,2.255,.132))).grow(4.)
	for i in 13:
		finish.set_shader_parameter("studio",lamp.mesh.get_meta("print%02d"%i))
		finish.set_shader_parameter("treatment",i%3)
		var lit:=await sample(true,false,true)
		var off:=await sample(false,false,true)
		var wet:=await sample(true,true,true)
		var back:=await sample(true,false,true)
		var day:=await sample(true,false,false)
		var day_off:=await sample(false,false,false)
		var power:=difference(lit,off,poster).x
		var bulb:=difference(lit,off,lens).x
		var pole:=difference(lit,off,base).x
		var water:=difference(lit,wet,poster).x
		var cycle:=difference(lit,back,Rect2(Vector2.ZERO,VIEW))
		var daylight:=difference(day,day_off,Rect2(Vector2.ZERO,VIEW))
		print("DATA poster ",i," power ",power," bulb ",bulb," base ",pole," rain ",water," restored ",cycle," day ",daylight)
		if power<8000 or bulb<8 or pole!=0 or water<400 or cycle!=Vector2i.ZERO or daylight!=Vector2i.ZERO:failures+=1
		if i==0 and "--save" in OS.get_cmdline_user_args():
			lit.save_png("user://FloodOn.png")
			off.save_png("user://FloodOff.png")
	if failures:push_error("Poster circuits failed %d"%failures)
	else:print("PASS cabinet detail, 13 floodlights, blackout, daylight and rain")
	quit(int(failures>0))
