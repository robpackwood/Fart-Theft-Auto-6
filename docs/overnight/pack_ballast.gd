extends SceneTree
const FROM := "res://.build-tools/overnight/viaduct/ballast.rgba"
const TARGET := "res://assets/detail/ballast.res"

func _initialize() -> void:
	var data:=FileAccess.get_file_as_bytes(FROM)
	if data.size()!=1024*1024*4:
		quit(1)
		return
	var map:=Image.create_from_data(1024,1024,false,Image.FORMAT_RGBA8,data)
	map.generate_mipmaps()
	var texture:=ImageTexture.create_from_image(map)
	var status:=ResourceSaver.save(texture,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS ballast")
	quit(status)
