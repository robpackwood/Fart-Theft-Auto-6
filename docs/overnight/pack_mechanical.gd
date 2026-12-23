extends SceneTree
const Parts:=preload("res://docs/overnight/roof_parts.gd")
const SOURCE:="res://.build-tools/overnight/mechanical/"
const TARGET:="res://assets/detail/mechanical.res"
const LIMITS:={
	"Chillers":AABB(Vector3(-3.19,-.018,-2.62),Vector3(6.38,.802,5.298)),
	"Extractor":AABB(Vector3(-.71,-.011,-.617),Vector3(1.42,.97,1.234)),
	"Tank":AABB(Vector3(-.967,-.025,-.745),Vector3(1.77,1.785,1.49)),
	"NorthLights":AABB(Vector3(-3.887,-.054,-4.414),Vector3(7.774,.822,8.828))
}

func _initialize()->void:
	var library:=Resource.new()
	for key:String in LIMITS:
		var piece:=Parts.part(SOURCE,key,LIMITS[key],4 if key=="Chillers" else 0)
		if not piece:
			push_error("Invalid "+key+" roof plant")
			quit(1)
			return
		library.set_meta(key,piece)
	var status:=ResourceSaver.save(library,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS mechanical")
	quit(status)
