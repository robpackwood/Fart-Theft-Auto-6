extends SceneTree

const SRC:="res://.build-tools/graphics/sidespray/jet."
const OUT:="res://assets/detail/tyre_fan.res"

func _initialize()->void:
	var scope:=FileAccess.get_file_as_bytes(SRC+"f32").to_float32_array()
	var faces:=FileAccess.get_file_as_bytes(SRC+"i32").to_int32_array()
	assert(scope.size()==500*7 and faces.size()==390*3)
	var initial:=PackedVector3Array()
	var offsets:=PackedVector2Array()
	var classes:=PackedVector2Array()
	for i in range(0,scope.size(),7):
		initial.append(Vector3(scope[i],scope[i+1],scope[i+2]))
		offsets.append(Vector2(scope[i+3],scope[i+4]))
		classes.append(Vector2(scope[i+5],scope[i+6]))
		assert(initial[-1].is_finite() and initial[-1].length()<14.)
	for i in range(0,faces.size(),3):
		for j in [1,2]:assert(classes[faces[i]].x==classes[faces[i+j]].x)
	var fields:=[]
	fields.resize(Mesh.ARRAY_MAX)
	fields[Mesh.ARRAY_VERTEX]=initial
	fields[Mesh.ARRAY_TEX_UV]=offsets
	fields[Mesh.ARRAY_TEX_UV2]=classes
	fields[Mesh.ARRAY_INDEX]=faces
	var packet:=ArrayMesh.new()
	packet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,fields)
	packet.custom_aabb=AABB(Vector3(-3.9,-.2,-2.5),Vector3(7.8,1.82,6.4))
	if ResourceSaver.save(packet,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	var copy:=ResourceLoader.load(OUT,"",ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
	assert(copy.surface_get_array_len(0)==500 and copy.surface_get_array_index_len(0)==1170)
	print("PASS sidespray, ",copy.surface_get_array_len(0)," launch vertices")
	quit()
