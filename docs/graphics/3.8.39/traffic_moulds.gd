extends SceneTree

# Extract exactly the far mesh used by the game, including wheels and trim.
const Driver:=preload("res://tests/test_driver.gd")
const DIR:="res://.build-tools/graphics/traffic/"
func _initialize()->void:call_deferred("run")

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.stop_title_audio()
	DirAccess.make_dir_recursive_absolute(DIR)
	for id in 15:
		if not g.far_vehicles.models.has(id):
			var series:int=[0,7,1][id-12] if id>=12 else (id if id<10 else 0)
			var special:="PATROL" if id>=12 else ("PLAYER" if id==11 else "")
			g.make_car(Vector3.ZERO,g.CORAL if id==10 else Color.WHITE,false,series,special)
		var mesh:ArrayMesh=g.far_vehicles.models[id]
		var arrays:=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var roles:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var buffer:=PackedFloat32Array()
		buffer.resize(points.size()*10)
		for i in points.size():
			for j in 3:
				buffer[i*10+j]=points[i][j]
				buffer[i*10+3+j]=normals[i][j]
				buffer[i*10+7+j]=colors[i][j]
			buffer[i*10+6]=roles[i].x
		var f:=FileAccess.open(DIR+"Car%d.bin"%id,FileAccess.WRITE)
		f.store_32(points.size())
		f.store_buffer(buffer.to_byte_array())
		f.store_buffer(indices.to_byte_array())
		f.close()
		print("PROFILE ",id," ",mesh.get_aabb()," ",indices.size())
	g.queue_free()
	await process_frame
	await create_timer(.32).timeout
	print("PASS traffic profiles")
	quit()
