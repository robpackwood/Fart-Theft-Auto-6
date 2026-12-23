extends "res://docs/overnight/display_check.gd"

const Network:=preload("res://scripts/skyrail.gd")
const Finish:=preload("res://scripts/surface_library.gd")
const FOCUS:={
	"Windward":Vector3(.0,1.31,.19),
	"Crosstown":Vector3(-.22,11.718,.19),
	"Crosshead":Vector3(1.277,-.245,.21),
	"Cantilever":Vector3(-2.777,-.245,.21),
	"Deck":Vector3(1.932,-1.223,5.75),
	"Ties":Vector3(.735,-1.148,.319)
}

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	var bed:=preload("res://assets/detail/ballast.res").get_image()
	if bed.get_size()!=Vector2i(1024,1024) or not bed.has_mipmaps():failures+=1
	lamp=MeshInstance3D.new()
	scene.add_child(lamp)
	finish.shader=preload("res://scripts/viaduct.gdshader")
	finish.set_shader_parameter("ballast",preload("res://assets/detail/ballast.res"))
	Finish.stone(finish)
	Finish.metal(finish)
	Finish.timber(finish)
	lamp.material_override=finish
	var full:=Rect2(Vector2.ZERO,VIEW)
	for key:String in FOCUS:
		lamp.name=key
		lamp.mesh=Network.VIADUCT.get_meta(key)
		lamp.rotation.y=-PI*.5 if key in ["Ties","Deck"] else .0
		var focus:Vector3=lamp.basis*FOCUS[key]
		await ranges(focus)
		camera.position=focus+Vector3(.0,.64,1.63)
		camera.look_at(focus)
		var normal:=await measure(true,false,true)
		var off:=await measure(true,false,false)
		var wet:=await measure(true,true,true)
		var back:=await measure(true,false,true)
		var power:=difference(normal,off,full)
		var water:=difference(wet,normal,full)
		var dry:=difference(normal,back,full)
		print("DATA ",key," wet ",water.x," blackout ",power.x," restored ",dry.x)
		if (power.x>0)!=(key=="Deck") or water.x<130 or dry.x!=0:failures+=1
		if "--save" in OS.get_cmdline_user_args():
			normal.save_png("user://"+key+"Iron.png")
	if failures>0:push_error("Railway checks failed %d"%failures)
	else:print("PASS railway detail levels, track markers and wet surfaces")
	quit(int(failures>0))
