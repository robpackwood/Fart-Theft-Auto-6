extends SceneTree

const INPUT:="res://.build-tools/graphics/models/"
const OUT:="res://assets/detail/pushcart.res"

func part(st:SurfaceTool,label:String,body:bool)->int:
	var stream:=FileAccess.get_file_as_bytes(INPUT+label+".tri").to_float32_array()
	assert(stream.size()>60 and stream.size()%60==0)
	for i in range(0,stream.size(),20):
		var v:=Vector3(stream[i],stream[i+1],stream[i+2])
		var n:=Vector3(stream[i+3],stream[i+4],stream[i+5])
		assert(v.is_finite() and v.y>=-.002 and v.y<3. and absf(v.x)<1.23 and absf(v.z)<1.31)
		if not body:
			assert(v.y>=1.111 and v.y<1.53 and absf(v.x+.141)<.4 and absf(v.z-.033)<.31)
		assert(n.length_squared()>.98)
		var role:=stream[i+9]
		assert(role>=1. and role<=14.)
		st.set_color(Color(stream[i+6],stream[i+7],stream[i+8]))
		st.set_uv(Vector2(role,0))
		st.set_normal(n.normalized())
		st.add_vertex(v)
	@warning_ignore("integer_division")
	return stream.size()/20

func assemble(label:String,body:bool)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near:=part(st,label+("2" if body else "1"),body)
	var far:=part(st,label+"0",body)
	st.index()
	var arrays:=st.commit_to_arrays()
	var index:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	assert(index.size()==near+far and far<near*.16 and near<(54000 if body else 21600))
	arrays[Mesh.ARRAY_INDEX]=index.slice(0,near)
	var mesh:=ArrayMesh.new()
	mesh.resource_name=label
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{(.013 if body else .007):index.slice(near)})
	mesh.set_meta("street_indices",far)
	return mesh

func _initialize()->void:
	var menu:Array=JSON.parse_string(FileAccess.get_file_as_string(INPUT+"Specials.json"))
	var models:=Resource.new()
	var body:=assemble("Pushcart",true)
	if body==null:
		quit(1)
		return
	models.set_meta("Pushcart",body)
	var specials:={}
	for i in menu.size():
		var worktop:=assemble("Special%02d"%i,false)
		if worktop==null:
			quit(1)
			return
		worktop.resource_name=menu[i]
		specials[menu[i]]=worktop
	if specials.size()!=25:
		quit(1)
		return
	models.set_meta("specials",specials)
	if ResourceSaver.save(models,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	print("PASS Pushcart ",body.get_aabb()," and ",specials.size()," specialties")
	quit()
