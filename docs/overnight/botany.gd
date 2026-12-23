extends RefCounted

# One material per Blender export, sharing a single vertex buffer across LODs.
const FIELDS:=17

static func mesh(prefix:String,bounds:AABB,levels:Array[int],errors:Array[float])->ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var counts:=PackedInt32Array()
	for level in levels:
		var data:=FileAccess.get_file_as_bytes(prefix+"%d.bin"%level).to_float32_array()
		if data.is_empty() or data.size()%(FIELDS*3)!=0:return null
		var count:=data.size()/FIELDS
		for k in range(0,data.size(),FIELDS):
			var p:=Vector3(data[k],data[k+1],data[k+2])
			var n:=Vector3(data[k+3],data[k+4],data[k+5])
			var tangent:=Vector3(data[k+6],data[k+7],data[k+8])
			var color:=Color(data[k+10],data[k+11],data[k+12])
			var uv:=Vector2(data[k+13],data[k+14])
			var flex:=Vector2(data[k+15],data[k+16])
			if not p.is_finite() or not bounds.has_point(p):return null
			if not n.is_finite() or absf(n.length()-1.)>.002:return null
			if not tangent.is_finite() or absf(tangent.length()-1.)>.002:return null
			if absf(n.dot(tangent))>.002 or absf(data[k+9])!=1.:return null
			if not uv.is_finite() or not flex.is_finite() or flex.y<0. or flex.y>1.:return null
			tool.set_normal(n)
			tool.set_tangent(Plane(tangent,data[k+9]))
			tool.set_uv(uv)
			tool.set_uv2(flex)
			tool.set_color(color)
			tool.add_vertex(p)
		if not counts.is_empty() and count>=counts[-1]:return null
		counts.append(count)
	tool.index()
	var arrays:=tool.commit_to_arrays()
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var start:=counts[0]
	var lods:={}
	for i in errors.size():
		var end:=start+counts[i+1]
		lods[errors[i]]=indices.slice(start,end)
		start=end
	if start!=indices.size():return null
	arrays[Mesh.ARRAY_INDEX]=indices.slice(0,counts[0])
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
	result.set_meta("indices",counts)
	print("DATA ",prefix.get_file()," levels ",levels," indices ",counts," vertices ",result.surface_get_array_len(0)," ",result.get_aabb())
	return result
