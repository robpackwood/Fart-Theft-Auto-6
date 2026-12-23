extends SceneTree

const DIR:="res://.build-tools/overnight/curtains/"

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		push_error("A live renderer is needed to store the eight window layers.")
		quit(1)
		return
	var shades:Array[Image]=[]
	for i in 8:
		var image:=Image.load_from_file(DIR+"shade%d.png"%i)
		if not image or image.get_size()!=Vector2i(768,512) or image.get_used_rect().size.x<720:
			push_error("Incorrect window size "+str(i))
			quit(1)
			return
		image.convert(Image.FORMAT_RGBA8)
		if image.get_pixel(382,436).a>.01 or image.detect_alpha()==Image.ALPHA_NONE:
			push_error("Window is covered "+str(i))
			quit(1)
			return
		image.fix_alpha_edges()
		image.generate_mipmaps()
		shades.append(image)
	var texture:=Texture2DArray.new()
	var result:=texture.create_from_images(shades)
	if result==OK:
		result=ResourceSaver.save(texture,"res://assets/detail/drapery.res",ResourceSaver.FLAG_COMPRESS)
	if result==OK:
		var fresh:=ResourceLoader.load("res://assets/detail/drapery.res","",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
		if not fresh or fresh.get_layers()!=8:
			push_error("Missing window fabric layers")
			quit(1)
			return
		for i in shades.size():
			var copy:=fresh.get_layer_data(i)
			if not copy or not copy.has_mipmaps() or copy.get_data()!=shades[i].get_data():
				push_error("Window layer did not round-trip "+str(i))
				quit(1)
				return
		print("PASS four curtains and four office blinds")
	quit(result)
