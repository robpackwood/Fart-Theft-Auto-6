extends SceneTree

const SIZE:=40
const FRAMES:=24
const HOME:="res://.build-tools/graphics/breath/"
const DEST:="res://assets/detail/breath.res"

func _initialize()->void:
	var field:=FileAccess.get_file_as_bytes(HOME+"pulse.r8")
	var extent:=FileAccess.get_file_as_bytes(HOME+"bounds.f32").to_float32_array()
	assert(field.size()==SIZE*SIZE*SIZE*FRAMES and extent.size()==4*FRAMES)
	var poses:=PackedVector4Array()
	for i in FRAMES:
		var sample:=Vector4(extent[i*4],extent[i*4+1],extent[i*4+2],extent[i*4+3])
		assert(sample.is_finite() and sample.w>.2 and sample.w<.7 and sample.z>.0)
		poses.append(sample)
	var planes:Array[Image]=[]
	for i in FRAMES*SIZE:
		var start:=i*SIZE*SIZE
		var layer:=Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_R8,field.slice(start,start+SIZE*SIZE))
		planes.append(layer)
	var block:=ImageTexture3D.new()
	var err:=block.create(Image.FORMAT_R8,SIZE,SIZE,FRAMES*SIZE,false,planes)
	if err!=OK:
		push_error(error_string(err))
		quit(1)
		return
	block.set_meta("envelope",poses)
	if ResourceSaver.save(block,DEST,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	var baked:=ResourceLoader.load(DEST,"",ResourceLoader.CACHE_MODE_IGNORE) as Texture3D
	if not baked or baked.get_width()!=SIZE or baked.get_depth()!=FRAMES*SIZE or baked.get_meta("envelope")!=poses:
		push_error("Unexpected smoke format")
		quit(1)
		return
	var copy:=baked.get_data()
	if copy.size()!=planes.size():
		push_error("Missing plume slices")
		quit(1)
		return
	for i in copy.size():assert(copy[i].get_data()==planes[i].get_data())
	print("PASS plume ",copy.size()," slices on ",RenderingServer.get_current_rendering_method())
	quit()
