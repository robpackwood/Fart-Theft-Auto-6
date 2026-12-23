extends SceneTree
const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/streetkit/"

func _initialize()->void:
	# Include the raised brass fasteners above the coping.
	var zone:=AABB(Vector3(-.686,-.151,-.691),Vector3(1.372,.336,1.382))
	var model:=Kit.part(DIR,"TreeBox",zone,0,Vector2(.005,.024))
	if not model or model.get_meta("indices")[2]>600:
		push_error("Planter outside the corner obstacle or too much distant geometry")
		quit(1)
		return
	var status:=ResourceSaver.save(model,"res://assets/detail/tree_box.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS tree box")
	quit(status)
