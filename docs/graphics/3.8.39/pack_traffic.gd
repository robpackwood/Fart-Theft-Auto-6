extends SceneTree

const WIDTH:=144
const HEIGHT:=180
const DEPTH:=96
const STRIDE:=WIDTH*HEIGHT*4
const DEST:="res://assets/detail/traffic_volume.res"

func _initialize()->void:
	var field:=FileAccess.get_file_as_bytes("res://.build-tools/graphics/models/traffic.volume")
	assert(field.size()==STRIDE*DEPTH)
	var planes:Array[Image]=[]
	for i in DEPTH:
		planes.append(Image.create_from_data(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8,field.slice(i*STRIDE,(i+1)*STRIDE)))
	var block:=ImageTexture3D.new()
	if block.create(Image.FORMAT_RGBA8,WIDTH,HEIGHT,DEPTH,false,planes)!=OK or ResourceSaver.save(block,DEST,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	var baked:=ResourceLoader.load(DEST,"",ResourceLoader.CACHE_MODE_IGNORE) as Texture3D
	if not baked or baked.get_width()!=WIDTH or baked.get_depth()!=DEPTH:
		quit(1)
		return
	var copy:=baked.get_data()
	assert(copy.size()==planes.size())
	for i in copy.size():assert(copy[i].get_data()==planes[i].get_data())
	print("PASS field import ",copy.size()," vehicle slices on ",RenderingServer.get_current_rendering_method())
	quit()
