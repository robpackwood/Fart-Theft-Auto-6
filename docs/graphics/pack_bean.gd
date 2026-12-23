extends SceneTree

# Convert Blender metres into the chassis's dent and decal coordinates.
# Glazing and lamps keep their own shaders. Cut both working doors from
# the same near mesh, so opening a door never swaps to the traffic sedan.
const SOURCE := "res://.build-tools/graphics/bean/"
const TARGET := "res://assets/detail/bean01.res"
const Coach := preload("res://scripts/coachwork.gd")
const Door := preload("res://scripts/coach_door.gd")
const LAYERS := ["Enamel","Glazing","Fittings","Projectors","Stop"]

func append(mesh:ArrayMesh,part:String,chassis:=false,flip:=false,middle:="")->void:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var split:=0
	for key:String in [part,middle]:
		if key.is_empty():break
		var data:=FileAccess.get_file_as_bytes(SOURCE+key+".tri").to_float32_array()
		assert(not data.is_empty() and data.size()%27==0)
		for i in range(0,data.size(),9):
			@warning_ignore("integer_division")
			var j:=i+(1-(i/9)%3)*18 if flip else i
			var point:=Vector3(data[j],data[j+1],data[j+2])
			var normal:=Vector3(data[j+3],data[j+4],data[j+5])
			if chassis:
				point=Coach._local(point)
				normal=Vector3(normal.z*.94,normal.y*.94,-normal.x*1.065)
			elif flip:
				point.x=-point.x
				normal.x=-normal.x
			tool.set_color(Color(data[j+6],data[j+7],data[j+8]))
			tool.set_normal(normal.normalized())
			tool.add_vertex(point)
		if key==part:split=data.size()/9
	tool.index()
	var arrays:=tool.commit_to_arrays()
	var lod:={}
	if not middle.is_empty():
		var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		arrays[Mesh.ARRAY_INDEX]=ids.slice(0,split)
		lod[.01]=ids.slice(split)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lod)

func save(asset:Resource,path:String)->bool:
	if ResourceSaver.save(asset,path,ResourceSaver.FLAG_COMPRESS)!=OK:
		push_error("Could not pack "+path)
		return false
	return true

func _initialize()->void:
	var library:=Resource.new()
	for lod in 2:
		var body:=ArrayMesh.new()
		body.resource_name="BEAN-01" if lod==0 else "BEAN-01 Street"
		body.set_meta("roll_envelope",Vector4(.958,1.437,.332,.59))
		for layer in LAYERS:append(body,layer+str(lod),true)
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
