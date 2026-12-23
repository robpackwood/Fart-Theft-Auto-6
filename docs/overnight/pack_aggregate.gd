extends SceneTree
const FROM := "res://.build-tools/overnight/aggregate/stone.rgba"
const TARGET := "res://assets/detail/aggregate.res"

func _initialize() -> void:
	var data:=FileAccess.get_file_as_bytes(FROM)
	if data.size()!=1536*1536*4:
		quit(1)
		return
	var map:=Image.create_from_data(1536,1536,false,Image.FORMAT_RGBA8,data)
	map.generate_mipmaps()
	var texture:=ImageTexture.create_from_image(map)
	var status:=ResourceSaver.save(texture,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS road aggregate")
	quit(status)
