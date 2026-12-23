extends SceneTree
# Pack paired camera passes. Store the display colors in one array so
# window edges cannot pull neighboring offices into the lower mip levels.
const SOURCE := "res://.build-tools/graphics/skyline/%02d-%d.png"
const OUTPUT := "res://assets/interiors/night_floors.res"

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Use a live renderer to generate the array")
		quit(1)
		return
	var images: Array[Image] = []
	for room in 8:
		for plane in 2:
			var path := SOURCE % [room, plane]
			var img := Image.load_from_file(path)
			if not img or img.get_size() != Vector2i(768, 384):
				push_error("Missing Cycles pass " + path)
				quit(1)
				return
			img.convert(Image.FORMAT_RGBA8)
			if plane == 1:
				# Filtering the desk cutout in premultiplied space keeps
				# fine silhouettes from acquiring dark fringes down the street.
				img.premultiply_alpha()
			img.generate_mipmaps()
			images.append(img)
	var floors := Texture2DArray.new()
	var result := floors.create_from_images(images)
	if result == OK:
		result = ResourceSaver.save(floors, OUTPUT, ResourceSaver.FLAG_COMPRESS)
	if result == OK:
		var check := ResourceLoader.load(OUTPUT, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
		if not check or check.get_layers() != images.size() or not check.has_mipmaps():
			push_error("The night floor array failed to round-trip")
			quit(1)
			return
		for i in images.size():
			var frame := check.get_layer_data(i)
			frame.resize(1, 1, Image.INTERPOLATE_LANCZOS)
			var alpha := frame.get_pixel(0, 0).a
			if (i % 2 == 0 and alpha < .99) or (i % 2 != 0 and (alpha < .03 or alpha > .85)):
				push_error("Check visibility on layer %d (alpha %.3f)" % [i, alpha])
				quit(1)
				return
	print("Tower rooms ", floors.get_layers(), " layers ", error_string(result))
	quit(result)
