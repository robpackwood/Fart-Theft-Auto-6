extends SceneTree

const INPUT:="res://.build-tools/graphics/blades/"
const OUT:="res://assets/detail/wiper_bank.res"
const W:=192
const H:=96

func specs(file:String)->PackedVector4Array:
	var values:=FileAccess.get_file_as_bytes(INPUT+file+".bin").to_float32_array()
	var result:=PackedVector4Array()
	for i in 15:
		result.append(Vector4(values[4*i],values[4*i+1],values[4*i+2],values[4*i+3]))
	return result

func rig(count:int)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var split:=0
	var vertices:=0
	for level in [2,0]:
		var bytes:=FileAccess.get_file_as_bytes("res://.build-tools/graphics/models/Wiper%d.tri"%level)
		var stream:=bytes.to_float32_array()
		assert(stream.size()>60 and stream.size()%60==0)
		for index in count:
			for i in range(0,stream.size(),20):
				var v:=Vector3(stream[i],stream[i+1],stream[i+2])
				var n:=Vector3(stream[i+3],stream[i+4],stream[i+5])
				assert(n.length_squared()>.98 and v.y>.0 and v.x<.65 and v.z<.041)
				st.set_color(Color(stream[i+6],stream[i+7],stream[i+8]))
				st.set_normal(n.normalized())
				st.set_uv(Vector2(stream[i+9],index))
				st.add_vertex(v)
				vertices+=1
		if level==2:split=vertices
	st.index()
	var arrays:=st.commit_to_arrays()
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	assert(indices.size()==vertices and vertices-split<split*.31)
	arrays[Mesh.ARRAY_INDEX]=indices.slice(0,split)
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.006:indices.slice(split)})
	return mesh

func _initialize()->void:
	var rack:=Resource.new()
	var data:=FileAccess.get_file_as_bytes(INPUT+"slope.rgba16")
	var step:=W*H*8
	var list:Array[Image]=[]
	if data.size()!=step*15:
		quit(1)
		return
	for i in 15:
		list.append(Image.create_from_data(W,H,false,Image.FORMAT_RGBAH,data.slice(i*step,(i+1)*step)))
	var curved:=Texture2DArray.new()
	if curved.create_from_images(list)!=OK:
		quit(1)
		return
	rack.set_meta("slope",curved)
	rack.set_meta("tilt",specs("tilt"))
	rack.set_meta("fit",specs("fit"))
	rack.set_meta("pair",rig(2))
	rack.set_meta("trio",rig(3))
	if ResourceSaver.save(rack,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	var check:=ResourceLoader.load(OUT,"",ResourceLoader.CACHE_MODE_IGNORE)
	assert(check.get_meta("slope").get_layers()==15)
	for i in 15:assert(check.get_meta("slope").get_layer_data(i).get_data()==list[i].get_data())
	print("PASS 15 curved windscreens and two sizes of blade rack")
	quit()
