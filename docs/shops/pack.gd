extends SceneTree
func _initialize() -> void:
	var path:="res://.build-tools/displays/market.rgba"
	var data:=FileAccess.get_file_as_bytes(path)
	if data.size()!=3072*2304*4:
		push_error("Run node docs/shops/bake.cjs first.")
		quit(1)
		return
	var sheet:=Image.create_from_data(3072,2304,false,Image.FORMAT_RGBA8,data)
	sheet.fix_alpha_edges()
	sheet.generate_mipmaps()
	var status:=ResourceSaver.save(ImageTexture.create_from_image(sheet),"res://assets/market_stock.res",ResourceSaver.FLAG_COMPRESS)
	print("Market ",sheet.get_size()," ",error_string(status))
	quit(status)
