extends SceneTree

# Run after street_sedan.py. Keep the first five roles in modern fleet
# order, then store the bright grille and trim on their own surface.
const SLOTS := ["paint","glass.001","black.001","clearlens","redlens","chrome"]
const DEST := "res://assets/detail/street_sedan.res"

func _initialize()->void:
	var mesh:=ArrayMesh.new()
	mesh.resource_name="Worn sedan street panels"
	var total:=0
	for slot:String in SLOTS:
		var data:=FileAccess.get_file_as_bytes("res://.build-tools/graphics/street_sedan/"+slot+".bin").to_float32_array()
		if data.is_empty() or data.size()%24!=0:
			push_error("Missing or incomplete panel "+slot)
			quit(1)
			return
		var paint:=Color("b3bfcd") if slot=="chrome" else Color("151a24")
		var builder:=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0,data.size(),8):
			builder.set_normal(Vector3(data[i+3],data[i+4],data[i+5]))
			builder.set_uv(Vector2(data[i+6],data[i+7]))
			builder.set_color(paint if slot in ["chrome","black.001"] else Color.WHITE)
			builder.add_vertex(Vector3(data[i],data[i+1],data[i+2]))
		builder.index()
		builder.commit(mesh)
		mesh.surface_set_name(mesh.get_surface_count()-1,slot)
		total+=data.size()/24
	print("Triangles ",total," bounds ",mesh.get_aabb())
	if total>5600 or mesh.get_aabb().size.distance_to(Vector3(4.838,1.348,2.181))>.1:
		push_error("Street panel bounds or triangle budget")
		quit(1)
		return
	if ResourceSaver.save(mesh,DEST,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	print("PASS street_sedan")
	quit()
