extends SceneTree
# Extract the live pattern so the Blender simulation uses the exact neckline,
# sleeve caps and waist rings, including the turned inside edge of the hem.
const Cut := preload("res://scripts/player_tee.gd")
func _initialize() -> void:
	var folder := "res://.build-tools/detail/pattern/"
	DirAccess.make_dir_recursive_absolute(folder)
	for woman in [false,true]:
		var shape := Cut.new()
		shape.shirt(woman,true)
		var name := "singer" if woman else "finger"
		var short := Cut.new()
		short.shirt(woman)
		var panel := short.positions.size()
		print("DATA ",name," panel ", panel, " total ", shape.positions.size())
		var f := FileAccess.open(folder+name+".bin",FileAccess.WRITE)
		f.store_32(panel)
		f.store_buffer(shape.positions.to_byte_array())
		f.close()
		# Use the dressed rig in bind space as the collision surface, including
		# the real asymmetric denim profile and the seam across the seat.
		var body := preload("res://assets/performers/player_woman.res") if woman else preload("res://assets/performers/player_man.res")
		var arrays := body.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var custom: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
		var denim := PackedVector3Array()
		for i in points.size():
			if points[i].y>.752 and points[i].y<1.121 and custom[i*4+3]<.015:
				denim.append(points[i]-Vector3.UP*.874)
		assert(denim.size()>100)
		f=FileAccess.open(folder+name+".denim",FileAccess.WRITE)
		f.store_buffer(denim.to_byte_array())
		f.close()
	quit()
