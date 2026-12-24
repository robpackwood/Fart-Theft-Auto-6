extends SceneTree

# One color-independent profile per channel. The source is linear apart
# from the square-root packing, so do not use source_color to sample it.
func _initialize()->void:
	var bytes:=FileAccess.get_file_as_bytes("res://.build-tools/graphics/photometry/lowbeam.rgb")
	if bytes.size()!=768*384*3:
		push_error("Run photometry.py first")
		quit(1)
		return
	var image:=Image.create_from_data(768,384,false,Image.FORMAT_RGB8,bytes)
	for i in 3:
		var peak:float=image.get_pixel(384,211)[i]
		var glare:float=image.get_pixel(253,191)[i]
		var edge:float=image.get_pixel(516,191)[i]
		if peak<.71 or glare>=edge or image.get_pixel(384,142)[i]>.09:
			push_error("Incorrect lamp aiming on channel "+str(i))
			quit(1)
			return
	image.generate_mipmaps()
	var texture:=ImageTexture.create_from_image(image)
	texture.resource_name="Dipped beams"
	var dest:="res://assets/detail/lowbeam.res"
	if ResourceSaver.save(texture,dest,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	print("PASS low beams")
	quit()
