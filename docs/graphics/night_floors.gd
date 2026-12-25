extends SceneTree
# Pack paired camera passes. Store the display colors in one array so
# window edges cannot pull neighboring offices into the lower mip levels.
const SOURCE := "res://.build-tools/graphics/skyline/%s%02d-%d.png"
const OUTPUT := "res://assets/interiors/night_floors.res"

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Use a live renderer to generate the array")
		quit(1)
		return
	var images: Array[Image] = []
	for room in 16:
		for plane in 2:
			var path := SOURCE % ["annex/" if room>=8 else "", room%8, plane]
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
	for person in 2:
		for sheet in 2:
			var page:=Image.create(768,384,false,Image.FORMAT_RGBA8)
			for i in 12:
				var file:="res://.build-tools/graphics/shift/corridor-%d-%02d.png"%[person,12*sheet+i]
				var frame:=Image.load_from_file(file)
				if not frame or frame.get_size()!=Vector2i(128,192):
					push_error("Missing office worker "+file)
					quit(1)
					return
				frame.convert(Image.FORMAT_RGBA8)
				frame.premultiply_alpha()
				var bounds:=frame.get_used_rect()
				if bounds.position.x<3 or bounds.end.x>125 or bounds.position.y<3 or bounds.end.y>190 or bounds.size.y<149:
					push_error("Clipped or missing body "+file+" "+str(bounds))
					quit(1)
					return
				page.blit_rect(frame,Rect2i(0,0,128,192),Vector2i((i%6)*128,(i/6)*192))
			page.generate_mipmaps()
			images.append(page)
	# Four wall pairs and eight smaller ceiling plans in six full layers.
	for plane in 6:
		var page:=Image.create(768,384,false,Image.FORMAT_RGBA8)
		var ceiling:=plane>=4
		var size:=Vector2i(384,192) if ceiling else Vector2i(768,384)
		for quadrant in (4 if ceiling else 1):
			var index:=4+(plane-4)*4+quadrant if ceiling else plane
			var path:="res://.build-tools/graphics/skyline/envelope/%02d.png"%index
			var image:=Image.load_from_file(path)
			if image==null or image.get_size()!=size:
				push_error("Missing return wall or ceiling "+path)
				quit(1)
				return
			image.convert(Image.FORMAT_RGBA8)
			page.blit_rect(image,Rect2i(Vector2i.ZERO,size),Vector2i(quadrant%2,quadrant/2)*size)
		page.generate_mipmaps()
		images.append(page)
	# Pack a pair of narrower elevations per layer. Use the existing
	# array binding on Compatibility, where fragment samplers are scarce.
	for room in 12:
		var page:=Image.create(768,384,false,Image.FORMAT_RGBA8)
		for plane in 2:
			var path:=SOURCE%["evening/",room,plane]
			var image:=Image.load_from_file(path)
			if not image or image.get_size()!=Vector2i(768,576):
				push_error("Missing interior "+path)
				quit(1)
				return
			image.convert(Image.FORMAT_RGBA8)
			if plane==1:image.premultiply_alpha()
			image.resize(384,384,Image.INTERPOLATE_LANCZOS)
			page.blit_rect(image,Rect2i(0,0,384,384),Vector2i(384*plane,0))
		page.generate_mipmaps()
		images.append(page)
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
			var background:=(i<32 and i%2==0) or (i>=36 and i<42)
			if (background and alpha < .99) or (not background and (alpha < .03 or alpha > .85)):
				push_error("Check visibility on layer %d (alpha %.3f)" % [i, alpha])
				quit(1)
				return
	print("Tower rooms ", floors.get_layers(), " layers ", error_string(result))
	quit(result)
