extends SceneTree
# Use the actual gold wire, pads and lens profile from the outfit.
# The head and the glasses share one pivot and are both measured in metres.
func _initialize()->void:
	var glasses:=preload("res://scripts/wardrobe.gd").new()
	glasses.optics(1,true)
	var root_path:="res://.build-tools/detail/players"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_path))
	var file:=FileAccess.open(root_path+"/aviators.bin",FileAccess.WRITE)
	if not file or glasses.positions.is_empty() or glasses.triangles.is_empty():
		quit(1)
		return
	var points:PackedVector3Array=glasses.positions
	var triangles:PackedInt32Array=glasses.triangles
	file.store_32(points.size())
	file.store_buffer(points.to_byte_array())
	file.store_buffer(triangles.to_byte_array())
	file.close()
	print("Aviator bake source ",points.size()," vertices ",triangles.size()/3," triangles")
	quit()
