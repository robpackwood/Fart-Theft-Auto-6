extends SceneTree
func _initialize()->void:
	for name in ["Dermis","Scuffs"]:
		var w:=1024 if name=="Dermis" else 512
		var raw:=FileAccess.get_file_as_bytes("res://.build-tools/graphics/models/"+name+".rgba")
		if raw.size()!=w*512*4:
			quit(1)
			return
		var im:=Image.create_from_data(w,512,false,Image.FORMAT_RGBA8,raw)
		im.generate_mipmaps()
		var mat:=ImageTexture.create_from_image(im)
		if ResourceSaver.save(mat,"res://assets/missions/"+name+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	print("PASS surface maps")
	quit()
