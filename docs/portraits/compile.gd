extends SceneTree

const RAW := "res://.build-tools/portraits/"
const OUT := "res://assets/portraits/"

func bake_tex(label: String, path: String, head_only := false) -> void:
	var src := Image.load_from_file(path if path.begins_with("res://") else RAW+path)
	if head_only:
		assert(src.get_width()==2048 && src.get_height()==2048)
		var atlas := Image.create(768,2048,false,src.get_format())
		atlas.blit_rect(src, Rect2i(1280,346,768,1702), Vector2i(0,346))
		atlas.blit_rect(src, Rect2i(525,25,490,188), Vector2i(13,25))
		atlas.blit_rect(src, Rect2i(12,727,320,223), Vector2i(460,87))
		src=atlas
	else:
		if src.detect_alpha()!=Image.ALPHA_NONE:
			src.fix_alpha_edges()
	src.generate_mipmaps()
	var result:=ResourceSaver.save(ImageTexture.create_from_image(src),OUT+label+".res",ResourceSaver.FLAG_COMPRESS)
	assert(result==OK)
	print("Atlas ",label," ",src.get_size()," ",src.get_format())

func bake_fields():
	# Filter fine hair at bake time. A single pair of shared 1K textures
	# serves every distance, including the detailed close-up materials.
	for name in ["epidermis","fibers"]:
		var size:=2048 if name=="fibers" else 1024
		var bytes:=FileAccess.get_file_as_bytes(RAW+name+".bin")
		assert(bytes.size()==size*size*4)
		var field:=Image.create_from_data(size,size,false,Image.FORMAT_RGBA8,bytes)
		if size>1024:field.resize(1024,1024,Image.INTERPOLATE_BILINEAR)
		field.generate_mipmaps()
		var result:=ResourceSaver.save(ImageTexture.create_from_image(field), OUT+name+".res", ResourceSaver.FLAG_COMPRESS)
		assert(result==OK)

func _initialize():
	DirAccess.make_dir_recursive_absolute(OUT)
	if "fields" in OS.get_cmdline_user_args():
		bake_fields()
		quit()
		return
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RAW+"data.json"))
	if "likeness" in OS.get_cmdline_user_args():
		bake_tex("players_front", "res://docs/portraits/players-front.png")
		for actor in ["finger","singer"]:
			var preset:Dictionary=data.cast.lead if actor=="finger" else data.cast.singer
			build(actor,preset,true)
			build(actor+"_groom",preset,false)
		quit()
		return
	if "sweep" in OS.get_cmdline_user_args():
		build("finger",data.cast.lead,true)
		build("finger_groom",data.cast.lead,false)
		build("singer_groom",data.cast.singer,false)
		quit()
		return
	if "style" in OS.get_cmdline_user_args():
		build("singer",data.cast.singer,true)
		build("singer_groom",data.cast.singer,false)
		quit()
		return
	if "sculpt" in OS.get_cmdline_user_args():
		for actor in data.cast.keys()+["finger"]:
			var preset:Dictionary=data.cast.lead if actor=="finger" else data.cast[actor]
			build(actor,preset,true)
			if FileAccess.file_exists(RAW+"sculpt/"+actor+"_groom.vertices"):
				build(actor+"_groom",preset,false)
		quit()
		return
	if not "mesh" in OS.get_cmdline_user_args():
		bake_tex("sunwarm", "skins/mindfront_aksel_skin/Aksel_Skin_diffuse.png", true)
		bake_tex("mature", "skins/mindfront_skin_male_african_middleage/skin_male_african_middleage.png",true)
		for slot in ["NRM","SPEC"]:
			bake_tex("sunwarm_"+slot, "skins/mindfront_aksel_skin/Aksel_Skin_"+slot+".png",true)
			bake_tex("mature_"+slot, "skins/mindfront_skin_male_african_middleage/skin_male_african_middleage_"+slot+".png",true)
		for label in data.skins:
			bake_tex(label, data.skins[label], true)
		bake_tex("irises", "eyes/materials/brown_eye.png")
		bake_tex("enamel", "teeth/teeth_base/teeth.png")
		bake_fields()
	if "haircuts" in OS.get_cmdline_user_args():
		var coils:=Image.create_from_data(512,512,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes(RAW+"ringlets.bin"))
		coils.generate_mipmaps()
		var ok:=ResourceSaver.save(ImageTexture.create_from_image(coils),OUT+"ringlets.res",ResourceSaver.FLAG_COMPRESS)
		assert(ok==OK)
	for actor in data.cast:
		for suffix in ["","_groom"]:
			build(actor+suffix,data.cast[actor],suffix=="")
	quit()

