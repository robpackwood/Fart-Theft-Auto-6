extends SceneTree
# Each room gets a rear surface and a separate foreground cutout.
# Mips never cross rooms. Convert to linear once, after the room lights.
const DISPLAY_COUNT:=28 # Also checked against shopfront_set.gd in the renderer tests.
const OUTPUT:="res://assets/interiors/window_sets.res"

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		push_error("Packing the array needs a live renderer.")
		quit(1)
		return
	var layers:Array[Image]=[]
	# Build using the original apartments and offices, plus the selected
	# replacement shop bays. Require both layers of every requested room.
	var overrides:=OS.get_cmdline_user_args()
	var first:=0
	# With --venues the existing legacy layers are copied losslessly.
	# Only the twenty-four new shots are needed to reproduce this update.
	if overrides.has("--venues"):
		overrides.erase("--venues")
		var old:=ResourceLoader.load(OUTPUT,"",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
		if not old or old.get_layers()<32:
			push_error("A complete base window array is required")
			quit(1)
			return
		for layer in 32:layers.append(old.get_layer_data(layer))
		first=16
	if overrides.is_empty():
		for id in range(8,16):overrides.append(str(id))
	for item in overrides:
		if not item.is_valid_int() or int(item)<0 or int(item)>=16 or str(int(item))!=item:
			push_error("Unknown display "+item)
			quit(1)
			return
	for room in range(first,DISPLAY_COUNT):
		var directory:="overnight/shops" if room>=16 or str(room) in overrides else "surfaces/windows"
		for plane in 2:
			var file:="res://.build-tools/%s/%02d-%d.png"%[directory,room,plane]
			var source:=Image.load_from_file(file)
			if not source or source.get_size()!=Vector2i(768,576):
				push_error("Missing Cycles render "+file)
				quit(1)
				return
			source.convert(Image.FORMAT_RGBA8)
			if plane==1:source.fix_alpha_edges()
			source.generate_mipmaps()
			layers.append(source)

	var set:=Texture2DArray.new()
	var result:=set.create_from_images(layers)
	if result==OK:
		result=ResourceSaver.save(set,OUTPUT,ResourceSaver.FLAG_COMPRESS)
	if result==OK:
		var check:=ResourceLoader.load(OUTPUT,"",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
		if not check or check.get_layers()!=DISPLAY_COUNT*2 or check.get_layer_data(1).get_pixel(17,17).a>.01 or check.get_layer_data(0).get_pixel(17,17).a<.99:
			push_error("The window array failed its alpha or layer check.")
			quit(1)
			return
	print("Window interiors ",set.get_layers()," layers ",error_string(result))
	quit(result)
