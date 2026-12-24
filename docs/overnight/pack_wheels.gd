extends SceneTree
# Pack a pair of handed indexed meshes per car. Both levels use the same
# vertex buffer so a hub stays attached to the same rolling pivot at all ranges.
const DATA := "res://.build-tools/overnight/wheels/"
const TARGET := "res://assets/detail/fleet_wheels.res"

func casting(id: int, side: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var split := 0
	var part := "caliper" if id < 0 else "wheel%02d"%id
	for suffix in ([""] if id < 0 else ["", "_mid"]):
		var data := FileAccess.get_file_as_bytes(DATA+part+suffix+".tri").to_float32_array()
		var ao:=FileAccess.get_file_as_bytes(DATA+part+suffix+".tri.ao")
		if data.is_empty() or data.size()%27 != 0 or ao.size()*9!=data.size():
			return null
		for i in range(0, data.size(), 9):
			@warning_ignore("integer_division")
			var j := i + (1-(i/9)%3)*18 if side < 0. else i
			@warning_ignore("integer_division")
			tool.set_color(Color(data[j+6],data[j+7],data[j+8],ao[j/9]/255.))
			tool.set_normal(Vector3(side*data[j+3],data[j+4],data[j+5]))
			tool.add_vertex(Vector3(side*data[j],data[j+1],data[j+2]))
		if suffix.is_empty():
			@warning_ignore("integer_division")
			split = data.size()/9
	tool.index()
	if id < 0:
		return tool.commit()
	var arrays := tool.commit_to_arrays()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	arrays[Mesh.ARRAY_INDEX] = indices.slice(0,split)
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.010:indices.slice(split)})
	result.resource_name = "Rim%02d%s" % [id, "L" if side < 0. else "R"]
	return result

func atlas() -> Error:
	var faces := Image.load_from_file(DATA+"faces.png")
	if not faces or faces.get_size() != Vector2i(1280,960):
		return ERR_FILE_CORRUPT
	var sheet := Image.create_empty(512,384,false,Image.FORMAT_RGB8)
	sheet.fill(Color("171923"))
	for id in 11:
		@warning_ignore("integer_division")
		var cell := Vector2i(id%4,id/4)
		var source := Rect2i(Vector2i(cell.x,2-cell.y)*320,Vector2i(320,320))
		var face := faces.get_region(source)
		face.resize(128,128,Image.INTERPOLATE_LANCZOS)
		face.convert(Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var color := face.get_pixel(x,y)
				var ink := Color("161821").lerp(color,color.a)
				sheet.set_pixelv(cell*128+Vector2i(x,y),ink)
	sheet.generate_mipmaps()
	var texture := ImageTexture.create_from_image(sheet)
	return ResourceSaver.save(texture,"res://assets/detail/street_wheels.res",ResourceSaver.FLAG_COMPRESS)

func _initialize() -> void:
	var library := Resource.new()
	var pairs: Array[ArrayMesh] = []
	for id in 11:
		for side: float in [1.,-1.]:
			var rim := casting(id,side)
			if not rim:
				push_error("Missing triangles for %d"%id)
				quit(1)
				return
			pairs.append(rim)
	library.set_meta("wheels",pairs)
	var caliper := casting(-1,1.)
	if not caliper:
		quit(1)
		return
	library.set_meta("brake",caliper)
	var status := atlas()
	if status == OK:
		status = ResourceSaver.save(library,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status != OK:
		push_error(error_string(status))
		quit(1)
		return
	var loaded := ResourceLoader.load(TARGET,"",ResourceLoader.CACHE_MODE_IGNORE)
	for item: ArrayMesh in loaded.get_meta("wheels"):
		var copy := item.duplicate() as ArrayMesh
		var surface: Dictionary = copy.get("_surfaces")[0]
		print("DATA ",copy.resource_name, " ",copy.surface_get_array_index_len(0)," ",copy.get_aabb()," LOD ",surface.has("lods"))
		if not surface.has("lods"):
			push_error("Missing street level")
			quit(1)
			return
	print("PASS wheel pack")
	quit()
