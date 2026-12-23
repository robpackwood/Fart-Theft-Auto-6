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
		if details and name == "tar":
			var failure := pavement(image)
			if failure != OK:
				push_error("Pavement bake failed "+error_string(failure))
				quit(1)
				return
			continue
		image.generate_mipmaps()
		var dir := "res://assets/portraits/" if name=="complexion_field" else "res://assets/materials/"
		if details: dir = "res://assets/detail/"
		var status := ResourceSaver.save(ImageTexture.create_from_image(image),dir+name+".res",ResourceSaver.FLAG_COMPRESS)
		print(name," ",size," px ",error_string(status))
		if status!=OK:
			quit(status)
			return
	quit()

# Preserve the original bitumen RGB and reuse its alpha channel for tire
# contact. The four linear layers share one sampler on both renderers.
func pavement(base: Image) -> Error:
	const SOURCE := "res://.build-tools/graphics/paving/"
	const DEST := "res://assets/detail/tar.res"
	const SIZE := 1536
	if DisplayServer.get_name()=="headless":
		push_error("The pavement array requires a live rendering device")
		return ERR_UNAVAILABLE
	var contact := FileAccess.get_file_as_bytes(SOURCE+"contact.bin")
	if base.get_size()!=Vector2i(SIZE,SIZE) or contact.size()!=SIZE*SIZE:
		return ERR_INVALID_DATA
	var raw := base.get_data()
	for i in contact.size():
		raw[4*i+3] = contact[i]
	var layers: Array[Image] = []
	for plate in ["bitumen","stone","damage","patch"]:
		if plate!="bitumen":
			raw = FileAccess.get_file_as_bytes(SOURCE+plate+".bin")
		if raw.size()!=SIZE*SIZE*4:
			return ERR_INVALID_DATA
		var tile := Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_RGBA8,raw)
		if tile.generate_mipmaps()!=OK:
			return ERR_CANT_CREATE
		layers.append(tile)
	var course := Texture2DArray.new()
	var status := course.create_from_images(layers)
	if status!=OK:
		return status
	const TEMP := SOURCE+"checked.res"
	status = ResourceSaver.save(course, TEMP, ResourceSaver.FLAG_COMPRESS)
	if status!=OK:
		return status
	var loaded := ResourceLoader.load(TEMP,"",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
	if not loaded or loaded.get_layers()!=4 or not loaded.has_mipmaps():
		return ERR_FILE_CORRUPT
	for i in layers.size():
		if loaded.get_layer_data(i).get_data()!=layers[i].get_data():
			return ERR_FILE_CORRUPT
	status = DirAccess.rename_absolute(ProjectSettings.globalize_path(TEMP),ProjectSettings.globalize_path(DEST))
	if status!=OK:
		return status
	print("PASS paving ",loaded.get_width()," px, ",loaded.get_layers()," mipmapped layers")
	return OK
