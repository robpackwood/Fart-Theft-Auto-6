extends SceneTree

# Bake the texture arrays used by the ground and skyline materials.
# godot --rendering-method gl_compatibility --script res://docs/pack-terrain.gd
# Append -- walls to rebuild facade_relief.res instead of terrain_relief.res.
# RGB stores AO, roughness and height as linear data. These surfaces are
# non-metallic, so the third channel of the ARM scan can hold elevation.
const GROUND := ["asphalt_03", "gravel_concrete_03", "sand_01"]
const WALLS := ["factory_brick", "brick_wall_001", "concrete_tile_facade"]
const PATH := "res://assets/materials/"

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Texture arrays must be saved from a live renderer.")
		quit(1)
		return
	var walls := OS.get_cmdline_user_args().has("walls")
	var output := PATH + ("facade_relief.res" if walls else "terrain_relief.res")
	var layers: Array[Image] = []
	for surface in (WALLS if walls else GROUND):
		var arm := (load(PATH + surface + "_arm.jpg") as Texture2D).get_image()
		var displacement := (load(PATH + surface + "_height.jpg") as Texture2D).get_image()
		if arm.is_empty() or displacement.is_empty() or arm.get_size() != displacement.get_size():
			push_error("Invalid material maps for " + surface)
			quit(1)
			return
		arm.convert(Image.FORMAT_RGB8)
		displacement.convert(Image.FORMAT_L8)
		arm.clear_mipmaps()
		displacement.clear_mipmaps()
		var data := arm.get_data()
		var depth := displacement.get_data()
		for i in depth.size():
			data[3*i+2] = depth[i]
		var layer := Image.create_from_data(arm.get_width(),arm.get_height(),false,Image.FORMAT_RGB8,data)
		layer.generate_mipmaps()
		layers.append(layer)
	var stack := Texture2DArray.new()
	var status := stack.create_from_images(layers)
	if status == OK:
		status = ResourceSaver.save(stack,output,ResourceSaver.FLAG_COMPRESS)
	if status != OK:
		push_error("Failed to pack " + output)
	else:
		print("Baked ", stack.get_layers(), " layers into ", output)
	quit(status)
