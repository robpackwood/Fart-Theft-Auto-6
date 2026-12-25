extends SceneTree

# Extract the seated rig and the unexpressed portrait in one coordinate
# system. Blender reduces the crew behind the bridge glazing separately.
const Riders:=preload("res://scripts/rider_clothes.gd")
const Portrait:=preload("res://scripts/portrait.gd")
const MODELS:="res://.build-tools/graphics/models/"

func form(key:String,outfit:int,coat:Color)->void:
	var head:ArrayMesh=load(Portrait.ART+key+".res")
	var skin:String=head.get_meta("skin")
	var tone:=Color(Portrait.SKIN[skin])
	var texture:Texture2D=load(Portrait.ART+skin+".res")
	var skin_map:=texture.get_image()
	if skin_map.is_compressed():assert(skin_map.decompress()==OK)
	var data:=PackedFloat32Array()
	var file:=FileAccess.open(MODELS+key+".crew",FileAccess.WRITE)
	var body:=Riders.new().seated(true,outfit)
	for mesh:ArrayMesh in [body,head]:
		var a:=mesh.surface_get_arrays(0)
		var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		file.store_32(vertices.size())
		file.store_32(indices.size())
		data.clear()
		for i in vertices.size():
			var point:=vertices[i]
			var dye:=coat
			var uv:Vector2=a[Mesh.ARRAY_TEX_UV][i]
			if mesh==body:
				point=Vector3(-point.z,point.y,point.x)
				var kind:=roundi(uv.x)
				if kind in [Riders.SKIN,Riders.PALM]:dye=tone
				elif kind==Riders.THIGH:dye=Color("222d44")
				elif kind in [Riders.METAL,24]:dye=Color("ddbf75")
				elif kind in [20,23]:dye=Color("d4e4e9")
				elif kind in [21,26]:dye=coat*.6
			else:
				point=Vector3(point.z+.036,point.y+.006,-point.x)
				var part:=roundi(a[Mesh.ARRAY_TEX_UV2][i].x)
				dye=Color("2b2020")
				if part==0:
					var texel:=Vector2i(uv*Vector2(skin_map.get_size()))
					dye=skin_map.get_pixelv(texel.clamp(Vector2i.ZERO,skin_map.get_size()-Vector2i.ONE))
					dye=dye.lerp(tone,.287)
				if part==1:dye=Color("675046")
			data.append_array([point.x,point.y,point.z,dye.r,dye.g,dye.b])
		file.store_buffer(data.to_byte_array())
		file.store_buffer(indices.to_byte_array())
		print(key," ",vertices.size()," ",indices.size()/3," ",skin)
	file.close()

func _initialize()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS))
	form("clerk",1,Color("2d465f"))
	form("driver",2,Color("955030"))
	print("PASS crew forms")
	quit()
