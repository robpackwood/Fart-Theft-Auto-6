extends SceneTree

const ROOT:="res://.build-tools/overnight/casements/"
const LIBRARY:="res://assets/detail/casements.res"

func emit(label:String)->ArrayMesh:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var counts:PackedInt32Array=[]
	for distance in [2,1,0]:
		var data:=FileAccess.get_file_as_bytes(ROOT+label+str(distance)+".frame").to_float32_array()
		if data.is_empty() or data.size()%33!=0:return null
		counts.append(data.size()/11)
		for k in range(0,data.size(),11):
			var p:=Vector3(data[k],data[k+1],data[k+2])
			var normal:=Vector3(data[k+3],data[k+4],data[k+5])
			var tag:=Vector2(data[k+9],data[k+10])
			if not p.is_finite() or not normal.is_finite() or absf(normal.length()-1.)>.002:return null
			if absf(p.x)>1.25 or absf(p.y)>.83 or p.z>.361 or p.z<-.09:return null
			if tag.x<0. or tag.x>5. or tag.y<=.0 or tag.y>1.:return null
			mesh.set_normal(normal)
			mesh.set_color(Color(data[k+6],data[k+7],data[k+8]))
			mesh.set_uv(tag)
			mesh.add_vertex(p)
	mesh.index()
	var arrays:=mesh.commit_to_arrays()
	var all_indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var end:=counts[0]+counts[1]
	var lod:={.011:all_indices.slice(counts[0],end),.031:all_indices.slice(end)}
	arrays[Mesh.ARRAY_INDEX]=all_indices.slice(0,counts[0])
	var result:=ArrayMesh.new()
	result.resource_name=label
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lod)
	result.set_meta("indices",counts)
	print("DATA ",label," ",counts," ",result.get_aabb())
	return result

func _initialize()->void:
	var library:=Resource.new()
	for label in ["Brownstone","Mansard","Seaside","Factory","Civic"]:
		var shape:=emit(label)
		if not shape:
			push_error("Invalid "+label+" window")
			quit(1)
			return
		library.set_meta(label,shape)
	var code:=ResourceSaver.save(library,LIBRARY,ResourceSaver.FLAG_COMPRESS)
	if code==OK:print("PASS casements")
	quit(code)
