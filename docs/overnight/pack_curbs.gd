extends SceneTree
const FOLDER:="res://.build-tools/overnight/curbs/"
const TARGET:="res://assets/detail/curbs.res"

func shape(key:String) -> ArrayMesh:
	var data:=FileAccess.get_file_as_bytes(FOLDER+key+".tri").to_float32_array()
	if data.is_empty() or data.size()%27!=0:return null
	# Pavement uses the original unit-size coordinate system to keep the
	# slab, joint and facade projections identical on all districts.
	var dims:=Vector3(14.,.15,14.) if key=="pavement" else Vector3.ONE
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,data.size(),9):
		var v:=Vector3(data[i],data[i+1],data[i+2])/dims
		var n:=(Vector3(data[i+3],data[i+4],data[i+5])*dims).normalized()
		var t:=(Vector3.FORWARD if absf(n.x)>.71 else Vector3.RIGHT).slide(n).normalized()
		tool.set_color(Color(data[i+6],data[i+7],data[i+8]))
		tool.set_normal(n)
		tool.set_tangent(Plane(t,1.))
		tool.add_vertex(v)
	tool.index()
	var model:=tool.commit()
	model.resource_name=key
	return model

func _initialize()->void:
	var library:=Resource.new()
	for key:String in ["pavement","divider","wheel_stop"]:
		var piece:=shape(key)
		if not piece:
			quit(1)
			return
		library.set_meta(key,piece)
		print("DATA ",key," ",piece.get_aabb())
	var code:=ResourceSaver.save(library,TARGET,ResourceSaver.FLAG_COMPRESS)
	if code==0:print("PASS curbs")
	quit(code)
