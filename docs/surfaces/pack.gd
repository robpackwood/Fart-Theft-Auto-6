extends SceneTree

# Pack related bakes into adjacent texture layers. The room material has
# a strict sampler budget on integrated OpenGL and on the Mac.
func _initialize()->void:
	var group:=OS.get_cmdline_user_args()
	if group.size()<3 or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var stack:=Texture2DArray.new()
	var layers:Array[Image]=[]
	for i in range(1,group.size()):
		var bytes:=FileAccess.get_file_as_bytes("res://.build-tools/surfaces/"+group[i]+".rgb")
		var size:=roundi(sqrt(bytes.size()/3.))
		if size<64 or bytes.size()!=size*size*3:
			push_error("Invalid surface "+group[i])
			quit(1)
			return
		var image:=Image.create_from_data(size,size,false,Image.FORMAT_RGB8,bytes)
		image.convert(Image.FORMAT_RGBA8)
		image.generate_mipmaps()
		layers.append(image)
	var status:=stack.create_from_images(layers)
	if status==OK:
		status=ResourceSaver.save(stack,"res://assets/materials/"+group[0]+".res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:
		var copy:=ResourceLoader.load("res://assets/materials/"+group[0]+".res","",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
		if not copy or copy.get_layers()!=layers.size():status=ERR_INVALID_DATA
		else:
			for i in layers.size():
				if copy.get_layer_data(i).get_data()!=layers[i].get_data():status=ERR_INVALID_DATA
	print(group[0]," • ",stack.get_width()," pixels, ",stack.get_layers()," layers • ",error_string(status))
	quit(0 if status==OK else 1)
