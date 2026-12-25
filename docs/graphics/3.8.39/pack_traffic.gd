extends SceneTree

func _initialize()->void:
	var fleet:="hulls" if "--hulls" in OS.get_cmdline_user_args() else "traffic"
	var size:=Vector3i(384,88,60) if fleet=="hulls" else Vector3i(144,180,96)
	var destination:="res://assets/detail/"+fleet+"_volume.res"
	var field:=FileAccess.get_file_as_bytes("res://.build-tools/graphics/models/"+fleet+".volume")
	var stride:=size.x*size.y*4
	assert(field.size()==stride*size.z)
	var planes:Array[Image]=[]
	for i in size.z:
		planes.append(Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,field.slice(i*stride,(i+1)*stride)))
	var block:=ImageTexture3D.new()
	if block.create(Image.FORMAT_RGBA8,size.x,size.y,size.z,false,planes)!=OK or ResourceSaver.save(block,destination,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	var baked:=ResourceLoader.load(destination,"",ResourceLoader.CACHE_MODE_IGNORE) as Texture3D
	if not baked or baked.get_width()!=size.x or baked.get_height()!=size.y or baked.get_depth()!=size.z:
		quit(1)
		return
	var copy:=baked.get_data()
	assert(copy.size()==planes.size())
	for i in copy.size():assert(copy[i].get_data()==planes[i].get_data())
	print("PASS field import ",copy.size()," vehicle slices on ",RenderingServer.get_current_rendering_method())
	quit()
