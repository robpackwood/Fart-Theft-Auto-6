extends SceneTree

const FROM:="res://.build-tools/graphics/windows/"
const OUT:="res://assets/detail/"

func read(key:String)->ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var counts:=PackedInt32Array()
	for suffix:String in ["","1","2","3"]:
		var data:=FileAccess.get_file_as_bytes(FROM+key+suffix+".tri").to_float32_array()
		if data.is_empty() or data.size()%27!=0:return null
		if counts.size()>0 and counts[-1]<=data.size()/9:return null
		counts.append(data.size()/9)
		for i in range(0,data.size(),9):
			var p:=Vector3(data[i],data[i+1],data[i+2])
			var n:=Vector3(data[i+3],data[i+4],data[i+5])
			if not p.is_finite() or not n.is_finite() or absf(n.length()-1.)>.002:return null
			if absf(p.x)>1. or absf(p.y)>.8 or p.z<-.061 or p.z>.344:return null
			if suffix=="3" and n.z<.999:return null
			tool.set_color(Color(data[i+6],data[i+7],data[i+8]))
			tool.set_normal(n)
			tool.add_vertex(p)
	tool.index()
	var a:=tool.commit_to_arrays()
	var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var end:=counts[0]
	var stages:={}
	for level:float in [.027,.059,.118]:
		var start:=end
		end+=counts[stages.size()+1]
		stages[level]=indices.slice(start,end)
	a[Mesh.ARRAY_INDEX]=indices.slice(0,counts[0])
	var result:=ArrayMesh.new()
	result.resource_name=key
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],stages)
	result.set_meta("indices",counts)
	print("DATA ",key," indices ",counts," ",result.get_aabb())
	return result

func _initialize()->void:
	for name:String in ["railing","surround"]:
		var shape:=read(name)
		var path:=OUT+name+".res"
		if not shape or ResourceSaver.save(shape,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			push_error("Could not build "+name)
			quit(1)
			return
	print("PASS pack_irons")
	quit()
