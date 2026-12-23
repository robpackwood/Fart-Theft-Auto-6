extends "res://docs/overnight/display_check.gd"

const Diner:=preload("res://scripts/diner_trim.gd")
const CENTRES:={
	"CornerCastle":Vector3(.0,1.655,.17),
	"CornerBell":Vector3(.0,1.655,.17),
	"SideCastle":Vector3(.0,2.345,.235),
	"SideBell":Vector3(.0,2.345,.235),
	"FrontCastle":Vector3(3.746,3.,.4),
	"FrontBell":Vector3(-3.27,3.58,.42),
}

func validate_tile(clay:Image)->void:
	if not clay.has_mipmaps() or clay.get_format()!=Image.FORMAT_RGBA8:
		failures+=1
		return
	# Alternating rows put either a joint or a tile centre on the wrap.
	# Mip zero retains relief and distinct gloss across that seam.
	for row in 12:
		var y:=64+128*row
		var start:=128*(row%2)
		for col in 6:
			var joint:=clay.get_pixel(start+256*col,y)
			var mid:=clay.get_pixel((start+256*col+128)%1536,y)
			if joint.a>.36 or mid.a<.99 or mid.r-joint.r<.29 or joint.b-mid.b<.12:
				push_error("Missing tile or grout at %d, %d"%[row,col])
				failures+=1

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	var trim:=Diner.new()
	validate_tile(preload("res://assets/detail/stoneware.res").get_image())
	lamp=MeshInstance3D.new()
	scene.add_child(lamp)
	for key:String in CENTRES:
		await circuit(key,Diner.LIBRARY.get_meta(key),trim.finish,CENTRES[key])
	lamp.name="RoofCastle"
	lamp.mesh=Diner.LIBRARY.get_meta("RoofCastle")
	await ranges(Vector3(0,3.5,0))
	if failures>0:push_error("Restaurant checks failed %d"%failures)
	else:print("PASS restaurant lighting and detail levels")
	quit(int(failures>0))
