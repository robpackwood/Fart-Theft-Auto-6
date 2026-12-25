extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const DIR:="res://.build-tools/graphics/locals/"
func _initialize()->void:call_deferred("run")

func inspect(part:MeshInstance3D,f:FileAccess)->void:
	var a:=part.mesh.surface_get_arrays(0)
	f.store_32(a[Mesh.ARRAY_VERTEX].size())
	f.store_32(a[Mesh.ARRAY_INDEX].size())
	f.store_buffer(a[Mesh.ARRAY_VERTEX].to_byte_array())
	f.store_buffer(a[Mesh.ARRAY_BONES].to_byte_array())
	f.store_buffer(a[Mesh.ARRAY_WEIGHTS].to_byte_array())
	f.store_buffer(a[Mesh.ARRAY_INDEX].to_byte_array())

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var crew=g.stores.crew
	for i in 12:
		var member:Node3D=crew.cast[i]
		var p:AnimationPlayer=member.get_meta("animation")
		var shirt:MeshInstance3D=member.get_meta("portrait").outfit
		var apron:MeshInstance3D=member.get_meta("apron")
		var rig:Skeleton3D=apron.get_node(apron.skeleton)
		var f:=FileAccess.open(DIR+"cook%d.raw"%i,FileAccess.WRITE)
		inspect(shirt,f)
		inspect(apron,f)
		p.active=true
		for cycle in [&"Human Armature|Idle",&"Human Armature|Walk"]:
			p.play(cycle,0.)
			for k in 12:
				p.seek(p.current_animation_length*k/12.,true)
				for j in apron.skin.get_bind_count():
					var id:=rig.find_bone(apron.skin.get_bind_name(j))
					var bind:=rig.get_bone_global_pose(id)*apron.skin.get_bind_pose(j)
					f.store_buffer(PackedVector3Array([bind.basis.x,bind.basis.y,bind.basis.z,bind.origin]).to_byte_array())
		f.close()
		print("CHECK ",i," ",shirt.get_meta("cut"))
	g.queue_free()
	await process_frame
	await create_timer(.47).timeout
	print("PASS apron survey")
	quit()
