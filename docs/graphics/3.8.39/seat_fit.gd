extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const LABEL:="res://.build-tools/graphics/models/seat"
func _initialize()->void:call_deferred("run")

func pose(part:MeshInstance3D,rig:Skeleton3D,table:Node3D,f:FileAccess)->void:
	var tablespace:=table.global_transform.affine_inverse()*rig.global_transform
	for j in part.skin.get_bind_count():
		var id:=rig.find_bone(part.skin.get_bind_name(j))
		var bind:=tablespace*rig.get_bone_global_pose(id)*part.skin.get_bind_pose(j)
		for vector in [bind.basis.x,bind.basis.y,bind.basis.z,bind.origin]:
			f.store_buffer(PackedVector3Array([vector]).to_byte_array())

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var service=g.city.pavement_service
	var a:Array=service.BISTRO.surface_get_arrays(0)
	var f:=FileAccess.open(LABEL+".table",FileAccess.WRITE)
	f.store_32(a[Mesh.ARRAY_VERTEX].size())
	f.store_32(a[Mesh.ARRAY_INDEX].size())
	f.store_buffer(a[Mesh.ARRAY_VERTEX].to_byte_array())
	f.store_buffer(a[Mesh.ARRAY_INDEX].to_byte_array())
	f.close()
	print("TABLE ",a[Mesh.ARRAY_VERTEX].size()," ",a[Mesh.ARRAY_INDEX].size())
	for i in service.groups.size():
		var party=service.groups[i]
		party.seat(i,2)
		for j in 2:
			var person:Node3D=party.guests[j]
			var model:Node3D=person.get_meta("actor_model")
			var part:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
			var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
			var player:AnimationPlayer=party.players[j]
			a=part.mesh.surface_get_arrays(0)
			f=FileAccess.open(LABEL+str(2*i+j)+".skin",FileAccess.WRITE)
			f.store_32(a[Mesh.ARRAY_VERTEX].size())
			f.store_32(a[Mesh.ARRAY_INDEX].size())
			f.store_buffer(a[Mesh.ARRAY_VERTEX].to_byte_array())
			f.store_buffer(a[Mesh.ARRAY_BONES].to_byte_array())
			f.store_buffer(a[Mesh.ARRAY_WEIGHTS].to_byte_array())
			f.store_buffer(a[Mesh.ARRAY_INDEX].to_byte_array())
			for k in 8:
				player.seek(player.current_animation_length*k/8.,true)
				if not j:
					party.drink.follow(person,player,.1,1.)
					party.drink.lift=sin(PI*k/7.)
					party.drink._process_modification_with_delta(.016)
				pose(part,rig,party,f)
			f.close()
			print("GUEST ",2*i+j," ",model.scale," ",part.get_meta("cut")," ",part.skin.get_bind_count())
	g.queue_free()
	await process_frame
	await create_timer(.47).timeout
	print("PASS seat fit")
	quit()
