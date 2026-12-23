extends SceneTree
const DATA := "res://.build-tools/overnight/heritage/"
const OUTPUT := "res://assets/detail/heritage.res"

func part(name:String, with_lod:bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cut := 0
	for suffix: String in (["","_mid"] if with_lod else [""]):
		var data := FileAccess.get_file_as_bytes(DATA+name+suffix+".tri").to_float32_array()
		if data.is_empty() or data.size()%27 != 0:
			return null
		for i in range(0,data.size(),9):
			tool.set_color(Color(data[i+6],data[i+7],data[i+8]))
			tool.set_normal(Vector3(data[i+3],data[i+4],data[i+5]))
			tool.add_vertex(Vector3(data[i],data[i+1],data[i+2]))
			if suffix.is_empty():
				cut+=1
	tool.index()
	if not with_lod:
		return tool.commit()
	var a := tool.commit_to_arrays()
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	a[Mesh.ARRAY_INDEX] = indices.slice(0,cut)
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.012:indices.slice(cut)})
	return model

func _initialize() -> void:
	var library := Resource.new()
	for name: String in ["estate","estate_front","estate_stop","estate_glass","estate_mirror","rack3","rack4","rack3_mid","rack4_mid"]:
		var model := part(name,name in ["rack3","rack4"])
		if not model:
			push_error("Missing "+name)
			quit(1)
			return
		print("DATA ",name," ",model.get_aabb())
		model.resource_name=name
		library.set_meta(name,model)
	var status := ResourceSaver.save(library,OUTPUT,ResourceSaver.FLAG_COMPRESS)
	if status == OK:print("PASS heritage")
	quit(status)
