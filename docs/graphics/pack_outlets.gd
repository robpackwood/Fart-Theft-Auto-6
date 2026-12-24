extends SceneTree

const Routes:=preload("res://scripts/exhaust_routes.gd")
const PATH:="res://.build-tools/graphics/models/Outlets"
const DEST:="res://assets/detail/outlets.res"

func fit(st:SurfaceTool,id:int,data:PackedFloat32Array)->int:
	var count:=0
	for location:Vector3 in Routes.OUTLETS[id]:
		for i in range(0,data.size(),20):
			var shift:int=roundi(data[i]/.45)
			if shift!=Routes.JIG[id]:continue
			var local:=Vector3(data[i]-shift*.45,data[i+1],data[i+2])
			var n:=Vector3(data[i+3],data[i+4],data[i+5])
			assert(local.is_finite() and local.z<=.001 and local.z>-.34)
			assert(n.length_squared()>.98 and local.y>-.11)
			st.set_normal(n)
			st.set_color(Color(data[i+6],data[i+7],data[i+8]))
			st.set_uv(Vector2(data[i+9],local.z))
			st.add_vertex(location+local)
			count+=1
	assert(count%3==0 and count>80)
	return count

func _initialize()->void:
	var rack:=Resource.new()
	var detailed:=FileAccess.get_file_as_bytes(PATH+"2.tri").to_float32_array()
	var simple:=FileAccess.get_file_as_bytes(PATH+"0.tri").to_float32_array()
	for id in Routes.OUTLETS.size():
		if Routes.OUTLETS[id].is_empty():continue
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var high:=fit(st,id,detailed)
		var low:=fit(st,id,simple)
		st.index()
		var arrays:=st.commit_to_arrays()
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		assert(indices.size()==high+low and low<high*.27 and high<37000)
		arrays[Mesh.ARRAY_INDEX]=indices.slice(0,high)
		var mesh:=ArrayMesh.new()
		mesh.resource_name="Bank%d"%id
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.0067:indices.slice(high)})
		rack.set_meta(mesh.resource_name,mesh)
		print(id," ",high/3," / ",low/3)
	if ResourceSaver.save(rack,DEST,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	print("PASS sleeve bank ",rack.get_meta_list().size())
	quit()
