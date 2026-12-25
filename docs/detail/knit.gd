extends SceneTree
const Cut := preload("res://scripts/player_tee.gd")
func _initialize() -> void:
	for woman in [false,true]:
		var label := "singer" if woman else "finger"
		var data := FileAccess.get_file_as_bytes("res://.build-tools/detail/pattern/"+label+".drape")
		assert(data.size() > 0)
		var exterior:=data.size()/12
		var source:=Cut.new().shirt(woman,true,data.to_vector3_array())
		var a:=source.surface_get_arrays(0)
		var size:int=a[Mesh.ARRAY_VERTEX].size()
		var cloth:=ArrayMesh.new()
		var flags:=0
		for k in 3:
			var file:="res://.build-tools/graphics/gathers/%s%d.fold"%[label,k]
			var field:=FileAccess.get_file_as_bytes(file).to_float32_array()
			assert(field.size()==exterior*4)
			# The inner face follows the outer panel. Its normal is reversed.
			for i in size-exterior:
				field.append(field[i*4])
				for axis in range(1,4):field.append(-field[i*4+axis])
			a[Mesh.ARRAY_CUSTOM0+k]=field
			flags|=Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<(Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT+3*k)
		cloth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
		var out := "res://assets/detail/"+label+"_tee.res"
		var status := ResourceSaver.save(cloth,out,ResourceSaver.FLAG_COMPRESS)
		assert(status == OK)
		print("DATA ",label," ",cloth.get_aabb())
	print("PASS gather panels")
	quit()
