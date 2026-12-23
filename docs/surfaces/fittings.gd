extends SceneTree

# Compile all parts to one reusable library. UV.x is the interior finish
# ID, UV.y selects a palette role, vertex paint carries baked occlusion.
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var shelf:="ducks" if "--ducks" in args else "deli" if "--deli" in args else "fittings"
	var f:=FileAccess.open("res://.build-tools/surfaces/"+shelf+".mesh",FileAccess.READ)
	var library:=ArrayMesh.new()
	for item in f.get_32():
		var label:=f.get_buffer(16).get_string_from_ascii()
		var count:=f.get_32()
		var faces:=f.get_32()
		var v:=PackedVector3Array()
		var n:=PackedVector3Array()
		var c:=PackedColorArray()
		var t:=PackedVector2Array()
		for i in count:
			v.append(Vector3(f.get_float(),f.get_float(),f.get_float()))
			n.append(Vector3(f.get_float(),f.get_float(),f.get_float()))
			c.append(Color8(f.get_8(),f.get_8(),f.get_8()))
			t.append(Vector2(f.get_8(),f.get_8()))
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=v
		data[Mesh.ARRAY_NORMAL]=n
		data[Mesh.ARRAY_COLOR]=c
		data[Mesh.ARRAY_TEX_UV]=t
		data[Mesh.ARRAY_INDEX]=f.get_buffer(faces*12).to_int32_array()
		library.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		library.surface_set_name(item,label)
		print(label," ",library.surface_get_array_len(item)," ",library.get_aabb())
	if f.get_position()!=f.get_length():
		quit(1)
		return
	quit(ResourceSaver.save(library,"res://assets/interiors/"+shelf+".res",ResourceSaver.FLAG_COMPRESS))
