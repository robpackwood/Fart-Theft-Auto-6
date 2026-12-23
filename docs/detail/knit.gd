extends SceneTree
const Cut := preload("res://scripts/player_tee.gd")
func _initialize() -> void:
	for woman in [false,true]:
		var label := "singer" if woman else "finger"
		var data := FileAccess.get_file_as_bytes("res://.build-tools/detail/pattern/"+label+".drape")
		assert(data.size() > 0)
		var cloth := Cut.new().shirt(woman,true,data.to_vector3_array())
		var out := "res://assets/detail/"+label+"_tee.res"
		var status := ResourceSaver.save(cloth,out,ResourceSaver.FLAG_COMPRESS)
		assert(status == OK)
		print("DATA ",label," ",cloth.get_aabb())
	quit()
