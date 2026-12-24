extends SceneTree

const INPUT:="res://.build-tools/graphics/models/"
const OUT:="res://assets/detail/floorpan.res"

func part(st:SurfaceTool,label:String)->int:
	var stream:=FileAccess.get_file_as_bytes(INPUT+label+".tri").to_float32_array()
	assert(stream.size()>60 and stream.size()%60==0)
	for i in range(0,stream.size(),20):
		var v:=Vector3(stream[i],stream[i+1],stream[i+2])
		var n:=Vector3(stream[i+3],stream[i+4],stream[i+5])
		assert(v.is_finite() and v.y>.018 and v.y<.53 and absf(v.x)<.91 and absf(v.z)<2.24)
		assert(n.length_squared()>.98)
		var role:=stream[i+9]
		assert(role>=1. and role<=6.)
		st.set_color(Color(stream[i+6],stream[i+7],stream[i+8]))
		st.set_uv(Vector2(role,0))
		st.set_normal(n.normalized())
		st.add_vertex(v)
	@warning_ignore("integer_division")
	return stream.size()/20

func assemble(label:String)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near:=part(st,label+"2")
	var far:=part(st,label+"0")
	st.index()
	var arrays:=st.commit_to_arrays()
	var index:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	assert(index.size()==near+far and far<near*.33 and near<72000)
	arrays[Mesh.ARRAY_INDEX]=index.slice(0,near)
	var mesh:=ArrayMesh.new()
	mesh.resource_name=label
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.012:index.slice(near)})
	mesh.set_meta("street_indices",far)
	return mesh

func _initialize()->void:
	var models:=Resource.new()
	for name in ["Floorpan","DualBank","TractionPack","LadderFrame"]:
		var mesh:=assemble(name)
		if mesh==null:
			quit(1)
			return
		print(name," ",mesh.get_aabb())
		models.set_meta(name,mesh)
	if ResourceSaver.save(models,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	print("PASS Floorpan")
	quit()
