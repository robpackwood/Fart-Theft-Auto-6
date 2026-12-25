extends SceneTree

const PATH:="res://.build-tools/graphics/models/Registration"
const OUT:="res://assets/detail/registration.res"

func add_shape(st:SurfaceTool,level:int)->int:
	var data:=FileAccess.get_file_as_bytes(PATH+str(level)+".tri").to_float32_array()
	assert(data.size()%60==0 and not data.is_empty())
	for i in range(0,data.size(),20):
		var p:=Vector3(data[i],data[i+1],data[i+2])
		var n:=Vector3(data[i+3],data[i+4],data[i+5])
		assert(p.is_finite() and p.abs().x<.26 and p.abs().y<.092 and p.abs().z<.08)
		st.set_normal(n)
		st.set_color(Color(data[i+6],data[i+7],data[i+8]))
		st.set_uv(Vector2(data[i+9],0))
		st.add_vertex(p)
	return data.size()/20

func _initialize()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high:=add_shape(st,2)
	var low:=add_shape(st,0)
	st.index()
	var arrays:=st.commit_to_arrays()
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	assert(indices.size()==high+low and high<=7200 and low<900)
	arrays[Mesh.ARRAY_INDEX]=indices.slice(0,high)
	var shape:=ArrayMesh.new()
	shape.resource_name="Gas City registration"
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.0023:indices.slice(high)})
	var field:=FileAccess.get_file_as_bytes(PATH+".rgba")
	assert(field.size()==1024*1024*4)
	var ink:=Image.create_from_data(1024,1024,false,Image.FORMAT_RGBA8,field)
	ink.generate_mipmaps()
	shape.set_meta("dies",ImageTexture.create_from_image(ink))
	if ResourceSaver.save(shape,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	print("PASS registration ",high/3," / ",low/3)
	quit()
