extends SceneTree
const Door:=preload("res://scripts/coach_door.gd")
const Driver:=preload("res://tests/test_driver.gd")
var g:Node3D
func _initialize()->void:call_deferred("test")

func test()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	for id in 15:
		var car:Node3D
		if id==11:car=g.player_car
		elif id>=12:car=g.pursuit.team[id-12].car
		else:car=g.make_car(Vector3(3.,0.,19.),g.CORAL if id==10 else Color("304589"),false,id if id<10 else 0)
		var panel:MeshInstance3D=car.get_meta("cabin_glass")
		if id in [3,4]:
			for side:float in [-1.,1.]:
				var door:=Door.generate(panel.mesh,panel.transform,id,side)
				if ResourceSaver.save(door,Door.path_for(id,side,0),ResourceSaver.FLAG_COMPRESS)!=OK:
					quit(1)
					return
		var out:=FileAccess.open("user://pane%02d.f32"%id,FileAccess.WRITE)
		var vertices:=PackedVector3Array()
		for i in panel.mesh.get_surface_count():
			if panel.get_active_material(i)!=g.art.car_glass:continue
			var a:=panel.mesh.surface_get_arrays(i)
			var pts:PackedVector3Array=panel.transform*a[Mesh.ARRAY_VERTEX]
			var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
			var order:=idx.size() if idx.size()>0 else pts.size()
			for j in range(0,order,3):
				var k:=idx[j] if not idx.is_empty() else j
				var p:=pts[k]
				if p.z>1.01 or p.y<.53:continue
				for l in 3:
					var q:=pts[idx[j+l] if not idx.is_empty() else j+l]
					vertices.append(q)
		print("SCAN ",id," ",vertices.size())
		out.store_buffer(vertices.to_byte_array())
		out.close()
	g.queue_free()
	await process_frame
	await create_timer(.41).timeout
	print("PASS pane_scan")
	quit()
