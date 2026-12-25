extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")

func _initialize()->void:call_deferred("run")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	for person:Node3D in g.people:
		var id:int=person.get_meta("index")
		var part:MeshInstance3D=person.get_meta("actor_model").find_children("*","MeshInstance3D",true,false)[0]
		var cut:Vector3i=part.get_meta("cut")
		if cut.z not in [2,5,9] and id!=23:continue
		var rig:Skeleton3D=person.get_meta("actor_model").find_children("*","Skeleton3D",true,false)[0]
		var hold:Node=person.get_meta("shoulder_transfer").carry
		var player:AnimationPlayer=person.get_meta("animation")
		var tag:="res://.build-tools/performers/arm%d_"%id
		var arrays:=part.mesh.surface_get_arrays(0)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var labels:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var triangles:=PackedInt32Array()
		var local:={}
		for i in range(0,indices.size(),3):
			var a:=indices[i]
			if roundi(labels[a].y)!=13 or points[a].z*22.<.348:continue
			for k in 3:
				var v:=indices[i+k]
				if not local.has(v):local[v]=local.size()
				triangles.append(local[v])
		if triangles.is_empty():continue
		var out:=FileAccess.open(tag+"tri",FileAccess.WRITE)
		out.store_buffer(triangles.to_byte_array())
		out.close()
		out=FileAccess.open(tag+"points",FileAccess.WRITE)
		var vertices:=PackedVector3Array()
		vertices.resize(local.size())
		for index in local:vertices[local[index]]=points[index]*22.
		out.store_buffer(vertices.to_byte_array())
		player.active=true
		for stage in 3:
			player.play([&"Human Armature|Idle",&"Human Armature|Walk",&"Human Armature|Run"][stage],.0)
			for i in 12:
				player.seek((i+.1)*player.current_animation_length/12.,true)
				if hold:
					hold.follow(person,player,.095,15.38-hold.phase*13.)
					hold._process_modification_with_delta(.095)
				var bind:Array[Transform3D]=[]
				for j in part.skin.get_bind_count():
					var bone:=rig.find_bone(part.skin.get_bind_name(j))
					bind.append(rig.get_bone_global_pose(bone)*part.skin.get_bind_pose(j))
				for index in local:
					var q:=Vector3.ZERO
					for k in 4:
						var slot:int=index*4+k
						q+=bind[ids[slot]]*points[index]*weights[slot]
					vertices[local[index]]=q*22.
				out.store_buffer(vertices.to_byte_array())
		out.close()
		print("ARM ",id," ",cut," ",triangles.size()/3)
	g.queue_free()
	await process_frame
	await create_timer(.38).timeout
	print("PASS arm survey")
	quit()
