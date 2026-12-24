extends SceneTree

const MODELS := "res://.build-tools/graphics/models/MastArm"
const OUT := "res://assets/detail/mast_arm.res"

func part(tool: SurfaceTool, level: int, glass: bool) -> int:
	var data := FileAccess.get_file_as_bytes(MODELS + str(level) + ".tri").to_float32_array()
	assert(data.size() > 60 and data.size() % 60 == 0)
	var count := 0
	for i in range(0, data.size(), 20):
		var role := roundi(data[i+9])
		var lens := role in [8,9,10]
		if glass != lens:continue
		var v := Vector3(data[i],data[i+1],data[i+2])
		var n := Vector3(data[i+3],data[i+4],data[i+5])
		assert(v.is_finite() and n.length_squared() > .98)
		var which := 0
		var uv := Vector2.ZERO
		if glass:
			if absf(n.z) < .999 or absf(v.z) < .15299:continue
			which = 1 if role == 10 else 2 if role == 8 else 3
			var c := Vector2(-3.17 if v.z > 0. else -6.27, 5.26 + (which-2)*.371)
			uv = (Vector2(v.x,v.y)-c)/.296 + Vector2.ONE*.5
			assert(n.z*v.z > .15 and uv.distance_to(Vector2(.5,.5)) < .501)
		tool.set_color(Color(data[i+6],data[i+7],data[i+8]))
		tool.set_uv(uv)
		tool.set_uv2(Vector2(which,1.))
		tool.set_normal(n.normalized())
		tool.add_vertex(v)
		count += 1
	return count

func _initialize() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near := part(st,2,false)
	var far := part(st,0,false)
	st.index()
	var a := st.commit_to_arrays()
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	assert(far < near*.14 and indices.size() == near+far)
	a[Mesh.ARRAY_INDEX] = indices.slice(0,near)
	var mesh := ArrayMesh.new()
	mesh.resource_name = "MastArm"
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.024:indices.slice(near)})
	var lamps := SurfaceTool.new()
	lamps.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lit := part(lamps,2,true)
	assert(lit == 6*22*3)
	lamps.index()
	mesh.set_meta("optics", lamps.commit())
	if ResourceSaver.save(mesh,OUT,ResourceSaver.FLAG_COMPRESS) != OK:
		quit(1)
		return
	print("PASS span ",near/3," + ",far/3," + ",lit/3," ",mesh.get_aabb())
	quit()
