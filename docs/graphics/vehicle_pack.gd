extends SceneTree

# Convert Blender metres into the chassis's dent and decal coordinates.
# Glazing and lamps keep their own shaders. Keep both wheel LODs in one surface.
var source: String
const Coach := preload("res://scripts/coachwork.gd")
const Door := preload("res://scripts/coach_door.gd")
const LAYERS := ["Enamel","Glazing","Fittings","Projectors","Stop"]

func append(mesh:ArrayMesh,part:String,chassis:=false,flip:=false,middle:="",optical:=false)->void:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var split:=0
	for key:String in [part,middle]:
		if key.is_empty():break
		var data:=FileAccess.get_file_as_bytes(source+key+".tri").to_float32_array()
		assert(not data.is_empty() and data.size()%27==0)
		var uv:=PackedFloat32Array()
		if optical:
			uv=FileAccess.get_file_as_bytes(source+key+".tri.uv").to_float32_array()
			assert(uv.size()*9==data.size()*2,"Missing lens coordinates for "+key)
		var ao:=PackedByteArray()
		var layer:=key.left(-1)
		if layer.ends_with("Rim") or (chassis and (layer.ends_with("Enamel") or layer.ends_with("Fittings"))):
			ao=FileAccess.get_file_as_bytes(source+key+".tri.ao")
			assert(ao.size()*9==data.size(),"Missing exposure for "+key)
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
			@warning_ignore("integer_division")
			var exposure:=ao[j/9]/255. if not ao.is_empty() else 1.
			if optical:
				@warning_ignore("integer_division")
				var offset:=(j/9)*2
				tool.set_uv(Vector2(uv[offset],uv[offset+1]))
			tool.set_color(Color(data[j+6],data[j+7],data[j+8],exposure))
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
