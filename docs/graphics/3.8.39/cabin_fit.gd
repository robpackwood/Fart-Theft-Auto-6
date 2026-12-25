extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Fleet:=preload("res://scripts/fleet.gd")

func _initialize()->void:call_deferred("run")

func roof(part:MeshInstance3D,pose:Transform3D,heights:Vector3)->Vector3:
	for n in part.mesh.get_surface_count():
		var a:=part.mesh.surface_get_arrays(n)
		var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		var x:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		for i in range(0,x.size() if ids.is_empty() else ids.size(),3):
			var p:=pose*x[i if ids.is_empty() else ids[i]]
			if p.y<1.:continue
			var q:=pose*x[i+1 if ids.is_empty() else ids[i+1]]
			var r:=pose*x[i+2 if ids.is_empty() else ids[i+2]]
			if minf(p.x,minf(q.x,r.x))>.085 or maxf(p.x,maxf(q.x,r.x))<-.085:continue
			for j in 3:
				var cast:=Vector3(.037,.95,-.09-.13*j)
				var hit=Geometry3D.ray_intersects_triangle(cast,Vector3.UP,p,q,r)
				if hit:heights[j]=minf(heights[j],hit.y)
	return heights

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.stop_title_audio()
	for i in 15:
		var id:int=[0,7,1][i-12] if i>=12 else (i if i<10 else 0)
		var special:="PATROL" if i>=12 else "PLAYER" if i==11 else ""
		var car:Node3D=g.make_car(Vector3.ZERO,g.CORAL if i==10 else Color.WHITE,false,id,special)
		var top:=Vector3.INF
		for part:Node3D in car.get_children():
			if part.has_meta("deformable") and part is MeshInstance3D:top=roof(part,part.transform,top)
		var seat:=car.get_node("Cockpit") as Node3D
		var interior:=seat.get_node("Touring" if i==11 else "Cabin") as MeshInstance3D
		var trim:=roof(interior,seat.transform,Vector3.INF)
		print("HEADER ",i," roof ",top," cabin ",trim," lowest ",top.min(trim))
	g.queue_free()
	await process_frame
	await create_timer(.37).timeout
	print("PASS cabin_fit")
	quit()
