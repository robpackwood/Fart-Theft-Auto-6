extends SceneTree
func _initialize() -> void:
	for part in OS.get_cmdline_user_args():
		var data := FileAccess.get_file_as_bytes("res://.build-tools/detail/parts/"+part+".tri").to_float32_array()
		assert(not data.is_empty() and data.size()%27 == 0)
		for mirror in ([false,true] if part=="alloy" else [false]):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			var side := -1. if mirror else 1.
			for i in range(0,data.size(),9):
				var index := i + (1-(i/9)%3)*18 if mirror else i
				tool.set_color(Color(data[index+6],data[index+7],data[index+8]))
				tool.set_normal(Vector3(side*data[index+3],data[index+4],data[index+5]))
				tool.add_vertex(Vector3(side*data[index],data[index+1],data[index+2]))
			tool.index()
			var result := tool.commit()
			var path := "res://assets/detail/"+part+("_left" if mirror else "")+".res"
			var status := ResourceSaver.save(result,path,ResourceSaver.FLAG_COMPRESS)
			print("DATA ",path, " ",result.get_aabb()," ",error_string(status))
			if status != OK:
				quit(status)
				return
	quit()
