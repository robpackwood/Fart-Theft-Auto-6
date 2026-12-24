extends SceneTree

const OUT:="res://assets/detail/rearview.res"
const SOURCE:="res://.build-tools/graphics/rearview/"

func part(st:SurfaceTool,key:String,role:int)->int:
	var raw:=FileAccess.get_file_as_bytes(SOURCE+key+".tri").to_float32_array()
	assert(raw.size()>27 and raw.size()%27==0)
	for i in range(0,raw.size(),9):
		var p:=Vector3(raw[i],raw[i+1],raw[i+2])
		var n:=Vector3(raw[i+3],raw[i+4],raw[i+5])
		assert(p.is_finite() and n.length_squared()>.98)
		st.set_normal(n.normalized())
		st.set_color(Color(raw[i+6],raw[i+7],raw[i+8]))
		st.set_uv(Vector2(role,0))
		st.add_vertex(p)
	@warning_ignore("integer_division")
	return raw.size()/9

func assemble(special:bool)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near:=0
	if special:near+=part(st,"MirrorHead",0)
	near+=part(st,"Silvering",1)
	near+=part(st,"Cord",2)
	near+=part(st,"Alpine",3)
	var far:=0
	if special:far+=part(st,"MirrorFar",0)
	far+=part(st,"CordFar",2)
	far+=part(st,"AlpineFar",3)
	st.index()
	var data:=st.commit_to_arrays()
	var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	assert(near<=3600*3 and far<320*3 and ids.size()==near+far)
	data[Mesh.ARRAY_INDEX]=ids.slice(0,near)
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.00265:ids.slice(near)})
	result.set_meta("far_count",far)
	return result

func _initialize()->void:
	var models:=Resource.new()
	models.set_meta("standard",assemble(false))
	models.set_meta("touring",assemble(true))
	if ResourceSaver.save(models,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	print("PASS Rearview assemblies")
	quit()
