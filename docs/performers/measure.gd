extends SceneTree
# Record the named animation bind transforms at the normal crowd scale.
func _initialize():call_deferred("run")
func run():
	var model=load("res://assets/pedestrian.glb").instantiate()
	root.add_child(model)
	model.scale=Vector3.ONE*.318
	var body=model.find_children("*","MeshInstance3D",true,false)[0]
	var rig=model.find_children("*","Skeleton3D",true,false)[0]
	var data=[]
	var unit=rig.global_basis.x.length()
	for i in body.skin.get_bind_count():
		var bone=body.skin.get_bind_name(i)
		var rest=body.skin.get_bind_pose(i).affine_inverse()
		var parent=rig.get_bone_parent(rig.find_bone(bone))
		var pos=rest.origin*unit
		var axes=[]
		for axis in 3:
			var col=rest.basis[axis]
			axes.append_array([col.x,col.y,col.z])
		data.append([bone,rig.get_bone_name(parent) if parent>=0 else "",[pos.x,pos.y,pos.z],axes])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.build-tools/performers"))
	var file=FileAccess.open("res://.build-tools/performers/rig.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	quit()
