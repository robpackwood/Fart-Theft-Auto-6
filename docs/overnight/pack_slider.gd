extends SceneTree
const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/advertising/"
const BOUNDS:=AABB(Vector3(-1.878,-2.12,-1.878), Vector3(3.756,3.27,3.756))

func _initialize()->void:
	var piece:=Kit.part(DIR,"Slider",BOUNDS,0,Vector2(.011,.038))
	if not piece or absf(piece.get_aabb().position.y+2.114)>.001:
		push_error("Invalid restaurant sign dimensions")
		quit(1)
		return
	var status:=ResourceSaver.save(piece,"res://assets/detail/slider.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS roof sculpture")
	quit(status)
