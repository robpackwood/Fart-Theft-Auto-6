extends SceneTree
# Convert the four Blender bind meshes and armatures to Godot-native resources.
const RAW := "res://.build-tools/performers/"
const OUT := "res://assets/performers/"

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for label in ["player_man","player_woman","resident_man","resident_woman"]:
		if "--residents" in OS.get_cmdline_user_args() and not label.begins_with("resident_"):continue
		if "--players" in OS.get_cmdline_user_args() and not label.begins_with("player_"):continue
		compile(label)
	print("PASS body meshes")
	quit()

func vector(a:Array, i:=0) -> Vector3:
	return Vector3(a[i],a[i+1],a[i+2])

func compile(label:String):
	var path:=RAW+label
	var v:=FileAccess.get_file_as_bytes(path+".verts").to_float32_array()
	var f:=FileAccess.get_file_as_bytes(path+".indices").to_int32_array()
	var joints:=FileAccess.get_file_as_bytes(path+".bones").to_int32_array()
	var weights:=FileAccess.get_file_as_bytes(path+".weights").to_float32_array()
	var layout:Array=JSON.parse_string(FileAccess.get_file_as_string(path+".rest"))
	var skin:=Skin.new()
	var parents:=PackedInt32Array()
	var names:=PackedStringArray()
	var player:=label.begins_with("player")
	for row in layout:
		var r:=Transform3D(Basis(vector(row[3]),vector(row[3],3),vector(row[3],6)).orthonormalized(),vector(row[2]))
		if not player:r.origin/=22.0001
		skin.add_named_bind(row[0],r.affine_inverse())
		parents.append(names.find(row[1]))
		names.append(row[0])
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var uv2:=PackedVector2Array()
	for i in range(0,v.size(),4):
		var p:=Vector3(v[i],v[i+1],v[i+2])
		points.append(p)
		uv.append(Vector2(80.,1.))
		uv2.append(Vector2(v[i+3],0.))
	if player:
		# Cut pieces are fitted in bind space by docs/graphics/3.8.39/denim.py.
		# Merge before simplification so this stays one skinned draw at every LOD.
		var prefix:="res://.build-tools/graphics/denim/"+label
		var cut:=FileAccess.get_file_as_bytes(prefix+".cut").to_float32_array()
		var seams:=FileAccess.get_file_as_bytes(prefix+".tri").to_int32_array()
		assert(cut.size()>0 && cut.size()%15==0 && seams.size()>0)
		var base:=points.size()
		for i in range(0,cut.size(),15):
			points.append(Vector3(cut[i],cut[i+1],cut[i+2]))
			uv.append(Vector2(cut[i+11],cut[i+12]))
			uv2.append(Vector2(cut[i+13],cut[i+14]))
			for j in 4:
				joints.append(int(cut[i+3+j]))
				weights.append(cut[i+7+j])
				v.append(cut[i+j] if j<3 else -.2)
		for i in seams:f.append(base+i)
	normals.resize(points.size())
	for i in range(0,f.size(),3):
		var a:=points[f[i]]
		var n:=(points[f[i+2]]-a).cross(points[f[i+1]]-a)
		for j in 3:normals[f[i+j]]+=n
	for i in normals.size():
		normals[i]=normals[i].normalized()
		if player and v[4*i+3]>.499:
			# Do not let the hidden, inward return cast a ring around
			# the wrist. Share the palm tangent at the attachment.
			var k:=smoothstep(.499,.52,v[4*i+3])
			var radial:=Vector3(0.,(points[i].y-1.318)*1.676,points[i].z).normalized()
			normals[i]=normals[i].lerp(radial,k).normalized()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=f
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=uv2
	arrays[Mesh.ARRAY_BONES]=joints
	arrays[Mesh.ARRAY_WEIGHTS]=weights
	var builder:=ImporterMesh.new()
	builder.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays)
	builder.generate_lods(60.,25.,[])
	var lods:={}
	var counts:=[]
	for i in builder.get_surface_lod_count(0):
		var indices:=builder.get_surface_lod_indices(0,i)
		lods[builder.get_surface_lod_size(0,i)]=indices
		counts.append(indices.size()/3)
	var mesh:=ArrayMesh.new()
	if player:
		arrays[Mesh.ARRAY_CUSTOM0]=v
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods,Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	else:
		# Crowd outfits merge the body with their own distance levels.
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.set_meta("street",builder.get_surface_lod_indices(0,1))
		mesh.set_meta("distant",builder.get_surface_lod_indices(0,3))
		for side in ["left","right"]:
			var seam:=FileAccess.get_file_as_bytes(path+"."+side).to_int32_array()
			assert(seam.size()>120 and seam.size()%3==0)
			mesh.set_meta(side+"_wrist",seam)
	mesh.set_meta("armature",skin)
	mesh.set_meta("parents",parents)
	mesh.resource_name=label
	var status:=ResourceSaver.save(mesh,OUT+label+".res",ResourceSaver.FLAG_COMPRESS)
	assert(status==OK)
	print(label," ",points.size()," verts, ",skin.get_bind_count()," bones, LOD triangles ",counts)
