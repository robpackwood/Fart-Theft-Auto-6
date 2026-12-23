extends SceneTree

# Match the layer indices in building_layers.gdshaderinc. Run with a graphics
# device so the source textures and the saved array can both be read back.
const LAYERS:=["walnut","glazing","terrazzo","boucle","weathering","mineral","clinker"]
const TARGET:="res://assets/materials/gl_buildings.res"

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var images:Array[Image]=[]
	for key in LAYERS:
		var texture:=load("res://assets/materials/"+key+".res") as Texture2D
		var image:=texture.get_image() if texture else null
		if not image or image.get_width()<1024 or image.get_height()<1024:
			push_error("Missing building detail "+key)
			quit(1)
			return
		image.clear_mipmaps()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		images.append(image)
	var stack:=Texture2DArray.new()
	var status:=stack.create_from_images(images)
	if status==OK:status=ResourceSaver.save(stack,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status==OK:
		var copy:=ResourceLoader.load(TARGET,"",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
		if not copy or copy.get_layers()!=images.size():status=ERR_INVALID_DATA
		else:
			for i in images.size():
				if copy.get_layer_data(i).get_data()!=images[i].get_data():status=ERR_INVALID_DATA
	print("Building detail layers ",LAYERS," ",error_string(status))
	quit(0 if status==OK else 1)
