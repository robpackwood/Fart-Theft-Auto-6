extends SceneTree

const INPUT:="res://.build-tools/graphics/models/"
const OUT:="res://assets/detail/vendor_aprons.res"
const Performer:=preload("res://scripts/performer.gd")
const Portrait:=preload("res://scripts/portrait.gd")

var unit:=1.
var bone:={}

# Match the shirt's spine, chest, shoulder and hip blends. The hanging
# panel shares the thigh's movement across a wide, continuous centre seam.
func bind(st:SurfaceTool,p:Vector3)->void:
	var a:int=bone.Hips
	var b:int=bone.Spine
	var u:=smoothstep(.88,1.,p.y)
	if p.y<.963:
		var left:=smoothstep(-.089,.089,p.x)
		var flex:=.73*(1.-smoothstep(.72,.963,p.y))*smoothstep(.0,.09,p.z)*(1.-u)
		st.set_bones(PackedInt32Array([a,b,bone.LeftUpLeg,bone.RightUpLeg]))
		st.set_weights(PackedFloat32Array([1.-u-flex,u,flex*left,flex*(1.-left)]))
		return
	if p.y>=1.27:
		a=bone.Spine2
		b=bone.LeftShoulder if p.x>0. else bone.RightShoulder
		u=smoothstep(.072,.19,absf(p.x))*smoothstep(1.27,1.38,p.y)
	elif p.y>=1.134:
		a=bone.Spine1
		b=bone.Spine2
		u=smoothstep(1.134,1.27,p.y)
	elif p.y>=1.:
		a=bone.Spine
		b=bone.Spine1
		u=smoothstep(1.,1.134,p.y)
	st.set_bones(PackedInt32Array([a,b,0,0]))
	st.set_weights(PackedFloat32Array([1.-u,u,.0,.0]))

func part(st:SurfaceTool,name:String)->int:
	var stream:=FileAccess.get_file_as_bytes(INPUT+name+".tri").to_float32_array()
	assert(stream.size()>60 and stream.size()%60==0)
	for i in range(0,stream.size(),20):
		var v:=Vector3(stream[i],stream[i+1],stream[i+2])
		var n:=Vector3(stream[i+3],stream[i+4],stream[i+5])
		assert(v.is_finite() and absf(v.x)<.28 and absf(v.z)<.25 and v.y>.63 and v.y<1.47)
		assert(n.length_squared()>.98)
		bind(st,v)
		st.set_color(Color(stream[i+6],stream[i+7],stream[i+8]))
		st.set_uv(Vector2(v.x+v.z*.34,v.y))
		st.set_uv2(Vector2(stream[i+9],v.z))
		st.set_normal(Vector3(n.z,n.y,-n.x).normalized())
		st.add_vertex(Vector3(v.z,v.y,-v.x)/unit)
	@warning_ignore("integer_division")
	return stream.size()/20

func assemble(id:int,shape:int,fit:int)->ArrayMesh:
	var key:String=Portrait.CAST[id%Portrait.CAST.size()]
	var head:ArrayMesh=load(Portrait.ART+key+".res")
	var skin:Skin=Performer.RESIDENTS[fit].get_meta("armature")
	var atlas:String=head.get_meta("skin")
	assert(atlas.ends_with("_female")==bool(fit))
	@warning_ignore("integer_division")
	assert(posmod(id*3+id/7,5)-2==shape)
	bone.clear()
	for i in skin.get_bind_count():bone[skin.get_bind_name(i)]=i
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var label:="Bib%d"%id
	var near:=part(st,label+"1")
	var far:=part(st,label+"0")
	st.index()
	var arrays:=st.commit_to_arrays()
	var index:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	assert(index.size()==near+far and far<near*.12 and near<15000)
	arrays[Mesh.ARRAY_INDEX]=index.slice(0,near)
	var mesh:=ArrayMesh.new()
	mesh.resource_name=label
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.007/unit:index.slice(near)})
	mesh.set_meta("fit",Vector2i(shape,fit))
	return mesh

func _initialize()->void:
	var source:=preload("res://assets/pedestrian.glb").instantiate()
	var model:MeshInstance3D=source.find_children("*","MeshInstance3D",true,false)[0]
	unit=1.76/model.mesh.get_aabb().size.y
	source.free()
	var patterns:Array=JSON.parse_string(FileAccess.get_file_as_string(INPUT+"Apron.json"))
	var library:=Resource.new()
	var variants:=PackedInt32Array()
	for pattern in patterns:
		var id:=int(pattern[0])
		var mesh:=assemble(id,int(pattern[1]),int(pattern[2]))
		if mesh==null or variants.has(id):
			quit(1)
			return
		variants.append(id)
		library.set_meta(mesh.resource_name,mesh)
	library.set_meta("staff",variants)
	if variants.size()!=6 or ResourceSaver.save(library,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	print("PASS apron fits ",variants)
	quit()
