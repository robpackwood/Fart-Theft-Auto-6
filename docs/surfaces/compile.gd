extends SceneTree

# Data textures have no colour transform. Preserve small features with
# linear mipmaps when viewed from across the street or in a moving car.
func _initialize() -> void:
	var details := "--detail" in OS.get_cmdline_user_args()
	var source := "res://.build-tools/detail/tiles/" if details else "res://.build-tools/surfaces/"
	for name in OS.get_cmdline_user_args():
		if name == "--detail": continue
		var bytes := FileAccess.get_file_as_bytes(source+name+".rgb")
		var size := roundi(sqrt(bytes.size()/3.))
		if size < 64 or bytes.size()!=size*size*3:
			push_error("Invalid surface "+name)
			quit(1)
			return
		var image := Image.create_from_data(size,size,false,Image.FORMAT_RGB8,bytes)
		image.convert(Image.FORMAT_RGBA8)
		image.generate_mipmaps()
		var dir := "res://assets/portraits/" if name=="complexion_field" else "res://assets/materials/"
		if details: dir = "res://assets/detail/"
		var status := ResourceSaver.save(ImageTexture.create_from_image(image),dir+name+".res",ResourceSaver.FLAG_COMPRESS)
		print(name," ",size," px ",error_string(status))
		if status!=OK:
			quit(status)
			return
	quit()
