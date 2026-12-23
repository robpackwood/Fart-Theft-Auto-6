extends SceneTree
const ROOT:="res://.build-tools/overnight/"

func _initialize()->void:
	# The dummy renderer accepts an array but drops its layers on save.
	if DisplayServer.get_name()=="headless":
		push_error("Use a graphics driver when packing the relief array")
		quit(2)
		return
	var edge:="edges" in OS.get_cmdline_user_args()
	var target:="res://assets/detail/skyline_edges.res" if edge else "res://assets/detail/skyline_profiles.res"
	var folder:=ROOT+("edges/" if edge else "profile/")
	var surfaces:Array[Image]=[]
	for i in (6 if edge else 10):
		var data:=FileAccess.get_file_as_bytes(folder+str(i)+".rgba")
		if data.size()!=1024*256*4:
			push_error("Incomplete strip "+str(i))
			quit(1)
			return
		var relief:=Image.create_from_data(1024,256,false,Image.FORMAT_RGBA8,data)
		var area:=relief.get_used_rect()
		var padded:=area.size.x==1024 and area.size.y>=44 and area.size.y<=232 and area.position.y>=8 and area.end.y<=249
		if (edge and area!=Rect2i(0,0,1024,256)) or (not edge and not padded):
			push_error("Bad section "+str(i)+" "+str(area))
			quit(1)
			return
		relief.generate_mipmaps()
		surfaces.append(relief)
		print("DATA section ",i," ",area)
	var sheets:=Texture2DArray.new()
	var result:=sheets.create_from_images(surfaces)
	if result==OK:result=ResourceSaver.save(sheets,target,ResourceSaver.FLAG_COMPRESS)
	if result==OK:
		var copy:=ResourceLoader.load(target,"",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
		if not copy or copy.get_layers()!=surfaces.size():result=ERR_INVALID_DATA
		else:
			for i in surfaces.size():
				var layer:=copy.get_layer_data(i)
				if not layer or layer.get_data()!=surfaces[i].get_data():result=ERR_INVALID_DATA
	if result==OK:print("PASS skyline strips and mipmaps")
	else:push_error("Invalid profile layer on readback")
	quit(result)
