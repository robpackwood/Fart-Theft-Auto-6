extends SceneTree
func _initialize():
	if OS.get_cmdline_user_args().size()!=1 or OS.get_cmdline_user_args()[0] not in ["ship","git"]:
		quit(2)
		return
	if not "/.build-tools/test-runs/" in ProjectSettings.globalize_path("user://"):
		quit(2)
		return
	for path in ["main.tscn","scripts/opening.tscn","assets/sedan.glb","assets/pedestrian.glb"]:
		var scene=load("res://"+path)
		if scene==null:
			quit(3)
			return
		var id=OS.get_cmdline_user_args()[0]+path.get_file().get_basename()
		var result=ResourceSaver.save(scene,"user://"+id+".tscn")
		print("SCENE ",id," ",scene.get_state().get_node_count()," nodes, save ",result)
		if result!=OK:
			quit(4)
			return
	quit()
