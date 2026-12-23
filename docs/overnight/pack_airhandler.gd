extends SceneTree
const PARTS:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/airhandler/"

func _initialize()->void:
	var bounds:=AABB(Vector3(-2.28,-.027,-2.45),Vector3(4.57,2.138,4.59))
	var model:=PARTS.part(DIR,"Handling",bounds,3)
	if not model:
		push_error("Invalid outer air handler")
		quit(1)
		return
	for pivot:Vector2 in model.get_meta("motors"):
		if pivot.length()<1.2:
			push_error("Fan extends into the mast")
			quit(1)
			return
	var status:=ResourceSaver.save(model,"res://assets/detail/airhandler.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS air handler")
	quit(status)
