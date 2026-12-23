extends SceneTree
const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/diners/"
const BOUNDS:={
	"Corner":AABB(Vector3(-.792,.12,-.792),Vector3(1.584,3.215,1.584)),
	"Side":AABB(Vector3(-4.36,.12,-.114),Vector3(8.72,3.1,.79)),
	"Front":AABB(Vector3(-4.45,1.44,-.201),Vector3(8.9,3.17,1.23)),
	"Roof":AABB(Vector3(-3.99,3.15,-.461),Vector3(7.98,.55,.811))
}

func _initialize()->void:
	var library:=Resource.new()
	for part:String in BOUNDS:
		for brand in ["Castle","Bell"]:
			if part=="Roof" and brand=="Bell":continue
			var key:String=part+brand
			var shape:=Kit.part(DIR,key,BOUNDS[part],0,Vector2(.012,.039))
			if not shape or shape.get_meta("indices")[2]>1200 or shape.get_meta("indices")[0]>15000:
				push_error("Invalid diner part "+key)
				quit(1)
				return
			library.set_meta(key,shape)
	var status:=ResourceSaver.save(library,"res://assets/detail/dinerkit.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS diner exteriors")
	quit(status)
