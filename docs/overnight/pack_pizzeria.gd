extends SceneTree

const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/pizza/"

func _initialize()->void:
	var bounds:=AABB(Vector3(-5.56,.1,-5.56),Vector3(11.12,5.55,11.42))
	var mesh:=Kit.part(DIR,"PizzaButt",bounds,0,Vector2(.012,.036))
	if not mesh or mesh.get_meta("indices")[2]>1800 or mesh.get_meta("indices")[0]>26000:
		push_error("Invalid pizzeria profile or triangle budget")
		quit(1)
		return
	var status:=ResourceSaver.save(mesh,"res://assets/detail/pizza-butt.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS Pizza Butt")
	quit(status)