# The Finger's part was added after the head, brow and groom exports.
# Only that contiguous marked suffix may be regenerated on a later bake.
static func before_part(actor:String,old:Array)->int:
	var tags:PackedVector2Array=old[Mesh.ARRAY_TEX_UV2]
	var amount:=tags.size()
	if actor in ["finger","finger_groom"]:
		var motion:PackedFloat32Array=old[Mesh.ARRAY_CUSTOM0]
		var group:=3. if actor=="finger" else 9.
		while amount>0 and tags[amount-1].x==group and motion[amount*4-1]==.9375:
			amount-=1
	return amount

func build(label:String,preset:Dictionary,lods:bool, fitted_dir:=""):
	var source:=RAW+"performance/" if lods and "performance" in OS.get_cmdline_user_args() else RAW
	if "haircuts" in OS.get_cmdline_user_args() and FileAccess.file_exists(RAW+"haircuts/"+label+".vertices"):
		source=RAW+"haircuts/"
	if "detail" in OS.get_cmdline_user_args() and lods:
		source=RAW+"detail/"
	if "sculpt" in OS.get_cmdline_user_args():
		source=RAW+"sculpt/"
	if "style" in OS.get_cmdline_user_args():source=RAW+"style/"
	if "sweep" in OS.get_cmdline_user_args():source=RAW+"sweep/"
	if "likeness" in OS.get_cmdline_user_args():source=RAW+"likeness/"
	if not fitted_dir.is_empty(): source=fitted_dir
	var attributes:=FileAccess.get_file_as_bytes(source+label+".vertices").to_float32_array()
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var layout:=PackedVector2Array()
	for i in range(0,attributes.size(),10):
		vertices.push_back(Vector3(attributes[i],attributes[i+1],attributes[i+2]))
		normals.push_back(Vector3(attributes[i+3],attributes[i+4],attributes[i+5]))
		uv.push_back(Vector2(attributes[i+6],attributes[i+7]))
		layout.push_back(Vector2(attributes[i+8],attributes[i+9]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=layout
	if lods and ("likeness" in OS.get_cmdline_user_args() or (not fitted_dir.is_empty() and FileAccess.file_exists(source+label+".projection"))):
		# The four custom channels already carry the animated normals,
		# expression offsets and skin transport. Store two UVs in RGBA8.
		var coords:=FileAccess.get_file_as_bytes(source+label+".projection").to_float32_array()
		assert(coords.size()==vertices.size()*4)
		var colors:=PackedColorArray()
		for i in range(0,coords.size(),4):
			colors.push_back(Color(coords[i],coords[i+1],coords[i+2],coords[i+3]))
		arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=FileAccess.get_file_as_bytes(source+label+".elements").to_int32_array()
	var levels := {}
	if lods:
		var builder:=ImporterMesh.new()
		builder.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays)
		builder.generate_lods(60.0, 25.0, [])
		for i in builder.get_surface_lod_count(0):
			levels[builder.get_surface_lod_size(0,i)] = builder.get_surface_lod_indices(0,i)
	# Blend data shares the exact vertex order of the indexed surface.
	var flags := 0
	for slot in (4 if lods and FileAccess.file_exists(source+label+".channel3") else 3):
		var packed:=FileAccess.get_file_as_bytes(source+label+".channel"+str(slot)).to_float32_array()
		arrays[Mesh.ARRAY_CUSTOM0+slot] = packed
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT+slot*Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],levels,flags)
	mesh.set_meta("skin",preset.skin)
	mesh.set_meta("hair",preset.hair)
	var status:=ResourceSaver.save(mesh, OUT+label+".res",ResourceSaver.FLAG_COMPRESS)
	assert(status==OK)
	print(label, " ", mesh.get_aabb(), " lods ",levels.size())
