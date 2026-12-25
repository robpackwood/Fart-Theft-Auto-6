extends SceneTree

# Pack deterministic data fields from the offline baker. Use a graphics
# device for a round trip of every mip on the chosen renderer.
func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var ok:=true
	for key in OS.get_cmdline_user_args():
		var file:=FileAccess.open("res://.build-tools/graphics/models/"+key+".field",FileAccess.READ)
		assert(file!=null and key.is_valid_identifier())
		var width:=file.get_32()
		var height:=file.get_32()
		var layers:=file.get_32()
		var levels:Array[Image]=[]
		for layer in layers:
			var data:=file.get_buffer(width*height*4)
			var field:=Image.create_from_data(width,height,false,Image.FORMAT_RGBA8,data)
			assert(not field.is_empty())
			field.generate_mipmaps()
			levels.append(field)
		var array:=Texture2DArray.new()
		var err:=array.create_from_images(levels)
		var path:="res://assets/detail/"+key+".res"
		if err==OK:err=ResourceSaver.save(array,path,ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			push_error(error_string(err))
			quit(1)
			return
		var back:=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
		ok=ok and back.get_layers()==layers and file.get_position()==file.get_length()
		for layer in layers:
			ok=ok and levels[layer].get_data()==back.get_layer_data(layer).get_data()
		print("FIELD ",key," ",width,"x",height," layers ",layers," mipmaps ",levels[0].get_mipmap_count()," exact ",ok)
	if ok:print("PASS field import")
	quit(int(not ok))
