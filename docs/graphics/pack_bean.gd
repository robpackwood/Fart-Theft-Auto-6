extends "res://docs/graphics/vehicle_pack.gd"

const TARGET := "res://assets/detail/bean01.res"

func _initialize()->void:
	source="res://.build-tools/graphics/bean/"
	var library:=Resource.new()
	for lod in 2:
		var body:=ArrayMesh.new()
		body.resource_name="BEAN-01" if lod==0 else "BEAN-01 Street"
		body.set_meta("roll_envelope",Vector4(.958,1.437,.332,.59))
		for layer in LAYERS:
			append(body,layer+str(lod),true,false,"",layer in ["Projectors","Stop"])
		print(body.resource_name," ",body.get_aabb())
		library.set_meta("coach" if lod==0 else "street",body)
	for part in ["Touring","Steering","left","right"]:
		var piece:=ArrayMesh.new()
		piece.resource_name="BEAN-01 "+part
		if part in ["left","right"]:append(piece,"Rim0",false,part=="left","Rim1")
		else:append(piece,part)
		library.set_meta(part,piece)
	if not save(library,TARGET):
		quit(1)
		return
	var pose:=Transform3D(Basis(Vector3.UP,-PI*.5).scaled_local(Vector3(.94,.94,1.065)),Vector3.ZERO)
	for side:float in [-1.,1.]:
		var panel:=Door.generate(library.get_meta("coach"),pose,0,side)
		if panel.get_meta("count")<100 or not save(panel,Door.path_for(11,side,0)):
			quit(1)
			return
		print("Hinged triangles ",panel.get_meta("count"))
	print("PASS Bean")
	quit()
