extends SceneTree
const Tailor:=preload("res://scripts/citizen_tailor.gd")
const BASE:=preload("res://scripts/performer.gd").RESIDENTS
const DIR:="res://.build-tools/graphics/locals/"

func _initialize()->void:
	var file:=Resource.new()
	for form in 10:
		var key:="Form%d"%form
		var data:=FileAccess.get_file_as_bytes(DIR+key+".bib").to_float32_array()
		var tri:=FileAccess.get_file_as_bytes(DIR+key+".seams").to_int32_array()
		assert(data.size()>0 and tri.size()>0 and data.size()%9==0)
		var skin:Skin=BASE[int(form>=5)].get_meta("armature")
		var fit:=Tailor.new()
		for i in skin.get_bind_count():fit.bindings[skin.get_bind_name(i)]=i
		var warp:=PackedFloat32Array()
		var uv:=PackedVector2Array()
		var detail:=PackedVector2Array()
		for i in range(0,data.size(),9):
			var p:=Vector3(data[i],data[i+1],data[i+2])
			var n:=Vector3(data[i+3],data[i+4],data[i+5])
			assert(p.is_finite() and absf(n.length()-1.)<.001)
			fit.cloth.positions.append(p)
			fit.cloth.normals.append(n)
			fit.cloth.styles.append(Vector2(Tailor.TOP,0.))
			warp.append_array(PackedFloat32Array([p.x,p.y,p.z,0.]))
			uv.append(Vector2(data[i+6],data[i+7]))
			detail.append(Vector2(data[i+8],.0))
		fit._bind(Tailor.Joint.BODY)
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		var points:=fit.cloth.positions
		for i in points.size():points[i]/=22.
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=fit.cloth.normals
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_TEX_UV2]=detail
		arrays[Mesh.ARRAY_INDEX]=tri
		arrays[Mesh.ARRAY_CUSTOM0]=warp
		arrays[Mesh.ARRAY_BONES]=fit.bones
		arrays[Mesh.ARRAY_WEIGHTS]=fit.weights
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		file.set_meta(key,mesh)
	var saved:=ResourceSaver.save(file,"res://assets/detail/line_cooks.res",ResourceSaver.FLAG_COMPRESS)
	if saved==OK:print("PASS kitchen aprons")
	quit(saved)
